// features/nutrition/ui/screens/fuel_dashboard_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана питания сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, нумерованные секции, _PressCard,
//   _ProgressTrack / _ProgressRing / _AppImage / _SheetFrame.
// — Фото-hero с настраиваемым фоном (21 сюжет), тёмный дневник,
//   липкая панель контекста, сезонный блок, вода, кухня, цели.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/nutrition_models.dart';
import '../../models/wellness_models.dart';
import '../../providers/nutrition_provider.dart';
import '../../providers/wellness_provider.dart';
import '../widgets/product_knowledge_sheet.dart';
import '../widgets/season_visuals.dart';
import '../widgets/water_tap_card.dart';
import 'add_food_screen.dart';
import 'food_library_screen.dart';
import 'kitchen_hub_screen.dart';
import 'knowledge_screen.dart';
import 'profile_setup_screen.dart';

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

// ═══════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════
class FuelDashboardScreen extends StatefulWidget {
  final bool isDark;
  const FuelDashboardScreen({super.key, this.isDark = true});

  @override
  State<FuelDashboardScreen> createState() => _FuelDashboardScreenState();
}

class _FuelDashboardScreenState extends State<FuelDashboardScreen>
    with TickerProviderStateMixin {
  DateTime _selectedDate = DateTime.now();
  bool _profileBannerDismissed = false;
  MealType? _expandedMeal;
  bool _didAutoExpand = false;
  bool _reduceMotion = false;
  bool _pulseStarted = false;

  final Set<String> _expandedDishes = {};

  String _heroBgImage = 'assets/images/nature_hero3.jpg';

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

  static const _kitchenBgPrefsKey = 'kitchen_hub_bg_index';
  static const _kitchenBackgrounds = [
    'assets/images/kitchen_hub.jpg',
    'assets/images/kitchen_hub2.jpg',
    'assets/images/kitchen_hub3.jpg',
  ];
  int _kitchenBgIndex = 0;

  static final Map<String, Set<String>> _dismissedRecs = {};

  final _scrollController = ScrollController();
  final _stickyVisible = ValueNotifier<bool>(false);

  late final AnimationController _entrance = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1250));
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  late final AnimationController _bars = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _entrance.forward();
    _bars.forward();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _heroBgImage =
          prefs.getString('fuel_hero_bg') ?? 'assets/images/nature_hero3.jpg';
      _kitchenBgIndex =
          (prefs.getInt(_kitchenBgPrefsKey) ?? 0).clamp(0, 2).toInt();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _reduceMotion = reduce;
    if (!reduce && !_pulseStarted) {
      _pulseStarted = true;
      _pulse.repeat(reverse: true);
    }
    if (!_didAutoExpand) {
      _didAutoExpand = true;
      _autoExpandCurrentMeal();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _stickyVisible.dispose();
    _entrance.dispose();
    _pulse.dispose();
    _bars.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    _stickyVisible.value = _scrollController.position.pixels > 140;
  }

  void _autoExpandCurrentMeal() {
    try {
      final p = context.read<NutritionProvider>();
      final entries = p.getEntriesForDate(_selectedDate);
      final suggested = MealType.suggestForNow();
      if (entries.any((e) => e.mealType == suggested)) {
        _expandedMeal = suggested;
      }
    } catch (_) {}
  }

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  Widget _animBars(Widget Function(double t) builder) {
    if (_reduceMotion) return builder(1.0);
    return AnimatedBuilder(
        animation: _bars, builder: (_, __) => builder(_bars.value));
  }

  Widget _appear(double delay, Widget child) {
    if (_reduceMotion) return child;
    return AnimatedBuilder(
      animation: _entrance,
      child: child,
      builder: (context, content) {
        final t = ((_entrance.value - delay) / (1 - delay))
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

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    if (mounted) setState(() {});
    _bars.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  ({int diff, bool positive}) _yesterdayDiff(
      NutritionProvider provider, DailyNutritionSummary today) {
    try {
      final y = DateTime.now().subtract(const Duration(days: 1));
      final ySum = provider.getSummaryForDate(y);
      final diff = today.calories.round() - ySum.calories.round();
      return (diff: diff.abs(), positive: diff >= 0);
    } catch (_) {
      return (diff: 0, positive: true);
    }
  }

  // ═════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NutritionProvider>();
    final summary = provider.getSummaryForDate(_selectedDate);
    final goals = provider.getGoalsForDate(_selectedDate);
    final recs = provider.getRecommendations(_selectedDate);
    final hasProfile = provider.userProfile != null;
    final dayKey = _dayKey(_selectedDate);
    final dismissed = _dismissedRecs[dayKey] ?? const <String>{};
    final visibleRecs =
    recs.where((r) => !dismissed.contains(r.title)).toList();

    return Scaffold(
      backgroundColor: _Zal.canvas,
      floatingActionButton: _buildFab(provider),
      body: Stack(
        clipBehavior: Clip.hardEdge,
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
                    SliverToBoxAdapter(
                        child: _hero(summary, goals, provider)),
                    SliverToBoxAdapter(
                        child: _appear(0.10, _metricStrip(summary, goals))),
                    if (!hasProfile && !_profileBannerDismissed)
                      SliverToBoxAdapter(
                        child: _appear(
                          0.16,
                          Padding(
                            padding:
                            const EdgeInsets.fromLTRB(18, 16, 18, 0),
                            child: _profileBanner(),
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                        child: _appear(0.22, _todaySection(provider, summary, goals))),
                    SliverToBoxAdapter(
                        child: _appear(
                            0.38,
                            _diarySection(
                                provider, summary, goals, visibleRecs))),
                    SliverToBoxAdapter(
                        child: _appear(0.54, _healthSection())),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                        const EdgeInsets.fromLTRB(18, 40, 18, 110),
                        child: Center(
                          child: Text(
                            'Еда — тоже часть прогресса.',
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
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _stickyOverlay(summary, goals),
          ),
        ],
      ),
    );
  }

  Widget _buildFab(NutritionProvider provider) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _Zal.lime.withOpacity(0.30),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () {
          HapticFeedback.mediumImpact();
          _openAddFood(context, provider);
        },
        backgroundColor: _Zal.lime,
        foregroundColor: _Zal.forest,
        elevation: 0,
        child: const Icon(Icons.add_rounded, size: 26),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — фото + editorial dark
  // ═════════════════════════════════════════════════════════
  Widget _hero(DailyNutritionSummary s, NutritionGoals g,
      NutritionProvider provider) {
    final rawPct = g.calories > 0 ? s.calories / g.calories : 0.0;
    final pct = rawPct.clamp(0.0, 1.0).toDouble();
    final isOver = s.calories > g.calories;
    final remaining = g.calories - s.calories;
    final accent = isOver
        ? _Zal.rose
        : (rawPct >= 0.9 ? _Zal.limeDark : _Zal.peach);
    final isToday = _isSameDay(_selectedDate, DateTime.now());
    final noMeals = s.entriesCount == 0;
    final yDiff = _yesterdayDiff(provider, s);
    final screenH = MediaQuery.sizeOf(context).height;
    final canPop = Navigator.of(context).canPop();

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: screenH * 0.52),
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
                    Colors.black.withOpacity(0.22),
                    Colors.black.withOpacity(0.45),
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
          Positioned(
            top: 70,
            left: 40,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final o =
                  _reduceMotion ? 0.14 : (0.10 + 0.07 * _pulse.value);
                  return Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withOpacity(o),
                          accent.withOpacity(0)
                        ],
                      ),
                    ),
                  );
                },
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
                      if (canPop) ...[
                        _glassBtn(Icons.arrow_back_ios_new_rounded,
                                () => Navigator.pop(context)),
                        const SizedBox(width: 10),
                      ],
                      Text('Питание',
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
                      _glassBtn(Icons.calendar_today_rounded, _pickDate),
                      const SizedBox(width: 8),
                      _glassBtn(Icons.wallpaper_rounded,
                          _openBackgroundPicker),
                      const SizedBox(width: 8),
                      _glassBtn(Icons.tune_rounded, _openSettings),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                              color: _Zal.lime, shape: BoxShape.circle)),
                      const SizedBox(width: 7),
                      Text(
                        isToday
                            ? 'СЕГОДНЯ'
                            : _formatDateShort(_selectedDate).toUpperCase(),
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.72),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6),
                      ),
                      if (s.entriesCount > 0) ...[
                        const SizedBox(width: 8),
                        Text('· ${s.entriesCount} записей',
                            style: GoogleFonts.inter(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures()
                                ])),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label:
                            '${s.calories.round()} из ${g.calories.round()} килокалорий, ${(rawPct * 100).round()} процентов',
                            child: GestureDetector(
                              onLongPress: () {
                                HapticFeedback.mediumImpact();
                                _showGoalsEditor(context);
                              },
                              child: SizedBox(
                                width: 148,
                                height: 148,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _animBars(
                                          (t) => CustomPaint(
                                        size: const Size(148, 148),
                                        painter: _HeroGaugePainter(
                                          percent: pct * t,
                                          color: accent,
                                          glowColor:
                                          accent.withOpacity(0.55),
                                          background: Colors.white
                                              .withOpacity(0.14),
                                        ),
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          noMeals
                                              ? '—'
                                              : '${(rawPct * 100).round()}%',
                                          style: GoogleFonts.manrope(
                                            color: Colors.white,
                                            fontSize: 30,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -1.6,
                                            height: 1,
                                            fontFeatures: const [
                                              ui.FontFeature
                                                  .tabularFigures()
                                            ],
                                            shadows: [
                                              Shadow(
                                                  color: Colors.black
                                                      .withOpacity(0.5),
                                                  blurRadius: 8),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text('ЦЕЛИ',
                                            style: GoogleFonts.inter(
                                                color: Colors.white
                                                    .withOpacity(0.65),
                                                fontSize: 9,
                                                fontWeight:
                                                FontWeight.w800,
                                                letterSpacing: 1.4)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _remainingChip(remaining, isOver, accent),
                          const SizedBox(height: 6),
                          _yesterdayChip(yDiff),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('ДНЕВНОЙ БАЛАНС',
                                style: GoogleFonts.inter(
                                    color:
                                    Colors.white.withOpacity(0.6),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4)),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text('${s.calories.round()}',
                                  maxLines: 1,
                                  style: GoogleFonts.manrope(
                                      color: Colors.white,
                                      fontSize: 42,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.8,
                                      height: 1,
                                      fontFeatures: const [
                                        ui.FontFeature.tabularFigures()
                                      ],
                                      shadows: [
                                        Shadow(
                                            color: Colors.black
                                                .withOpacity(0.5),
                                            blurRadius: 10)
                                      ])),
                            ),
                            const SizedBox(height: 3),
                            Text('/ ${g.calories.round()} ккал',
                                style: GoogleFonts.inter(
                                    color:
                                    Colors.white.withOpacity(0.7),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      ui.FontFeature.tabularFigures()
                                    ])),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: 130,
                              child: _animBars(
                                    (t) => _ProgressTrack(
                                  value: pct * t,
                                  color: accent,
                                  trackColor:
                                  Colors.white.withOpacity(0.15),
                                  height: 5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.34),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.12)),
                    ),
                    child: Row(
                      children: [
                        _ringlet('Б', s.protein, g.protein, _Zal.sage),
                        _ringlet('Ж', s.fat, g.fat, _Zal.peach),
                        _ringlet('У', s.carbs, g.carbs, _Zal.yellow),
                        _ringlet('В', s.waterMl.toDouble(),
                            g.waterMl.toDouble(), _Zal.blue),
                      ],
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
          child: Icon(icon, color: Colors.white, size: 16),
        ),
      ),
    );
  }

  Widget _remainingChip(double remaining, bool isOver, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.30),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOver
                ? Icons.warning_amber_rounded
                : Icons.local_fire_department_rounded,
            color: accent,
            size: 13,
          ),
          const SizedBox(width: 5),
          Text(
            isOver
                ? 'Превышено на ${remaining.abs().round()} ккал'
                : '${remaining.round()} ккал осталось',
            style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [ui.FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _yesterdayChip(({int diff, bool positive}) d) {
    if (d.diff == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('как вчера',
            style: GoogleFonts.inter(
                color: Colors.white.withOpacity(0.6),
                fontSize: 9,
                fontWeight: FontWeight.w600)),
      );
    }
    final color = d.positive ? _Zal.limeDark : _Zal.blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.25),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            d.positive
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 9,
            color: color,
          ),
          const SizedBox(width: 3),
          Text('${d.diff} ккал vs вчера',
              style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [ui.FontFeature.tabularFigures()])),
        ],
      ),
    );
  }

  Widget _ringlet(String label, double cur, double goal, Color color) {
    final pct =
    goal > 0 ? (cur / goal).clamp(0.0, 1.0).toDouble() : 0.0;
    final pctLabel = goal > 0 ? '${(cur / goal * 100).round()}%' : '—';
    return Expanded(
      child: Column(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: _animBars(
                  (t) => CustomPaint(
                painter: _RingletPainter(
                  percent: pct * t,
                  color: color,
                  background: Colors.white.withOpacity(0.15),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(cur.round().toString(),
              style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  fontFeatures: const [ui.FontFeature.tabularFigures()])),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4)),
              const SizedBox(width: 3),
              Text(pctLabel,
                  style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [
                        ui.FontFeature.tabularFigures()
                      ])),
            ],
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  METRIC STRIP + EDITORIAL ACTIONS
  // ═════════════════════════════════════════════════════════
  Widget _metricStrip(DailyNutritionSummary s, NutritionGoals g) {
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
                          ui.FontFeature.tabularFigures()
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
            metric('${s.calories.round()}', 'ККАЛ СЕГОДНЯ', _Zal.rose,
                onTap: () => _showGoalsEditor(context)),
            Container(width: 1, height: 37, color: _Zal.line),
            metric('${s.protein.round()} г', 'БЕЛКИ', _Zal.sage,
                onTap: () => _showGoalsEditor(context)),
            Container(width: 1, height: 37, color: _Zal.line),
            metric('${(s.waterMl / 1000).toStringAsFixed(1)} л', 'ВОДА',
                _Zal.blue),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: Row(children: [
            Expanded(
                child: _editorialAction(
                    Icons.add_rounded,
                    'ДОБАВИТЬ ЕДУ',
                        () => _openAddFood(
                        context, context.read<NutritionProvider>()),
                    true)),
            const SizedBox(width: 9),
            Expanded(
                child: _editorialAction(Icons.tune_rounded, 'ЦЕЛИ ДНЯ',
                        () => _showGoalsEditor(context), false)),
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
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: fg,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .65)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  PROFILE BANNER
  // ═════════════════════════════════════════════════════════
  Widget _profileBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: _Zal.peachSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.peach.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.tune_rounded, color: _Zal.peach, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Настрой профиль, чтобы видеть точные цели',
                style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
          Material(
            color: _Zal.peach,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () {
                HapticFeedback.selectionClick();
                _openProfileSetup(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                child: Text('Настроить',
                    style: GoogleFonts.inter(
                        color: _Zal.canvas,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          IconButton(
            onPressed: () =>
                setState(() => _profileBannerDismissed = true),
            icon: const Icon(Icons.close_rounded,
                size: 16, color: _Zal.muted),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  01 · СЕГОДНЯ — макросы, вода, кухня, база знаний
  // ═════════════════════════════════════════════════════════
  Widget _todaySection(NutritionProvider provider,
      DailyNutritionSummary s, NutritionGoals g) {
    return _SectionBlock(
      number: '01',
      title: 'Сегодня',
      subtitle: 'Баланс и энергия дня',
      accent: _Zal.peach,
      action: 'Нормы',
      onAction: () => _showGoalsEditor(context),
      children: [
        _macroCard(s, g),
        const SizedBox(height: 13),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: WaterTapCard(
            totalMl: provider.getWaterForDate(_selectedDate).round(),
            goalMl: g.waterMl,
            onAdd: (ml) => provider.addWater(ml, date: _selectedDate),
          ),
        ),
        const SizedBox(height: 13),
        _kitchenCard(provider),
        const SizedBox(height: 13),
        _knowledgeBaseCard(provider),
      ],
    );
  }

  Widget _macroCard(DailyNutritionSummary s, NutritionGoals g) {
    final cols = [
      _MacroCol('Белки', s.protein, g.protein, _Zal.sage),
      _MacroCol('Жиры', s.fat, g.fat, _Zal.peach),
      _MacroCol('Углеводы', s.carbs, g.carbs, _Zal.yellow),
    ];
    return _PressCard(
      onTap: () => _showGoalsEditor(context),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 0),
            child: Row(
              children: [
                Text('МАКРОСЫ',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3)),
                const Spacer(),
                const Icon(Icons.tune_rounded,
                    size: 13, color: _Zal.peach),
                const SizedBox(width: 4),
                Text('изменить',
                    style: GoogleFonts.inter(
                        color: _Zal.peach,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                for (var i = 0; i < cols.length; i++) ...[
                  Expanded(child: _macroColumn(cols[i])),
                  if (i < cols.length - 1)
                    Container(width: 1, color: _Zal.line),
                ]
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: _animBars(
                  (t) => Row(
                children: cols.map((c) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _ProgressTrack(
                        value: (c.pct * t).clamp(0.0, 1.0).toDouble(),
                        color: c.color,
                        trackColor: _Zal.line,
                        height: 4,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroColumn(_MacroCol c) {
    final over = c.cur > c.goal;
    final remaining = (c.goal - c.cur).clamp(0.0, 9999.0).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(c.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 4),
              Text('${(c.pct * 100).round()}%',
                  style: GoogleFonts.inter(
                      color: over ? _Zal.rose : c.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [
                        ui.FontFeature.tabularFigures()
                      ])),
            ],
          ),
          const SizedBox(height: 6),
          Text(c.cur.round().toString(),
              style: GoogleFonts.manrope(
                  color: over ? _Zal.rose : _Zal.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                  height: 1,
                  fontFeatures: const [ui.FontFeature.tabularFigures()])),
          const SizedBox(height: 3),
          Text(
            over
                ? 'на ${(c.cur - c.goal).round()} г сверх'
                : '${remaining.round()} г до цели',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                color: over ? _Zal.rose : _Zal.muted,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [ui.FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _kitchenCard(NutritionProvider provider) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        _openKitchen(provider);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 182,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [_Zal.forest, _Zal.dark]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _Zal.line),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild
                  ],
                ),
                child: SizedBox.expand(
                  child: Image.asset(
                    _kitchenBackgrounds[_kitchenBgIndex],
                    key: ValueKey(_kitchenBgIndex),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withOpacity(0.75),
                      Colors.black.withOpacity(0.45),
                      Colors.black.withOpacity(0.08),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 15, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                Colors.white.withOpacity(0.18),
                                width: 0.8),
                          ),
                          child: const Icon(Icons.kitchen_rounded,
                              color: _Zal.lime, size: 19),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text('КУХНЯ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0)),
                        ),
                        Material(
                          color: Colors.white.withOpacity(0.14),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _cycleKitchenBg,
                            child: const Padding(
                              padding: EdgeInsets.all(9),
                              child: Icon(Icons.wallpaper_rounded,
                                  color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text('Кладовая, рецепты\nи план питания',
                        style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontSize: 19,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: _Zal.lime,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Открыть',
                              style: GoogleFonts.inter(
                                  color: _Zal.forest,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded,
                              color: _Zal.forest, size: 15),
                        ],
                      ),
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

  Future<void> _cycleKitchenBg() async {
    HapticFeedback.selectionClick();
    final next = (_kitchenBgIndex + 1) % _kitchenBackgrounds.length;
    setState(() => _kitchenBgIndex = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kitchenBgPrefsKey, next);
  }

  Widget _knowledgeBaseCard(NutritionProvider provider) {
    final productsCount = provider.products.length;
    final recipesCount = provider.templates.length;
    return _PressCard(
      onTap: () {
        HapticFeedback.selectionClick();
        _openFoodLibrary(provider);
      },
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const _TinyIcon(
              icon: Icons.menu_book_rounded,
              color: _Zal.blue,
              background: Color(0xFF1A2330)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Продукты и блюда',
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('$productsCount продуктов · $recipesCount блюд',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        fontFeatures: const [
                          ui.FontFeature.tabularFigures()
                        ])),
              ],
            ),
          ),
          const Icon(Icons.arrow_outward_rounded,
              color: _Zal.muted, size: 16),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ДНЕВНИК — единая тёмная панель
  // ═════════════════════════════════════════════════════════
  Widget _diarySection(
      NutritionProvider provider,
      DailyNutritionSummary summary,
      NutritionGoals goals,
      List<NutritionRecommendation> recs) {
    return _SectionBlock(
      number: '02',
      title: 'Дневник',
      subtitle: 'Приёмы пищи и быстрый ввод',
      accent: _Zal.rose,
      action: 'Добавить',
      onAction: () => _openAddFood(context, provider),
      children: [_diaryPanel(provider, summary, goals, recs)],
    );
  }

  Widget _diaryPanel(
      NutritionProvider provider,
      DailyNutritionSummary summary,
      NutritionGoals goals,
      List<NutritionRecommendation> recs) {
    final entries = provider.getEntriesForDate(_selectedDate);
    final meals = _groupEntriesByMeal(entries);
    final recent = provider.getRecentProducts(limit: 8);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Zal.forest, _Zal.dark]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _Zal.line.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
              color: _Zal.peach.withOpacity(0.03),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -40,
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    _Zal.peach.withOpacity(0.10),
                    _Zal.peach.withOpacity(0)
                  ]),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -50,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    _Zal.sage.withOpacity(0.08),
                    _Zal.sage.withOpacity(0)
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 18, 15, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _panelHeader('БЫСТРЫЙ ВВОД', Icons.bolt_rounded),
                const SizedBox(height: 10),
                SizedBox(
                  height: 58,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: recent.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      if (i == 0) return _createChip(provider);
                      return _recentChip(provider, recent[i - 1]);
                    },
                  ),
                ),
                const SizedBox(height: 22),
                _panelHeader('ПРИЁМЫ ПИЩИ', Icons.restaurant_rounded,
                    trailing: '${summary.entriesCount}'),
                const SizedBox(height: 8),
                Stack(
                  children: [
                    Positioned(
                      left: 11,
                      top: 28,
                      bottom: 28,
                      child: Container(
                          width: 2,
                          color: Colors.white.withOpacity(0.10)),
                    ),
                    Column(
                      children: MealType.values.map((meal) {
                        final mealEntries =
                            meals[meal] ?? const <FoodDiaryEntry>[];
                        return _mealRow(
                          provider: provider,
                          meal: meal,
                          entries: mealEntries,
                          isCurrent: meal == _currentMeal(),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _mealsFooter(meals, summary, goals),
                if (recs.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _panelHeader('СОВЕТЫ', Icons.auto_awesome_rounded),
                  const SizedBox(height: 10),
                  ...recs.map(
                          (r) => _recCard(r, _dayKey(_selectedDate))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelHeader(String text, IconData icon, {String? trailing}) {
    return Row(
      children: [
        Icon(icon, size: 13, color: Colors.white.withOpacity(0.5)),
        const SizedBox(width: 6),
        Text(text,
            style: GoogleFonts.inter(
                color: Colors.white.withOpacity(0.75),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4)),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(trailing,
                style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [
                      ui.FontFeature.tabularFigures()
                    ])),
          ),
        ],
      ],
    );
  }

  Widget _createChip(NutritionProvider provider) {
    return Material(
      color: Colors.white.withOpacity(0.07),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          _openAddFood(context, provider);
        },
        child: Container(
          width: 100,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, size: 16, color: _Zal.lime),
              const SizedBox(width: 4),
              Text('Создать',
                  style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recentChip(NutritionProvider provider, FoodProduct p) {
    return Material(
      color: Colors.white.withOpacity(0.07),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          _openAddFood(context, provider, preselected: p);
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showProductSheet(p, provider);
        },
        child: Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(p.categoryEmoji,
                    style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1)),
                  ),
                  const SizedBox(height: 3),
                  Text('${p.calories.round()} ккал',
                      style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [
                            ui.FontFeature.tabularFigures()
                          ])),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mealRow({
    required NutritionProvider provider,
    required MealType meal,
    required List<FoodDiaryEntry> entries,
    required bool isCurrent,
  }) {
    final accent = _mealAccent(meal);
    final isEmpty = entries.isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 17),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCurrent
                      ? accent.withOpacity(0.22)
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: !isEmpty ? 10 : 8,
                  height: !isEmpty ? 10 : 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: !isEmpty ? accent : accent.withOpacity(0.4),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: isEmpty
                ? _ghostMealRow(provider, meal, accent)
                : _mealContent(provider, meal, entries, accent,
                isCurrent: isCurrent),
          ),
        ),
      ],
    );
  }

  Widget _ghostMealRow(
      NutritionProvider provider, MealType meal, Color accent) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          _openAddFood(context, provider, meal: meal);
        },
        child: SizedBox(
          height: 56,
          child: CustomPaint(
            painter: _DashedBorderPainter(
                color: accent.withOpacity(0.5), radius: 14),
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(Icons.add_rounded, color: accent, size: 18),
                const SizedBox(width: 8),
                Text('Добавить ${meal.displayName.toLowerCase()}',
                    style: GoogleFonts.inter(
                        color: accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mealContent(NutritionProvider provider, MealType meal,
      List<FoodDiaryEntry> entries, Color accent,
      {bool isCurrent = false}) {
    final expanded = _expandedMeal == meal;
    final kcal = entries.fold<double>(0, (s, e) => s + e.calories);
    final protein = entries.fold<double>(0, (s, e) => s + e.protein);
    final fat = entries.fold<double>(0, (s, e) => s + e.fat);
    final carbs = entries.fold<double>(0, (s, e) => s + e.carbs);

    final tplGroups = <String, List<FoodDiaryEntry>>{};
    for (final e in entries) {
      final tid = e.templateId;
      if (tid != null && tid.isNotEmpty) {
        tplGroups.putIfAbsent(tid, () => []).add(e);
      }
    }
    final rows = <Object>[];
    final seen = <String>{};
    for (final e in entries) {
      final tid = e.templateId;
      if (tid != null && tid.isNotEmpty) {
        if (!seen.contains(tid)) {
          seen.add(tid);
          rows.add(tid);
        }
      } else {
        rows.add(e);
      }
    }

    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _expandedMeal = expanded ? null : meal);
          },
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border:
                    Border.all(color: accent.withOpacity(0.25)),
                  ),
                  alignment: Alignment.center,
                  child: Text(_mealEmoji(meal),
                      style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(meal.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2)),
                          ),
                          const SizedBox(width: 6),
                          if (isCurrent)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: accent.withOpacity(0.18),
                                borderRadius:
                                BorderRadius.circular(4),
                              ),
                              child: Text('сейчас',
                                  style: GoogleFonts.inter(
                                      color: accent,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2)),
                            )
                          else
                            Icon(Icons.check_circle_rounded,
                                size: 13,
                                color: _Zal.sage.withOpacity(0.8)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                          '${entries.length} ${_foodWord(entries.length)}',
                          style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.55),
                              fontSize: 11)),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${kcal.round()} ккал',
                        style: GoogleFonts.manrope(
                            color: accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures()
                            ])),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _miniMacro('Б', protein, _Zal.sage),
                        const SizedBox(width: 5),
                        _miniMacro('Ж', fat, _Zal.peach),
                        const SizedBox(width: 5),
                        _miniMacro('У', carbs, _Zal.yellow),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: expanded ? 0.25 : 0,
                  duration: _dur(200),
                  child: Icon(Icons.chevron_right_rounded,
                      size: 18,
                      color: Colors.white.withOpacity(0.5)),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: _dur(200),
          alignment: Alignment.topCenter,
          curve: Curves.easeOutCubic,
          child: expanded
              ? Column(
            children: [
              const SizedBox(height: 2),
              ...rows.map((row) {
                if (row is String) {
                  return _dishGroup(
                      provider, meal, row, tplGroups[row]!);
                }
                return _entryRow(
                    provider, row as FoodDiaryEntry);
              }),
              const SizedBox(height: 6),
              _addMealButton(provider, meal, accent),
              const SizedBox(height: 8),
            ],
          )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _miniMacro(String l, double v, Color c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 5,
            height: 5,
            decoration:
            BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 3),
        Text('$l${v.round()}',
            style: GoogleFonts.inter(
                color: Colors.white.withOpacity(0.6),
                fontSize: 9,
                fontWeight: FontWeight.w700,
                fontFeatures: const [ui.FontFeature.tabularFigures()])),
      ],
    );
  }

  Widget _dishGroup(NutritionProvider provider, MealType meal,
      String tplId, List<FoodDiaryEntry> items) {
    final key = '${meal.name}_$tplId';
    final expanded = _expandedDishes.contains(key);
    final kcal = items.fold<double>(0, (s, e) => s + e.calories);
    final protein = items.fold<double>(0, (s, e) => s + e.protein);
    final fat = items.fold<double>(0, (s, e) => s + e.fat);
    final carbs = items.fold<double>(0, (s, e) => s + e.carbs);
    final name = items.first.templateName ?? 'Блюдо';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 52, bottom: 4),
          child: Material(
            color: Colors.white.withOpacity(0.09),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (expanded) {
                    _expandedDishes.remove(key);
                  } else {
                    _expandedDishes.add(key);
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.12)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Text('🍱',
                          style: TextStyle(fontSize: 17)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                              '${items.length} инг. · Б${protein.round()} Ж${fat.round()} У${carbs.round()}',
                              style: GoogleFonts.inter(
                                  color:
                                  Colors.white.withOpacity(0.55),
                                  fontSize: 10,
                                  fontFeatures: const [
                                    ui.FontFeature.tabularFigures()
                                  ])),
                        ],
                      ),
                    ),
                    Text('${kcal.round()}',
                        style: GoogleFonts.manrope(
                            color: _Zal.peach,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures()
                            ])),
                    const SizedBox(width: 2),
                    Text('ккал',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 9)),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: _dur(200),
                      child: Icon(Icons.chevron_right_rounded,
                          size: 16,
                          color: Colors.white.withOpacity(0.5)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: _dur(200),
          alignment: Alignment.topCenter,
          curve: Curves.easeOutCubic,
          child: expanded
              ? Column(
            children: [
              ...items.map(
                      (e) => _entryRow(provider, e, indent: 64)),
              Padding(
                padding:
                const EdgeInsets.only(left: 64, bottom: 4),
                child: Material(
                  color: _Zal.rose.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _removeDishGroup(provider, items),
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius:
                        BorderRadius.circular(10),
                        border: Border.all(
                            color:
                            _Zal.rose.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          const Icon(
                              Icons.delete_outline_rounded,
                              size: 14,
                              color: _Zal.rose),
                          const SizedBox(width: 6),
                          Text('Убрать блюдо',
                              style: GoogleFonts.inter(
                                  color: Colors.white
                                      .withOpacity(0.75),
                                  fontSize: 11,
                                  fontWeight:
                                  FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(title,
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -.4)),
        content: Text(message,
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: 12.5, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action,
                style: GoogleFonts.inter(
                    color: _Zal.rose,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _removeDishGroup(
      NutritionProvider provider, List<FoodDiaryEntry> items) async {
    final confirm = await _confirmDialog(
      title: 'Убрать блюдо?',
      message:
      '${items.first.templateName ?? 'Блюдо'} — ${items.length} записей будут удалены',
      action: 'Убрать',
    );
    if (confirm != true) return;
    HapticFeedback.mediumImpact();
    for (final e in items) {
      await provider.removeEntry(e.id);
    }
  }

  Widget _entryRow(NutritionProvider provider, FoodDiaryEntry entry,
      {double indent = 52}) {
    final product = _findProduct(provider, entry.productId);
    return Dismissible(
      key: ValueKey('dark_${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: EdgeInsets.only(bottom: 4, left: indent),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: _Zal.rose.withOpacity(0.25),
          borderRadius: BorderRadius.circular(12),
        ),
        child:
        const Icon(Icons.delete_outline_rounded, color: _Zal.rose, size: 18),
      ),
      confirmDismiss: (_) async {
        return _confirmDialog(
          title: 'Удалить запись?',
          message: entry.productName,
          action: 'Удалить',
        );
      },
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        provider.removeEntry(entry.id);
      },
      child: Container(
        margin: EdgeInsets.only(left: indent, bottom: 4),
        padding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(product?.categoryEmoji ?? '🍽️',
                style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(entry.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1)),
            ),
            const SizedBox(width: 6),
            Text('${entry.grams.round()} г',
                style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [
                      ui.FontFeature.tabularFigures()
                    ])),
            const SizedBox(width: 8),
            Text('${entry.calories.round()}',
                style: GoogleFonts.manrope(
                    color: _Zal.peach,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [
                      ui.FontFeature.tabularFigures()
                    ])),
            const SizedBox(width: 2),
            Text('ккал',
                style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.5), fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _addMealButton(
      NutritionProvider provider, MealType meal, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(left: 52),
      child: Material(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            _openAddFood(context, provider, meal: meal);
          },
          child: Container(
            width: double.infinity,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border:
              Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_circle_outline_rounded,
                    color: accent, size: 16),
                const SizedBox(width: 6),
                Text('ДОБАВИТЬ ЕЩЁ',
                    style: GoogleFonts.inter(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mealsFooter(
      Map<MealType, List<FoodDiaryEntry>> meals,
      DailyNutritionSummary summary,
      NutritionGoals goals) {
    final missing = <String>[];
    for (final m in MealType.values) {
      if ((meals[m] ?? const []).isEmpty && m != MealType.other) {
        missing.add(m.displayName.toLowerCase());
      }
    }
    final filledCount = MealType.values
        .where((m) => (meals[m] ?? const []).isNotEmpty)
        .length;
    final totalMeals = MealType.values.length;
    final over = summary.calories > goals.calories;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ProgressRing(
                value: filledCount / totalMeals,
                size: 38,
                color: over ? _Zal.rose : _Zal.limeDark,
                track: Colors.white.withOpacity(0.12),
                label: '$filledCount',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Заполнено $filledCount из $totalMeals',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures()
                            ])),
                    const SizedBox(height: 2),
                    Text(
                        '${summary.calories.round()} / ${goals.calories.round()} ккал',
                        style: GoogleFonts.inter(
                            color: over
                                ? _Zal.rose
                                : Colors.white.withOpacity(0.6),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
              Icon(
                over
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline_rounded,
                size: 16,
                color: over ? _Zal.rose : _Zal.sage,
              ),
            ],
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Не заполнено: ${missing.join(', ')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 10,
                    fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    );
  }

  Widget _recCard(NutritionRecommendation r, String dayKey) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: r.color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: r.color.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(r.emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: r.color,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(r.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 11,
                        height: 1.3)),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                (_dismissedRecs[dayKey] ??= <String>{}).add(r.title);
              });
            },
            child: SizedBox(
              width: 36,
              height: 36,
              child: Icon(Icons.close_rounded,
                  size: 15, color: Colors.white.withOpacity(0.45)),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  03 · ЗДОРОВЬЕ И СЕЗОН
  // ═════════════════════════════════════════════════════════
  Widget _healthSection() {
    final wellness = context.watch<WellnessProvider>();
    final seasonCount = wellness.seasonalNow.length;
    final dailyProduct = wellness.productOfDay;
    return _SectionBlock(
      number: '03',
      title: 'Здоровье',
      subtitle: 'Сезон и продукт дня',
      accent: _Zal.sage,
      action: 'Знания',
      onAction: () => _openKnowledge(context, 0),
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_Zal.forest, _Zal.dark]),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _Zal.line.withOpacity(0.5)),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -40,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        _Zal.sage.withOpacity(0.12),
                        _Zal.sage.withOpacity(0.0)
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
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius:
                            BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                Colors.white.withOpacity(0.10)),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.eco_rounded,
                              color: _Zal.sage, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text('ЗДОРОВЬЕ И СЕЗОН',
                                  style: GoogleFonts.inter(
                                      color: _Zal.sage,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.4)),
                              const SizedBox(height: 2),
                              Text(
                                seasonCount > 0
                                    ? '$seasonCount продуктов в сезоне'
                                    : 'Сезонные продукты',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius:
                          BorderRadius.circular(100),
                          child: InkWell(
                            borderRadius:
                            BorderRadius.circular(100),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _openKnowledge(context, 0);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius:
                                BorderRadius.circular(100),
                                border: Border.all(
                                    color: Colors.white
                                        .withOpacity(0.10)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Знания',
                                      style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight:
                                          FontWeight.w700)),
                                  const SizedBox(width: 4),
                                  const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 12),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (dailyProduct != null) ...[
                      _productOfDayCard(dailyProduct),
                      const SizedBox(height: 14),
                    ],
                    Row(
                      children: [
                        const Icon(Icons.eco_rounded,
                            color: _Zal.sage, size: 13),
                        const SizedBox(width: 6),
                        Text('СЕЗОН СЕЙЧАС',
                            style: GoogleFonts.inter(
                                color: _Zal.sage,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2)),
                        const SizedBox(width: 6),
                        SeasonPill(
                            month: wellness.currentMonth, dark: true),
                        const Spacer(),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _openKnowledge(context, 0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Все',
                                  style: GoogleFonts.inter(
                                      color: Colors.white
                                          .withOpacity(0.6),
                                      fontSize: 11,
                                      fontWeight:
                                      FontWeight.w600)),
                              Icon(Icons.chevron_right_rounded,
                                  color:
                                  Colors.white.withOpacity(0.6),
                                  size: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _seasonalStrip(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _productOfDayCard(dynamic dailyProduct) {
    return Material(
      color: Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          final product =
          _findProductByName(context, dailyProduct.displayName);
          showProductKnowledgeSheet(
            context,
            product: product,
            knowledge: dailyProduct,
            nutrition: context.read<NutritionProvider>(),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border:
            Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _Zal.sage.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                  border:
                  Border.all(color: _Zal.sage.withOpacity(0.30)),
                ),
                alignment: Alignment.center,
                child: Text(dailyProduct.emoji,
                    style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _Zal.sage.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('✨',
                              style: TextStyle(fontSize: 9)),
                          const SizedBox(width: 3),
                          Text('ПРОДУКТ ДНЯ',
                              style: GoogleFonts.inter(
                                  color: _Zal.sage,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(dailyProduct.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3)),
                    if (dailyProduct.benefits.isNotEmpty)
                      Text(
                        dailyProduct.benefits
                            .take(2)
                            .map((b) => _benefitRu(b))
                            .join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 11,
                            fontWeight: FontWeight.w500),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Colors.white54, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  String _benefitRu(HealthBenefit b) {
    switch (b) {
      case HealthBenefit.immunity:
        return 'иммунитет';
      case HealthBenefit.skin:
        return 'кожа';
      case HealthBenefit.heart:
        return 'сердце';
      case HealthBenefit.digestion:
        return 'пищеварение';
      case HealthBenefit.energy:
        return 'энергия';
      case HealthBenefit.bones:
        return 'кости';
      case HealthBenefit.brain:
        return 'мозг';
      case HealthBenefit.eyes:
        return 'зрение';
      case HealthBenefit.sleep:
        return 'сон';
      case HealthBenefit.weight:
        return 'вес';
    }
  }

  FoodProduct? _findProductByName(BuildContext context, String name) {
    final provider = context.read<NutritionProvider>();
    try {
      return provider.products.firstWhere((p) =>
      p.name.toLowerCase() == name.toLowerCase() ||
          p.name.toLowerCase().contains(name.toLowerCase()));
    } catch (_) {
      return null;
    }
  }

  Widget _seasonalStrip() {
    final wellness = context.watch<WellnessProvider>();
    final nutrition = context.watch<NutritionProvider>();
    final ending = wellness.endingThisMonth.take(6).toList();
    final starting = wellness.startingNextMonth.take(6).toList();
    final seasonal = wellness.seasonalNow.take(8).toList();
    final month = wellness.currentMonth;

    if (seasonal.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text('В этом месяце нет сезонных продуктов',
            style: GoogleFonts.inter(
                color: Colors.white.withOpacity(0.5),
                fontSize: 11,
                fontStyle: FontStyle.italic)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SeasonMonthsBar(
          months: metaForMonth(month).months,
          currentMonth: month,
          accent: metaForMonth(month).accent,
          trackColor: Colors.white.withOpacity(0.08),
          height: 4,
          showLabels: true,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: seasonal.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final k = seasonal[i];
              FoodProduct? product;
              try {
                product = nutrition.products.firstWhere((p) =>
                p.id == k.key ||
                    p.name
                        .toLowerCase()
                        .contains(k.displayName.toLowerCase()));
              } catch (_) {}
              final nextMonth = month == 12 ? 1 : month + 1;
              final isEnding = !k.seasonMonths.contains(nextMonth);
              return Material(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    showProductKnowledgeSheet(
                      context,
                      product: product,
                      knowledge: k,
                      nutrition: nutrition,
                    );
                  },
                  child: Container(
                    width: 112,
                    padding:
                    const EdgeInsets.fromLTRB(10, 10, 10, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isEnding
                            ? _Zal.peach.withOpacity(0.4)
                            : Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _Zal.sage.withOpacity(0.14),
                                borderRadius:
                                BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(k.emoji,
                                  style:
                                  const TextStyle(fontSize: 16)),
                            ),
                            const Spacer(),
                            if (isEnding)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                  _Zal.peach.withOpacity(0.18),
                                  borderRadius:
                                  BorderRadius.circular(4),
                                ),
                                child: Text('уходит',
                                    style: GoogleFonts.inter(
                                        color: _Zal.peach,
                                        fontSize: 7,
                                        fontWeight:
                                        FontWeight.w800,
                                        letterSpacing: 0.4)),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(k.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                letterSpacing: -0.1)),
                        const SizedBox(height: 5),
                        SeasonMonthsBar(
                          months: k.seasonMonths,
                          currentMonth: month,
                          accent: _Zal.sage,
                          trackColor:
                          Colors.white.withOpacity(0.10),
                          height: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (ending.isNotEmpty || starting.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (ending.isNotEmpty)
                _seasonNote(
                  icon: Icons.schedule_rounded,
                  color: _Zal.peach,
                  label:
                  '${ending.length} уходит: ${ending.first.displayName}',
                ),
              if (starting.isNotEmpty)
                _seasonNote(
                  icon: Icons.upcoming_rounded,
                  color: _Zal.sage,
                  label:
                  '${starting.length} скоро: ${starting.first.displayName}',
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _seasonNote(
      {required IconData icon,
        required Color color,
        required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.inter(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  STICKY CONTEXT BAR
  // ═════════════════════════════════════════════════════════
  Widget _stickyOverlay(DailyNutritionSummary s, NutritionGoals g) {
    return ValueListenableBuilder<bool>(
      valueListenable: _stickyVisible,
      builder: (_, visible, __) {
        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, -1),
            duration: _dur(200),
            curve: Curves.easeOutCubic,
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: _Zal.canvas.withOpacity(0.78),
                    border: const Border(
                        bottom:
                        BorderSide(color: _Zal.line, width: 1)),
                  ),
                  child: SafeArea(
                    top: true,
                    bottom: false,
                    child: SizedBox(
                      height: 56,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16),
                        child: Row(
                          children: [
                            InkWell(
                              borderRadius:
                              BorderRadius.circular(10),
                              onTap: _pickDate,
                              child: Container(
                                height: 36,
                                padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 10),
                                decoration: BoxDecoration(
                                  color: _Zal.paper,
                                  borderRadius:
                                  BorderRadius.circular(10),
                                  border: Border.all(
                                      color: _Zal.line),
                                ),
                                child: Row(children: [
                                  const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 12,
                                      color: _Zal.muted),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isSameDay(_selectedDate,
                                        DateTime.now())
                                        ? 'Сегодня'
                                        : _formatDateShort(
                                        _selectedDate),
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 12,
                                        fontWeight:
                                        FontWeight.w700),
                                  ),
                                ]),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text:
                                        '${s.calories.round()}',
                                        style: GoogleFonts.manrope(
                                            color: _Zal.ink,
                                            fontSize: 15,
                                            fontWeight:
                                            FontWeight.w800,
                                            fontFeatures: const [
                                              ui.FontFeature
                                                  .tabularFigures()
                                            ]),
                                      ),
                                      TextSpan(
                                        text:
                                        ' / ${g.calories.round()}',
                                        style: GoogleFonts.inter(
                                            color: _Zal.muted,
                                            fontSize: 12,
                                            fontWeight:
                                            FontWeight.w600,
                                            fontFeatures: const [
                                              ui.FontFeature
                                                  .tabularFigures()
                                            ]),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _stickyMacro(_Zal.sage, s.protein),
                                const SizedBox(width: 6),
                                _stickyMacro(_Zal.peach, s.fat),
                                const SizedBox(width: 6),
                                _stickyMacro(_Zal.yellow, s.carbs),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stickyMacro(Color color, double value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 6,
            height: 6,
            decoration:
            BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 3),
        Text('${value.round()}',
            style: GoogleFonts.inter(
                color: _Zal.ink,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                fontFeatures: const [ui.FontFeature.tabularFigures()])),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  SETTINGS + BACKGROUND PICKER
  // ═════════════════════════════════════════════════════════
  Future<void> _openSettings() async {
    HapticFeedback.selectionClick();
    final provider = context.read<NutritionProvider>();
    final goals = provider.getGoalsForDate(_selectedDate);
    final hasProfile = provider.userProfile != null;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SheetFrame(
        heightFactor: 0.56,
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
            Text('Питание',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            _SettingsAction(
              icon: Icons.wallpaper_rounded,
              title: 'Фон шапки',
              subtitle:
              'Текущий: ${_heroBgLabels[_heroBgImage] ?? 'Закат 2'}',
              trailing: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: _AppImage(
                    path: _heroBgImage,
                    fit: BoxFit.cover,
                    fallback:
                    const ColoredBox(color: _Zal.forest2),
                  ),
                ),
              ),
              onTap: () => Navigator.pop(ctx, 'background'),
            ),
            const SizedBox(height: 9),
            _SettingsAction(
              icon: Icons.tune_rounded,
              title: 'Цели на день',
              subtitle:
              '${goals.calories.round()} ккал · Б${goals.protein.round()} Ж${goals.fat.round()} У${goals.carbs.round()}',
              onTap: () => Navigator.pop(ctx, 'goals'),
            ),
            const SizedBox(height: 9),
            _SettingsAction(
              icon: Icons.person_rounded,
              title: 'Профиль питания',
              subtitle:
              hasProfile ? 'Настроен' : 'Не настроен — точные цели',
              onTap: () => Navigator.pop(ctx, 'profile'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'background':
        await _openBackgroundPicker();
        break;
      case 'goals':
        _showGoalsEditor(context);
        break;
      case 'profile':
        _openProfileSetup(context);
        break;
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
      await prefs.setString('fuel_hero_bg', result);
      if (mounted) setState(() => _heroBgImage = result);
      HapticFeedback.lightImpact();
    }
  }

  // ═════════════════════════════════════════════════════════
  //  NAVIGATION & MODALS
  // ═════════════════════════════════════════════════════════
  void _openKnowledge(BuildContext ctx, int tab) {
    HapticFeedback.selectionClick();
    Navigator.push(
      ctx,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(
                value: context.read<WellnessProvider>()),
            ChangeNotifierProvider.value(
                value: context.read<NutritionProvider>()),
          ],
          child: KnowledgeScreen(initialTab: tab),
        ),
      ),
    );
  }

  void _openKitchen(NutritionProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const KitchenHubScreen(),
        ),
      ),
    );
  }

  void _openFoodLibrary(NutritionProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const FoodLibraryScreen(),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _Zal.lime,
            onPrimary: _Zal.forest,
            surface: _Zal.paper,
            onSurface: _Zal.ink,
          ),
          dialogTheme:
          const DialogThemeData(backgroundColor: _Zal.paper),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _expandedMeal = null;
      _expandedDishes.clear();
      _didAutoExpand = false;
    });
    _bars.reset();
    if (!_reduceMotion) _bars.forward();
    _autoExpandCurrentMeal();
    _didAutoExpand = true;
  }

  void _openAddFood(BuildContext ctx, NutritionProvider provider,
      {MealType? meal, FoodProduct? preselected}) {
    Navigator.push(
      ctx,
      MaterialPageRoute(
        builder: (_) => AddFoodScreen(
          isDark: false,
          date: _selectedDate,
          nutritionProvider: provider,
          initialMeal: meal,
          preselectedProduct: preselected,
        ),
      ),
    );
  }

  void _openProfileSetup(BuildContext ctx) {
    final p = context.read<NutritionProvider>();
    Navigator.push(
      ctx,
      MaterialPageRoute(
        builder: (_) => ProfileSetupScreen(isDark: false, provider: p),
      ),
    );
  }

  void _showProductSheet(FoodProduct p, NutritionProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
              Row(children: [
                Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        color: _Zal.peachSoft,
                        borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: Text(p.categoryEmoji,
                        style: const TextStyle(fontSize: 22))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.4)),
                      const SizedBox(height: 3),
                      Text('${p.calories.round()} ккал / 100 г',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 12,
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures()
                              ])),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 18),
              if (context.read<WellnessProvider>().knowledgeFor(p) !=
                  null) ...[
                Material(
                  color: _Zal.sage.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final k = context
                          .read<WellnessProvider>()
                          .knowledgeFor(p);
                      if (k == null) return;
                      Navigator.pop(ctx);
                      showProductKnowledgeSheet(context,
                          product: p,
                          knowledge: k,
                          nutrition: provider);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _Zal.sage.withOpacity(0.25)),
                      ),
                      child: Row(
                        children: [
                          Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                  color: _Zal.sageSoft,
                                  borderRadius:
                                  BorderRadius.circular(9)),
                              alignment: Alignment.center,
                              child: const Icon(Icons.eco_rounded,
                                  color: _Zal.sage, size: 16)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text('Богат, полезен, осторожно',
                                    style: GoogleFonts.inter(
                                        color: _Zal.sage,
                                        fontSize: 12,
                                        fontWeight:
                                        FontWeight.w800,
                                        letterSpacing: -0.1)),
                                const SizedBox(height: 2),
                                Text(
                                    'Витамины · польза · противопоказания',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: _Zal.sage, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openAddFood(context, provider, preselected: p);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.lime,
                    foregroundColor: _Zal.forest,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('ДОБАВИТЬ В ДНЕВНИК',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 0.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showGoalsEditor(BuildContext ctx) async {
    HapticFeedback.selectionClick();
    final provider = context.read<NutritionProvider>();
    final goals = provider.getGoalsForDate(_selectedDate);
    final ctrl = {
      'cal': TextEditingController(
          text: goals.calories.toStringAsFixed(0)),
      'pro': TextEditingController(
          text: goals.protein.toStringAsFixed(0)),
      'fat':
      TextEditingController(text: goals.fat.toStringAsFixed(0)),
      'carb': TextEditingController(
          text: goals.carbs.toStringAsFixed(0)),
      'water':
      TextEditingController(text: goals.waterMl.toString()),
    };
    await showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 18),
                  Text('ЦЕЛИ НА ДЕНЬ',
                      style: GoogleFonts.inter(
                          color: _Zal.peach,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8)),
                  const SizedBox(height: 4),
                  Text('Настроить нормы',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 21,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 18),
                  _goalField('Калории (ккал)', ctrl['cal']!),
                  const SizedBox(height: 10),
                  _goalField('Белки (г)', ctrl['pro']!),
                  const SizedBox(height: 10),
                  _goalField('Жиры (г)', ctrl['fat']!),
                  const SizedBox(height: 10),
                  _goalField('Углеводы (г)', ctrl['carb']!),
                  const SizedBox(height: 10),
                  _goalField('Вода (мл)', ctrl['water']!),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        final updated = NutritionGoals(
                          id: goals.id,
                          date: goals.date,
                          calories:
                          double.tryParse(ctrl['cal']!.text) ??
                              goals.calories,
                          protein:
                          double.tryParse(ctrl['pro']!.text) ??
                              goals.protein,
                          fat: double.tryParse(ctrl['fat']!.text) ??
                              goals.fat,
                          carbs:
                          double.tryParse(ctrl['carb']!.text) ??
                              goals.carbs,
                          waterMl:
                          int.tryParse(ctrl['water']!.text) ??
                              goals.waterMl,
                        );
                        Navigator.pop(sheetCtx);
                        await provider.updateGoals(updated);
                        if (!mounted) return;
                        _bars.forward(from: 0);
                        ScaffoldMessenger.of(context)
                            .hideCurrentSnackBar();
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                  Icons.check_circle_rounded,
                                  color: _Zal.limeDark,
                                  size: 18),
                              const SizedBox(width: 8),
                              Text('Цели обновлены',
                                  style: GoogleFonts.inter(
                                      color: _Zal.ink,
                                      fontSize: 13,
                                      fontWeight:
                                      FontWeight.w700)),
                            ],
                          ),
                          backgroundColor: _Zal.forest2,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 3),
                          margin: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(14)),
                        ));
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _Zal.lime,
                        foregroundColor: _Zal.forest,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(16)),
                      ),
                      child: Text('СОХРАНИТЬ',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1.0)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (final c in ctrl.values) {
      c.dispose();
    }
  }

  Widget _goalField(String label, TextEditingController c) {
    return TextField(
      controller: c,
      keyboardType:
      const TextInputType.numberWithOptions(decimal: true),
      cursorColor: _Zal.limeDark,
      style: GoogleFonts.manrope(
          color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w800),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
        GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
        filled: true,
        fillColor: _Zal.paper,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _Zal.line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: _Zal.peach, width: 1.3)),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HELPERS
  // ═════════════════════════════════════════════════════════
  Map<MealType, List<FoodDiaryEntry>> _groupEntriesByMeal(
      List<FoodDiaryEntry> entries) {
    return {
      for (final m in MealType.values)
        m: entries.where((e) => e.mealType == m).toList(),
    };
  }

  FoodProduct? _findProduct(NutritionProvider provider, String id) {
    try {
      return provider.products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  String _foodWord(int count) {
    if (count == 1) return 'продукт';
    if (count >= 2 && count <= 4) return 'продукта';
    return 'продуктов';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDateShort(DateTime d) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  Color _mealAccent(MealType meal) {
    switch (meal) {
      case MealType.breakfast:
        return _Zal.peach;
      case MealType.snack1:
        return _Zal.yellow;
      case MealType.lunch:
        return _Zal.limeDark;
      case MealType.snack2:
        return _Zal.blue;
      case MealType.dinner:
        return _Zal.rose;
      case MealType.other:
        return _Zal.sage;
    }
  }

  String _mealEmoji(MealType meal) {
    switch (meal) {
      case MealType.breakfast:
        return '🍳';
      case MealType.snack1:
        return '🍎';
      case MealType.lunch:
        return '🍲';
      case MealType.snack2:
        return '🥤';
      case MealType.dinner:
        return '🍽️';
      case MealType.other:
        return '🍴';
    }
  }

  MealType _currentMeal() {
    final h = DateTime.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 15) return MealType.lunch;
    if (h < 18) return MealType.snack2;
    if (h < 22) return MealType.dinner;
    return MealType.other;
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

class _ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final Color color, track;
  final String label;
  const _ProgressRing({
    required this.value,
    required this.size,
    required this.color,
    required this.track,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, animated, __) =>
                  CircularProgressIndicator(
                    value: animated.clamp(0.0, 1.0).toDouble(),
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                    backgroundColor: track,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
            ),
          ),
          Text(label,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                  height: 1.1,
                  fontFeatures: const [
                    ui.FontFeature.tabularFigures()
                  ])),
        ],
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
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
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
          Text(
            'Фон экрана питания',
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${backgrounds.length} природных сюжетов',
            style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5),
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
                          fallback:
                          const ColoredBox(color: _Zal.forest2),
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
                                  label,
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
//  SUPPORTING DATA / PAINTERS
// ═══════════════════════════════════════════════════════════════════
class _MacroCol {
  final String label;
  final double cur;
  final double goal;
  final Color color;
  _MacroCol(this.label, this.cur, this.goal, this.color);
  double get pct =>
      goal > 0 ? (cur / goal).clamp(0.0, 1.0).toDouble() : 0.0;
}

class _HeroGaugePainter extends CustomPainter {
  final double percent;
  final Color color;
  final Color glowColor;
  final Color background;
  const _HeroGaugePainter({
    required this.percent,
    required this.color,
    required this.glowColor,
    required this.background,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = -math.pi * 0.75;
    const sweep = math.pi * 1.5;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    final p = percent.clamp(0.0, 1.0).toDouble();
    if (p <= 0) return;
    canvas.drawArc(
      rect,
      start,
      sweep * p,
      false,
      Paint()
        ..color = glowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..maskFilter =
        const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
    );
    canvas.drawArc(
      rect,
      start,
      sweep * p,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: sweep,
          colors: [color.withOpacity(0.35), color],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroGaugePainter old) =>
      old.percent != percent ||
          old.color != color ||
          old.glowColor != glowColor;
}

class _RingletPainter extends CustomPainter {
  final double percent;
  final Color color;
  final Color background;
  const _RingletPainter({
    required this.percent,
    required this.color,
    required this.background,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1.5;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final p = percent.clamp(0.0, 1.0).toDouble();
    if (p <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * p,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingletPainter old) =>
      old.percent != percent || old.color != color;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double stroke;
  const _DashedBorderPainter({
    required this.color,
    this.radius = 14,
    this.dash = 5,
    this.gap = 4,
    this.stroke = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final len = math.min(dash, metric.length - dist);
        canvas.drawPath(metric.extractPath(dist, dist + len), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
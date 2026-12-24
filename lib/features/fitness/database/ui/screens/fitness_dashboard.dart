// ZAL LIFE — FITNESS / EDITORIAL (глобальная тема Zal)
//
// ШАПКА:
//   · Фото своё для каждой темы: светлая — nature_hero3, тёмная — nature_hero4.
//     Оба фона меняются в «Фон шапки» и хранятся раздельно.
//   · Заголовок «ЗАЛ» поднят в самый верх фото-зоны, слева.
//     Подзаголовок под ним убран полностью.
//   · Шрифт заголовка выбирается в настройках: 10 характеров.
//   · Панель статистики — на всю ширину экрана, почти прозрачная:
//     лёгкое стекло вместо плотной подложки, ripple, стрелки, подсказка
//     и переключатель периода прямо в панели.
//   · FAB «Быстрая тренировка» — компактная, в два ряда,
//     поднята над нижним навбаром.
//
// 02 · Создание программ — карусель во всю ширину, прижата к правому краю.
// 05 · Мои цели — один в один как в home_screen, под секцией "Быстрая игра".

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

import '../../../../ladder/providers/ladder_provider.dart';
import '../../../../ladder/ui/widgets/ladder_entry_card.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../models/fitness_plan.dart';
import '../../../providers/fitness_provider.dart';
import 'active_program_screen.dart';
import 'completed_programs_screen.dart';
import 'exercise_library_screen.dart';
import 'fitness_target_details_screen.dart';
import 'fitness_targets_screen.dart';
import 'photo_comparison_screen.dart';
import 'program_builder_screen.dart';
import 'program_view_screen.dart';
import 'progress_screen.dart';
import 'wellbeing_screen.dart';
import 'workout_execution_screen.dart';
import 'workout_log_screen.dart';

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
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get rose => Zal.rose;
  static Color get roseSoft => Zal.roseSoft;
  static Color get blue => Zal.blue;
  static Color get blueSoft => Zal.blueSoft;
  static Color get yellow => Zal.yellow;
  static Color get yellowSoft => Zal.yellowSoft;
  static Color get peach => Zal.peach;
  static Color get peachSoft => Zal.peachSoft;
  static Color get track => Zal.track;
  static Color get dark => Zal.dark;
  static Color get gold => Zal.gold;
}

/// Короткая полоса растворения — почти целиком скрыта за панелью статистики.
const double _heroFadeH = 22.0;

/// Сколько пикселей панели лежит на фото (остальное — на канве).
const double _statsOverlap = 46.0;

/// Высота фото-зоны сверх системного отступа.
const double _heroBodyH = 236.0;

const String _titleFontPrefsKey = 'fitness_title_font';

// ═══════════════════════════════════════════════════════════
//  ШРИФТЫ ЗАГОЛОВКА — 10 характеров (все с кириллицей)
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
      height: 1.04,
      shadows: shadows,
    );
  }
}

final List<_TitleFontSpec> _titleFonts = [
  _TitleFontSpec(
    id: 'stalinist',
    name: 'Конструктивизм',
    tag: 'АГРЕССИЯ · ПЛАКАТ СССР',
    builder: GoogleFonts.stalinistOne,
    sizeFactor: .80,
    letterSpacing: .4,
  ),
  _TitleFontSpec(
    id: 'russo',
    name: 'Руссо',
    tag: 'ТЕХНО · СПОРТ',
    builder: GoogleFonts.russoOne,
    sizeFactor: 1.0,
    letterSpacing: .8,
  ),
  _TitleFontSpec(
    id: 'ruslan',
    name: 'Руслан',
    tag: 'СЛАВЯНСКАЯ ВЯЗЬ',
    builder: GoogleFonts.ruslanDisplay,
    sizeFactor: 1.02,
    letterSpacing: 1.0,
  ),
  _TitleFontSpec(
    id: 'glitch',
    name: 'Глитч',
    tag: 'ЦИФРОВОЙ ХАОС',
    builder: GoogleFonts.rubikGlitch,
    sizeFactor: .96,
    letterSpacing: .4,
  ),
  _TitleFontSpec(
    id: 'burned',
    name: 'Выжженный',
    tag: 'ОГОНЬ · ГРАНЖ',
    builder: GoogleFonts.rubikBurned,
    sizeFactor: .96,
    letterSpacing: .4,
  ),
  _TitleFontSpec(
    id: 'wetpaint',
    name: 'Граффити',
    tag: 'УЛИЦА · КРАСКА',
    builder: GoogleFonts.rubikWetPaint,
    sizeFactor: .96,
    letterSpacing: .4,
  ),
  _TitleFontSpec(
    id: 'unbounded',
    name: 'Унбаундед',
    tag: 'ШИРОКИЙ · МОДЕРН',
    builder: GoogleFonts.unbounded,
    sizeFactor: .84,
    letterSpacing: -.6,
    weight: FontWeight.w800,
  ),
  _TitleFontSpec(
    id: 'oswald',
    name: 'Плакат',
    tag: 'УЗКИЙ · ЖЁСТКИЙ',
    builder: GoogleFonts.oswald,
    sizeFactor: 1.14,
    letterSpacing: 1.4,
    weight: FontWeight.w700,
  ),
  _TitleFontSpec(
    id: 'yeseva',
    name: 'Есева',
    tag: 'КЛАССИКА · КОНТРАСТ',
    builder: GoogleFonts.yesevaOne,
    sizeFactor: 1.0,
    letterSpacing: .6,
  ),
  _TitleFontSpec(
    id: 'underdog',
    name: 'Летопись',
    tag: 'РУКОПИСНАЯ СТАРИНА',
    builder: GoogleFonts.underdog,
    sizeFactor: 1.04,
    letterSpacing: .8,
  ),
];

const List<String> _heroBackgrounds = [
  'assets/images/doroga15.jpg',
  'assets/images/doroga16.jpg',
  'assets/images/doroga17.jpg',
  'assets/images/sport.jpg',
  'assets/images/sport2.jpg',
  'assets/images/sport3.jpg',
  'assets/images/sport4.jpg',
  'assets/images/sport5.jpg',
  'assets/images/sport6.jpg',
  'assets/images/sport7.jpg',
  'assets/images/sport8.jpg',
  'assets/images/sport9.jpg',
  'assets/images/sport10.jpg',
  'assets/images/sport11.jpg',
  'assets/images/sport12.jpg',
];

const Map<String, String> _heroBgLabels = {
  'assets/images/nature_hero.jpg': 'Тропа',
  'assets/images/nature_hero18.jpg': 'Тайга',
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

const ZalHeroBackgroundSpec _fitnessHeroSpec = ZalHeroBackgroundSpec(
  prefsPrefix: 'fitness_hero_bg',
  lightDefault: 'assets/images/nature_hero3.jpg',
  darkDefault: 'assets/images/nature_hero4.jpg',
  assets: _heroBackgrounds,
  labels: _heroBgLabels,
  title: 'Фон шапки',
);

int _statInt(Map<String, dynamic> stats, String key) {
  final v = stats[key];
  return v is num ? v.toInt() : 0;
}

double _statDouble(Map<String, dynamic> stats, String key) {
  final v = stats[key];
  return v is num ? v.toDouble() : 0;
}

double _safeProgress(num? value) {
  if (value == null) return 0;
  final v = value.toDouble();
  if (v.isNaN || v.isInfinite) return 0;
  return v.clamp(0.0, 1.0).toDouble();
}

List<Shadow> _photoShadow({double opacity = .55, double blur = 7}) => [
  Shadow(
    color: Colors.black.withOpacity(opacity),
    blurRadius: blur,
    offset: const Offset(0, 1),
  ),
];

class FitnessDashboard extends StatefulWidget {
  final bool isDark;

  const FitnessDashboard({super.key, this.isDark = false});

  @override
  State<FitnessDashboard> createState() => _FitnessDashboardState();
}

class _FitnessDashboardState extends State<FitnessDashboard>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _entranceController;
  late final AnimationController _hintController;
  late final ZalHeroBackgroundController _heroBg =
  ZalHeroBackgroundController(_fitnessHeroSpec);

  bool _showAllGoals = false;
  int _statsPeriod = 0;
  String _titleFontId = 'stalinist';

  String get _heroBgImage => _heroBg.resolve(Zal.isDark);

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
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _heroBg.addListener(_onHeroBgChanged);
    _heroBg.load();
    _loadAppearance();
  }

  void _onHeroBgChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAppearance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_titleFontPrefsKey);
      if (!mounted || stored == null) return;
      if (_titleFonts.any((f) => f.id == stored)) {
        setState(() => _titleFontId = stored);
      }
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
    _scrollController.dispose();
    _entranceController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();
    final activeSession = provider.activeSession;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final fabLift = math.max(86.0, bottomInset + 74.0);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: fabLift),
        child: _buildStartWorkoutFab(provider),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: SafeArea(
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
              SliverToBoxAdapter(child: _buildPowerHero(provider)),
              SliverToBoxAdapter(
                child: _appear(
                  0.16,
                  _activeProgramSection(provider, activeSession),
                ),
              ),
              SliverToBoxAdapter(
                child: _appear(0.27, _programsSection(provider)),
              ),
              SliverToBoxAdapter(
                child: _appear(0.33, _ladderSection(provider)),
              ),
              SliverToBoxAdapter(
                child: _appear(0.40, _goalsSection(provider)),
              ),
              SliverToBoxAdapter(
                child: _appear(0.50, _toolsSection(provider)),
              ),
              SliverToBoxAdapter(
                child: _appear(0.62, _achievementsSection(provider)),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(22, 48, 22, 150 + fabLift),
                  child: Center(
                    child: Text(
                      'Маленькие шаги. Большие перемены.',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                        letterSpacing: .2,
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

  Widget _buildProgramCover(String path) {
    return _AppImage(
      path: path,
      fit: BoxFit.cover,
      fallback: ColoredBox(color: _Zal.sageSoft),
    );
  }

  Widget _buildThumbImage(String? url, String emoji, double size) {
    Widget fallback() {
      return Center(
        child: Text(emoji, style: TextStyle(fontSize: size * 0.45)),
      );
    }

    if (url == null || url.isEmpty) return fallback();
    return _AppImage(path: url, fit: BoxFit.cover, fallback: fallback());
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — «ЗАЛ» вверху, статистика во всю ширину на границе
  // ═════════════════════════════════════════════════════════

  // ═════════════════════════════════════════════════════════
  //  HERO — фото без общего затемнения, «ЗАЛ» у верхней кромки
  // ═════════════════════════════════════════════════════════

  Widget _buildPowerHero(FitnessProvider provider) {
    final completed = provider.logs
        .where((log) => log.status == WorkoutDayStatus.completed)
        .toList();

    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    List<dynamic> logsForPeriod(int period) {
      if (period == 2) return completed;
      final start = period == 0 ? weekStart : monthStart;
      return completed.where((log) => !log.date.isBefore(start)).toList();
    }

    final selectedLogs = logsForPeriod(_statsPeriod);
    final workoutsCount = selectedLogs.length;
    final tonnage = selectedLogs.fold<double>(0, (sum, log) {
      final direct = log.totalVolume ?? 0.0;
      if (direct > 0) return sum + direct;
      final metric = log.totalByMetric?['kg'] ?? 0.0;
      return sum + metric;
    });

    final exerciseCounts = <String, int>{};
    for (final log in completed) {
      for (final item in log.exercisesLog) {
        final completedSets = item.sets.where(
                (set) => set.status == SetStatus.completed && !set.isWarmup);
        if (completedSets.isEmpty) continue;
        exerciseCounts.update(item.exerciseId, (value) => value + 1,
            ifAbsent: () => 1);
      }
    }
    final rankedExercises = exerciseCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final favorite = rankedExercises.isEmpty
        ? null
        : provider.exercises.cast<Exercise?>().firstWhere(
          (exercise) => exercise?.id == rankedExercises.first.key,
      orElse: () => null,
    );

    final periodLabel = const ['НЕДЕЛЯ', 'МЕСЯЦ', 'ВСЁ ВРЕМЯ'][_statsPeriod];
    final targetTotal = provider.targets.length;
    final targetActive = provider.activeTargets.length;
    final topInset = MediaQuery.paddingOf(context).top;
    final bgName = _fitnessHeroSpec.label(_heroBgImage);
    final heroH = topInset + _heroBodyH;
    final font = _titleFont;

    return SizedBox(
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
                  path: _heroBgImage,
                  fit: BoxFit.cover,
                  fallback: ColoredBox(color: _Zal.forest),
                ),

                // Скрим только под заголовком.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: topInset + 74,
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

                // Локальная подложка под верхними метриками панели.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 92,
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
                  top: 76,
                  child: IgnorePointer(
                    child: Container(
                      width: 260,
                      height: 260,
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
                              'ЗАЛ',
                              maxLines: 1,
                              softWrap: false,
                              style: font.style(
                                fontSize: 44 * font.sizeFactor,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withOpacity(.80),
                                    blurRadius: 24,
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
                            onTap: () => _openSettings(bgName),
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
                workoutsCount: '$workoutsCount',
                tonnage: _formatTonnage(tonnage),
                periodLabel: periodLabel,
                targetTotal: '$targetTotal',
                targetActive: '$targetActive актуальны',
                topExercise: favorite?.name ?? '—',
                topExerciseHint: rankedExercises.isEmpty
                    ? 'НЕТ ДАННЫХ'
                    : '${rankedExercises.first.value} раз',
                onTogglePeriod: () =>
                    setState(() => _statsPeriod = (_statsPeriod + 1) % 3),
                onSelectPeriod: (index) =>
                    setState(() => _statsPeriod = index),
                onOpenTargets: () => _openTargets(provider),
                onOpenRanking: () => _showExerciseRanking(provider),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStatsPanel({
    required String workoutsCount,
    required String tonnage,
    required String periodLabel,
    required String targetTotal,
    required String targetActive,
    required String topExercise,
    required String topExerciseHint,
    required VoidCallback onTogglePeriod,
    required ValueChanged<int> onSelectPeriod,
    required VoidCallback onOpenTargets,
    required VoidCallback onOpenRanking,
  }) {
    const radius = BorderRadius.vertical(bottom: Radius.circular(26));
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 11),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(.07),
                Colors.black.withOpacity(.035),
                Colors.black.withOpacity(.012),
                Colors.black.withOpacity(0),
              ],
              stops: const [0, .40, .62, .82],
            ),
            border: Border.all(color: _Zal.muted.withOpacity(.10)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _heroEditorialMetric(
                    value: workoutsCount,
                    label: 'ТРЕНИРОВОК',
                    period: periodLabel,
                    accent: _Zal.sage,
                    onTap: onTogglePeriod,
                  ),
                  _heroMetricDivider(),
                  _heroEditorialMetric(
                    value: tonnage,
                    label: 'ТОННАЖ',
                    period: periodLabel,
                    accent: _Zal.peach,
                    onTap: onTogglePeriod,
                  ),
                ],
              ),
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(vertical: 6),
                color: _Zal.muted.withOpacity(.22),
              ),
              Row(
                children: [
                  Expanded(
                    child: _heroPanelMetric(
                      Icons.flag_outlined,
                      targetTotal,
                      targetActive,
                      _Zal.blue,
                      onTap: onOpenTargets,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _heroPanelMetric(
                      Icons.leaderboard_rounded,
                      topExercise,
                      topExerciseHint,
                      _Zal.gold,
                      onTap: onOpenRanking,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _hintController,
                    builder: (context, _) {
                      final t = Curves.easeInOut
                          .transform(_hintController.value);
                      return Opacity(
                        opacity: .45 + .55 * t,
                        child: Icon(Icons.touch_app_rounded,
                            size: 12, color: _Zal.limeDark),
                      );
                    },
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'НАЖМИ НА ПОКАЗАТЕЛЬ',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .9,
                    ),
                  ),
                  const Spacer(),
                  _periodSwitch(onSelectPeriod),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _periodSwitch(ValueChanged<int> onSelect) {
    const labels = ['НЕД', 'МЕС', 'ВСЁ'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(labels.length, (index) {
        final selected = _statsPeriod == index;
        return Padding(
          padding: EdgeInsets.only(left: index == 0 ? 0.0 : 4.0),
          child: Material(
            color: selected
                ? _Zal.limeDark.withOpacity(.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            child: InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(index);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: selected
                        ? _Zal.limeDark.withOpacity(.55)
                        : _Zal.muted.withOpacity(.28),
                  ),
                ),
                child: Text(
                  labels[index],
                  style: GoogleFonts.inter(
                    color: selected ? _Zal.limeDark : _Zal.muted,
                    fontSize: 6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// Верхняя метрика — на фото: белая, с тенью и явной стрелкой действия.
  Widget _heroEditorialMetric({
    required String value,
    required String label,
    required String period,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          splashColor: accent.withOpacity(.22),
          highlightColor: accent.withOpacity(.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                          color: accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '$label · $period',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(.90),
                          fontSize: 6.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .9,
                          shadows: _photoShadow(opacity: .60, blur: 4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.swap_horiz_rounded,
                        size: 11, color: accent),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.8,
                    shadows: [
                      Shadow(
                        color: Colors.black.withOpacity(.88),
                        blurRadius: 14,
                        offset: const Offset(0, 1),
                      ),
                      Shadow(
                        color: Colors.black.withOpacity(.55),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroMetricDivider() => Container(
    width: 1,
    height: 28,
    margin: const EdgeInsets.only(right: 10, left: 4),
    color: Colors.white.withOpacity(.16),
  );

  /// Нижняя метрика — на канве: цвета темы + стрелка перехода.
  Widget _heroPanelMetric(
      IconData icon,
      String value,
      String label,
      Color accent, {
        required VoidCallback onTap,
      }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        splashColor: accent.withOpacity(.20),
        highlightColor: accent.withOpacity(.10),
        child: Padding(
          padding:
          const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.16),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: accent.withOpacity(.42)),
                ),
                child: Icon(icon, size: 11, color: accent),
              ),
              const SizedBox(width: 7),
              Expanded(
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
                        fontSize: 11,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.2,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 5.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 3),
              Icon(Icons.arrow_outward_rounded,
                  size: 11, color: accent),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTonnage(double value) {
    if (value >= 100000) return '${(value / 1000).toStringAsFixed(0)} т';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)} т';
    return '${value.toStringAsFixed(0)} кг';
  }

  // ═════════════════════════════════════════════════════════
  //  НАСТРОЙКИ: фон шапки + шрифт заголовка
  // ═════════════════════════════════════════════════════════

  Future<void> _openSettings(String bgName) async {
    HapticFeedback.mediumImpact();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _SettingsSheet(
        backgroundName: bgName,
        fontName: _titleFont.name,
        isDark: Zal.isDark,
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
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
                            Text('Шрифт заголовка',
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
                        child: Icon(Icons.close_rounded,
                            color: _Zal.muted),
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
                            Text(current.tag,
                                style: GoogleFonts.inter(
                                    color:
                                    Colors.white.withOpacity(.62),
                                    fontSize: 7,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .8)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 46,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'ЗАЛ',
                                maxLines: 1,
                                style: current.style(
                                  fontSize: 38 * current.sizeFactor,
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
                                          'ЗАЛ',
                                          maxLines: 1,
                                          style: spec.style(
                                            fontSize:
                                            26 * spec.sizeFactor,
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

  void _showExerciseRanking(FitnessProvider provider) {
    final counts = <String, int>{};
    for (final log in provider.logs
        .where((item) => item.status == WorkoutDayStatus.completed)) {
      for (final item in log.exercisesLog) {
        if (item.sets.any(
                (set) => set.status == SetStatus.completed && !set.isWarmup)) {
          counts.update(item.exerciseId, (value) => value + 1,
              ifAbsent: () => 1);
        }
      }
    }
    final ranking = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .78),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                    color: _Zal.line,
                    borderRadius: BorderRadius.circular(5)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ТВОЯ СТАТИСТИКА',
                              style: GoogleFonts.inter(
                                  color: _Zal.sage,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4)),
                          const SizedBox(height: 5),
                          Text('Рейтинг упражнений',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.7)),
                        ],
                      ),
                    ),
                    Icon(Icons.leaderboard_rounded,
                        color: _Zal.gold, size: 26),
                  ],
                ),
              ),
              Flexible(
                child: ranking.isEmpty
                    ? Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(
                    'Завершённые тренировки пока не содержат упражнений.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: _Zal.muted),
                  ),
                )
                    : ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                  itemCount: ranking.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 7),
                  itemBuilder: (context, index) {
                    final entry = ranking[index];
                    Exercise? exercise;
                    for (final candidate in provider.exercises) {
                      if (candidate.id == entry.key) {
                        exercise = candidate;
                        break;
                      }
                    }
                    final accent = index == 0
                        ? _Zal.gold
                        : index == 1
                        ? _Zal.sage
                        : index == 2
                        ? _Zal.peach
                        : _Zal.muted;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              '${index + 1}'.padLeft(2, '0'),
                              style: GoogleFonts.manrope(
                                color: accent,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ClipOval(
                            child: SizedBox(
                              width: 46,
                              height: 46,
                              child: _buildThumbImage(
                                exercise?.imageUrl,
                                exercise?.exerciseType.emoji ?? '🏋️',
                                46,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              exercise?.name ?? 'Упражнение',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${entry.value}×',
                            style: GoogleFonts.manrope(
                              color: accent,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  ACTIVE PROGRAM
  // ═════════════════════════════════════════════════════════

  Widget _activeProgramSection(
      FitnessProvider provider, ProgramSession? session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 17),
          child: _SectionHeader(
            number: '01',
            title: 'Активная программа',
            subtitle: session == null
                ? 'Выбери план и начни двигаться к результату'
                : 'Продолжай с того места, где остановился',
            accent: _Zal.sage,
          ),
        ),
        session == null
            ? _buildNoActiveProgramBanner(provider)
            : _buildActiveProgramBanner(provider, session),
      ],
    );
  }

  Widget _buildNoActiveProgramBanner(FitnessProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Material(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(25),
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: provider,
                  child: const ProgramBuilderScreen(),
                ),
              ),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(19, 20, 17, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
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
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: _Zal.sageSoft, shape: BoxShape.circle),
                  child: Icon(Icons.add_rounded,
                      color: _Zal.sage, size: 25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Пока нет активной программы',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Создай план тренировок под свою цель',
                          style: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 10)),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded,
                    color: _Zal.sage, size: 19),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveProgramBanner(
      FitnessProvider provider, ProgramSession session) {
    final program = provider.programs.firstWhere(
          (p) => p.id == session.programId,
      orElse: () =>
          WorkoutProgram(id: '', name: 'Неизвестная программа'),
    );
    final progress = session.progressPercent;
    final currentDayIndex = session.currentDayIndex;
    final hasCover = program.backgroundImage != null &&
        program.backgroundImage!.isNotEmpty;

    void open() {
      HapticFeedback.selectionClick();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider.value(
            value: provider,
            child: ActiveProgramScreen(
                program: program, isDark: Zal.isDark),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: open,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(
              top: Radius.zero, bottom: Radius.circular(38)),
          boxShadow: [
            BoxShadow(
              color: Zal.isDark
                  ? Colors.black.withOpacity(.32)
                  : const Color(0xFF344333).withOpacity(.08),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (hasCover)
              Positioned.fill(
                child: _AppImage(
                  path: program.backgroundImage!,
                  fit: BoxFit.cover,
                  fallback: ColoredBox(color: _Zal.forest),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: hasCover
                        ? [
                      Colors.black.withOpacity(0.35),
                      Colors.black.withOpacity(0.82)
                    ]
                        : [_Zal.forest, _Zal.sage],
                  ),
                ),
              ),
            ),
            if (!hasCover)
              Positioned(
                right: -14,
                top: -38,
                child: Icon(Icons.fitness_center_rounded,
                    size: 176, color: Colors.white.withOpacity(0.06)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 19, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('ТВОЯ ПРОГРАММА',
                          style: GoogleFonts.inter(
                              color: _Zal.lime,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5)),
                      const Spacer(),
                      Material(
                        color: _Zal.lime,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: open,
                          child: const SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(Icons.play_arrow_rounded,
                                color: Color(0xFF183323), size: 27),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(program.emoji,
                          style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(program.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 23,
                                height: 1.08,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.55)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    Text(
                        'ДЕНЬ ${currentDayIndex + 1} ИЗ ${program.days.length}',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(.78),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .8)),
                    const Spacer(),
                    Text(
                        '${(progress * 100).round()}% · ${program.sessionDurationMinutes} МИН',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(.72),
                            fontSize: 9)),
                  ]),
                  const SizedBox(height: 9),
                  _ProgressTrack(
                      value: progress,
                      color: _Zal.lime,
                      trackColor: Colors.white.withOpacity(0.18),
                      height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  SECTIONS
  // ═════════════════════════════════════════════════════════

  Widget _achievementsSection(FitnessProvider provider) {
    return _SectionBlock(
      number: '04',
      title: 'Достижения',
      subtitle: 'Твой путь в наградах',
      accent: _Zal.gold,
      children: [_buildAchievementsStrip(provider)],
    );
  }

  Widget _programsSection(FitnessProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 38, 22, 0),
          child: _SectionHeader(
            number: '02',
            title: 'Создание программ',
            subtitle: 'Собери план под свои задачи',
            accent: _Zal.sage,
            action: 'Все',
            onAction: () => _showProgramsList(context, provider),
          ),
        ),
        const SizedBox(height: 21),
        _buildProgramsRow(provider),
      ],
    );
  }

  Widget _buildProgramsRow(FitnessProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 180,
      child: ListView.separated(
        padding: const EdgeInsets.only(left: 22, right: 0),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: provider.programs.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 11),
        itemBuilder: (context, index) {
          if (index == provider.programs.length) {
            return _buildAddProgramCard(provider);
          }
          final p = provider.programs[index];
          final isActive = provider.activeSession?.programId == p.id;
          return _buildProgramCard(p, isActive, provider);
        },
      ),
    );
  }

  Widget _buildAddProgramCard(FitnessProvider provider) {
    return _PressCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: const ProgramBuilderScreen(),
            ),
          ),
        );
      },
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 32) / 1.5,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                  color: _Zal.sageSoft, shape: BoxShape.circle),
              child: Icon(Icons.add_rounded, color: _Zal.sage),
            ),
            const SizedBox(height: 12),
            Text('Создать',
                style: GoogleFonts.manrope(
                    color: _Zal.ink, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _buildProgramCard(
      WorkoutProgram p, bool isActive, FitnessProvider provider) {
    final hasBg =
        p.backgroundImage != null && p.backgroundImage!.isNotEmpty;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: isActive
                  ? ActiveProgramScreen(
                  program: p, isDark: Zal.isDark)
                  : ProgramViewScreen(
                  program: p, isDark: Zal.isDark),
            ),
          ),
        );
      },
      child: Container(
        width: (MediaQuery.sizeOf(context).width - 32) / 1.5,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _Zal.line),
          boxShadow: [
            BoxShadow(
              color: Zal.cardShadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasBg)
              _AppImage(
                path: p.backgroundImage!,
                fit: BoxFit.cover,
                fallback: ColoredBox(color: _Zal.forest),
              ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: hasBg
                      ? [
                    Colors.transparent,
                    Colors.black.withOpacity(0.82)
                  ]
                      : [_Zal.sageSoft, _Zal.paperAlt],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: hasBg
                              ? Colors.white.withOpacity(0.2)
                              : _Zal.sageSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(p.emoji,
                            style: const TextStyle(fontSize: 16)),
                      ),
                      const Spacer(),
                      if (isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: _Zal.sage,
                              borderRadius: BorderRadius.circular(8)),
                          child: Text('АКТИВНА',
                              style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .3)),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          color: hasBg ? Colors.white : _Zal.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4)),
                  const SizedBox(height: 6),
                  Text(
                      '${p.days.length} дней · ${p.sessionDurationMinutes} мин',
                      style: GoogleFonts.inter(
                          color: hasBg ? Colors.white70 : _Zal.muted,
                          fontSize: 9)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Компактная кнопка быстрой тренировки — вдвое меньше прежней,
  /// подпись в два ряда.
  Widget _buildStartWorkoutFab(FitnessProvider provider) {
    return Tooltip(
      message: 'Начать тренировку',
      child: Material(
        color: _Zal.peach,
        borderRadius: BorderRadius.circular(15),
        elevation: 6,
        shadowColor: _Zal.peach.withOpacity(.45),
        child: InkWell(
          onTap: () => _quickStartWorkout(provider),
          borderRadius: BorderRadius.circular(15),
          splashColor: Colors.white.withOpacity(.18),
          highlightColor: Colors.white.withOpacity(.10),
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border:
              Border.all(color: Colors.white.withOpacity(.22)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.play_arrow_outlined,
                    size: 20, color: Colors.black),
                const SizedBox(width: 5),
                Text(
                  'БЫСТРАЯ\nТРЕНИРОВКА',
                  style: GoogleFonts.inter(
                    color: Colors.black,
                    fontSize: 7,
                    height: 1.3,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ladderSection(FitnessProvider provider) {
    LadderProvider? ladder;
    try {
      ladder = context.watch<LadderProvider>();
    } catch (_) {}
    if (ladder == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 32, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            number: '2.5',
            title: 'Быстрая игра',
            subtitle:
            'Лесенка на турнике, брусьях или полу — до отказа',
            accent: _Zal.sage,
          ),
          const SizedBox(height: 18),
          ChangeNotifierProvider.value(
            value: ladder,
            child: const LadderEntryCard(margin: EdgeInsets.zero),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  05 · МОИ ЦЕЛИ
  // ═════════════════════════════════════════════════════════

  Widget _goalsSection(FitnessProvider provider) {
    final targets = List<FitnessTarget>.from(provider.activeTargets);
    final completedCount = provider.completedTargets.length;
    final planned = targets.where((t) => t.hasPlan).toList();
    final onTrackCount = planned
        .where((t) =>
    t.planStatus == TargetPlanStatus.onTrack ||
        t.planStatus == TargetPlanStatus.ahead)
        .length;
    final behindCount = planned
        .where((t) => t.planStatus == TargetPlanStatus.behind)
        .length;
    final noPlanCount = targets.length - planned.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 16),
          child: _sectionHeaderRow(
            number: '05',
            title: 'Мои цели',
            subtitle: targets.isEmpty
                ? 'Выбери следующую вершину'
                : '${targets.length} активных миссий · маршрут к каждой',
            accent: _Zal.limeDark,
            action: targets.isEmpty ? 'Создать цель' : 'Все цели',
            onAction: () => _openTargets(provider),
          ),
        ),
        if (targets.isEmpty)
          _goalsEmptyBanner(provider)
        else ...[
          if (planned.isNotEmpty || noPlanCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  if (onTrackCount > 0)
                    _goalOverviewChip(
                        '● $onTrackCount В ГРАФИКЕ', _Zal.sage),
                  if (behindCount > 0)
                    _goalOverviewChip(
                        '● $behindCount ОТСТАЮТ', _Zal.rose),
                  if (noPlanCount > 0)
                    _goalOverviewChip(
                        '○ $noPlanCount БЕЗ ПЛАНА', _Zal.muted),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Column(
              children: [
                for (var i = 0;
                i <
                    (_showAllGoals
                        ? targets.length
                        : math.min(targets.length, 2));
                i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _goalMissionTile(context, targets[i], provider),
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
                    setState(() => _showAllGoals = !_showAllGoals);
                  },
                  icon: Icon(
                    _showAllGoals
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _Zal.sage,
                    size: 18,
                  ),
                  label: Text(
                    _showAllGoals
                        ? 'Свернуть'
                        : 'Ещё ${targets.length - 2} цели',
                    style: GoogleFonts.inter(
                        color: _Zal.sage,
                        fontSize: 11,
                        fontWeight: FontWeight.w800),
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
              onTap: () => _openTargets(provider),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_outlined,
                        color: _Zal.gold, size: 17),
                    const SizedBox(width: 8),
                    Text('Достигнуто целей: $completedCount',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_rounded,
                        color: _Zal.muted, size: 15),
                  ],
                ),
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

  Widget _goalsEmptyBanner(FitnessProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      child: Material(
        color: _Zal.peachSoft,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            HapticFeedback.selectionClick();
            _openTargets(provider);
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border:
              Border.all(color: _Zal.peach.withOpacity(.25)),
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
                  child: Icon(Icons.flag_rounded,
                      color: _Zal.peach, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Поставь первую цель',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Жим 100 кг или минус 4 кг',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 11,
                              height: 1.35)),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded,
                    color: _Zal.peach, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolsSection(FitnessProvider provider) {
    final items = <_QuickItemData>[
      _QuickItemData(
          title: 'Упражнения',
          subtitle: 'Библиотека движений',
          icon: Icons.fitness_center_rounded,
          soft: _Zal.peachSoft,
          deep: _Zal.peach,
          onTap: () => _openExerciseLibrary(provider)),
      _QuickItemData(
          title: 'Самочувствие',
          subtitle: 'Сон · энергия · баланс',
          icon: Icons.spa_rounded,
          soft: _Zal.sageSoft,
          deep: _Zal.sage,
          onTap: () => _openWellbeing(provider)),
      _QuickItemData(
          title: 'Дневник',
          subtitle: 'Тренировки и записи',
          icon: Icons.menu_book_rounded,
          soft: _Zal.blueSoft,
          deep: _Zal.blue,
          onTap: () => _openWorkoutLog(provider)),
      _QuickItemData(
          title: 'История',
          subtitle: 'Завершённые программы',
          icon: Icons.history_rounded,
          soft: _Zal.yellowSoft,
          deep: _Zal.yellow,
          onTap: () => _openCompletedPrograms(provider)),
      _QuickItemData(
          title: 'Фотографии',
          subtitle: 'Изменения в кадрах',
          icon: Icons.photo_camera_back_rounded,
          soft: _Zal.roseSoft,
          deep: _Zal.rose,
          onTap: () => _openPhotoComparison(provider)),
      _QuickItemData(
          title: 'Мой прогресс',
          subtitle: 'Аналитика и результаты',
          icon: Icons.insights_rounded,
          soft: _Zal.blueSoft,
          deep: _Zal.blue,
          onTap: () => _openProgress(provider)),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 38, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
              number: '03',
              title: 'Твой тренировочный центр',
              subtitle: 'Шесть инструментов. Один путь.',
              accent: _Zal.sage),
          const SizedBox(height: 17),
          _buildCreativeTools(items),
        ],
      ),
    );
  }

  Widget _buildCreativeTools(List<_QuickItemData> items) {
    return Column(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _toolTile(items[0], height: 174, large: true)),
        const SizedBox(width: 10),
        Expanded(
            child: Column(children: [
              _toolTile(items[1], height: 82),
              const SizedBox(height: 10),
              _toolTile(items[2], height: 82),
            ])),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _toolTile(items[3], height: 118)),
        const SizedBox(width: 10),
        Expanded(child: _toolTile(items[4], height: 118)),
      ]),
      const SizedBox(height: 10),
      _toolTile(items[5], height: 92, wide: true),
      const SizedBox(height: 5),
    ]);
  }

  Widget _toolTile(_QuickItemData item,
      {required double height, bool large = false, bool wide = false}) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(large ? 28 : 21),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          item.onTap();
        },
        child: Container(
          height: height,
          width: double.infinity,
          padding: EdgeInsets.all(large ? 17 : 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(large ? 28 : 21),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [item.soft.withOpacity(.82), _Zal.paper],
            ),
            border: Border.all(color: item.deep.withOpacity(.22)),
          ),
          child: Stack(children: [
            Positioned(
              right: -16,
              bottom: -25,
              child: Icon(item.icon,
                  size: large ? 116 : 74,
                  color: item.deep.withOpacity(.09)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: large ? 42 : 31,
                    height: large ? 42 : 31,
                    decoration: BoxDecoration(
                        color: item.soft, shape: BoxShape.circle),
                    child: Icon(item.icon,
                        color: item.deep, size: large ? 22 : 16),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_outward_rounded,
                      color: item.deep.withOpacity(.8), size: 15),
                ]),
                const Spacer(),
                Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: large ? 16 : 12.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.35)),
                const SizedBox(height: 3),
                Text(item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: large ? 9.5 : 8.5)),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildAchievementsStrip(FitnessProvider provider) {
    final achievements = _getAchievements(provider);
    achievements.sort((a, b) =>
        (b.isUnlocked ? 1 : 0).compareTo(a.isUnlocked ? 1 : 0));

    return SizedBox(
      height: 174,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: achievements.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final a = achievements[index];
          final isLocked = !a.isUnlocked;
          return Container(
            width: 164,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: isLocked
                      ? _Zal.line
                      : a.color.withOpacity(0.45)),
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
              children: [
                Row(
                  children: [
                    Text(a.emoji,
                        style: TextStyle(
                            fontSize: 22,
                            color: isLocked ? _Zal.muted : null)),
                    const Spacer(),
                    Icon(
                      a.isUnlocked
                          ? Icons.verified_rounded
                          : Icons.lock_outline_rounded,
                      color: a.isUnlocked ? a.color : _Zal.muted,
                      size: 14,
                    ),
                  ],
                ),
                const Spacer(),
                Text(a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                        color: isLocked ? _Zal.muted : _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.3)),
                const SizedBox(height: 3),
                Text(
                  isLocked
                      ? '${(a.progress * 100).round()}% выполнено'
                      : a.requirement,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 9.5),
                ),
                const SizedBox(height: 8),
                _ProgressTrack(
                  value: a.progress,
                  color: isLocked ? _Zal.line : a.color,
                  trackColor: _Zal.track,
                  height: 3,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openTargets(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: FitnessTargetsScreen(),
        ),
      ),
    );
  }

  void _openProgress(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: ProgressScreen(),
        ),
      ),
    );
  }

  void _openWorkoutLog(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: WorkoutLogScreen(isDark: Zal.isDark),
        ),
      ),
    );
  }

  void _openExerciseLibrary(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: ExerciseLibraryScreen(isDark: Zal.isDark),
        ),
      ),
    );
  }

  void _openWellbeing(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: WellbeingScreen(isDark: Zal.isDark),
        ),
      ),
    );
  }

  void _openPhotoComparison(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: PhotoComparisonScreen(isDark: Zal.isDark),
        ),
      ),
    );
  }

  void _openCompletedPrograms(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: CompletedProgramsScreen(isDark: Zal.isDark),
        ),
      ),
    );
  }

  void _showProgramsList(
      BuildContext context, FitnessProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SheetFrame(
        heightFactor: 0.86,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Все программы',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 21,
                        fontWeight: FontWeight.w900)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Icon(Icons.close_rounded, color: _Zal.muted),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: provider.programs.isEmpty
                  ? Center(
                  child: Text('Пока нет программ',
                      style:
                      GoogleFonts.inter(color: _Zal.muted)))
                  : ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: provider.programs.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = provider.programs[i];
                  return _PressCard(
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ChangeNotifierProvider.value(
                                value: provider,
                                child: ProgramViewScreen(
                                    program: p,
                                    isDark: Zal.isDark),
                              ),
                        ),
                      );
                    },
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius:
                          BorderRadius.circular(13),
                          child: SizedBox(
                            width: 78,
                            height: 66,
                            child: (p.backgroundImage != null &&
                                p.backgroundImage!.isNotEmpty)
                                ? _buildProgramCover(
                                p.backgroundImage!)
                                : Container(
                              color: _Zal.sageSoft,
                              alignment:
                              Alignment.center,
                              child: Text(p.emoji,
                                  style: const TextStyle(
                                      fontSize: 25)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(p.name,
                                  style: GoogleFonts.manrope(
                                      color: _Zal.ink,
                                      fontWeight:
                                      FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text(
                                  '${p.days.length} дней · ${p.sessionDurationMinutes} мин',
                                  style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: 11)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: _Zal.muted),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _quickStartWorkout(FitnessProvider provider) {
    HapticFeedback.mediumImpact();
    final quickDay = WorkoutDay(
      id: 'quick_${DateTime.now().millisecondsSinceEpoch}',
      programId: 'quick',
      dayNumber: 1,
      exercises: [],
    );
    final searchCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final query = searchCtrl.text.trim().toLowerCase();
            final filtered = provider.exercises
                .where((e) =>
            query.isEmpty ||
                e.name.toLowerCase().contains(query))
                .toList();
            final canStart = quickDay.exercises.isNotEmpty;

            return Stack(
              children: [
                Container(
                  height: MediaQuery.of(ctx).size.height * 0.85,
                  decoration: BoxDecoration(
                    color: _Zal.canvas,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(30)),
                  ),
                  padding:
                  const EdgeInsets.fromLTRB(18, 11, 18, 12),
                  child: Column(
                    children: [
                      const _SheetHandle(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: _Zal.sageSoft,
                              borderRadius:
                              BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.bolt_rounded,
                                color: _Zal.sage, size: 23),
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
                                        fontWeight:
                                        FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(
                                    'Выбери упражнения для своей сессии',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 10)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: _Zal.paper,
                              borderRadius:
                              BorderRadius.circular(20),
                              border: Border.all(color: _Zal.line),
                            ),
                            child: Text(
                                '${quickDay.exercises.length} выбрано',
                                style: GoogleFonts.inter(
                                    color: _Zal.sage,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        style: GoogleFonts.inter(
                            color: _Zal.ink, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Найти упражнение…',
                          hintStyle: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 12),
                          prefixIcon: Icon(Icons.search_rounded,
                              color: _Zal.muted, size: 20),
                          suffixIcon: searchCtrl.text.isEmpty
                              ? null
                              : IconButton(
                            tooltip: 'Очистить поиск',
                            onPressed: () {
                              searchCtrl.clear();
                              setSheetState(() {});
                              HapticFeedback.selectionClick();
                            },
                            icon: Icon(Icons.close_rounded,
                                color: _Zal.muted, size: 18),
                          ),
                          filled: true,
                          fillColor: _Zal.paper,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 13),
                          border: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(15),
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(15),
                              borderSide:
                              BorderSide(color: _Zal.line)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(15),
                              borderSide: BorderSide(
                                  color: _Zal.sage, width: 1.3)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                            child: Text('Упражнения не найдены',
                                style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: 12)))
                            : ListView.separated(
                          physics:
                          const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(
                              bottom: 105),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 7),
                          itemBuilder: (context, index) {
                            final exercise = filtered[index];
                            final added = quickDay.exercises.any(
                                    (item) =>
                                item.exerciseId ==
                                    exercise.id);
                            final hasImage =
                                exercise.imageUrl != null &&
                                    exercise
                                        .imageUrl!.isNotEmpty;
                            return Material(
                              color: _Zal.paper,
                              borderRadius:
                              BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius:
                                BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback
                                      .selectionClick();
                                  setSheetState(() {
                                    if (added) {
                                      quickDay.exercises
                                          .removeWhere((item) =>
                                      item.exerciseId ==
                                          exercise.id);
                                    } else {
                                      quickDay.exercises.add(
                                        WorkoutExercise(
                                          id:
                                          'quick_ex_${quickDay.exercises.length}',
                                          exerciseId:
                                          exercise.id,
                                          order: quickDay
                                              .exercises.length,
                                          sets: [
                                            ExerciseSet(
                                                setNumber: 1,
                                                reps: 10,
                                                weight: 0)
                                          ],
                                        ),
                                      );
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
                                    BorderRadius.circular(
                                        16),
                                    border: Border.all(
                                      color: added
                                          ? _Zal.sage
                                          .withOpacity(0.6)
                                          : _Zal.line,
                                      width: added ? 1.3 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        clipBehavior:
                                        Clip.antiAlias,
                                        decoration:
                                        BoxDecoration(
                                          color: _Zal.sageSoft,
                                          borderRadius:
                                          BorderRadius
                                              .circular(13),
                                        ),
                                        child: hasImage
                                            ? _buildThumbImage(
                                            exercise.imageUrl,
                                            exercise
                                                .exerciseType
                                                .emoji,
                                            46)
                                            : Center(
                                          child: Text(
                                              exercise
                                                  .exerciseType
                                                  .emoji,
                                              style: const TextStyle(
                                                  fontSize:
                                                  21)),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(
                                          exercise.name,
                                          maxLines: 2,
                                          overflow:
                                          TextOverflow
                                              .ellipsis,
                                          style:
                                          GoogleFonts.inter(
                                              color:
                                              _Zal.ink,
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight
                                                  .w700),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration:
                                        BoxDecoration(
                                          color: added
                                              ? _Zal.sage
                                              : _Zal.track,
                                          shape:
                                          BoxShape.circle,
                                        ),
                                        child: Icon(
                                          added
                                              ? Icons
                                              .check_rounded
                                              : Icons
                                              .add_rounded,
                                          color: added
                                              ? Colors.white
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
                    ],
                  ),
                ),
                if (canStart)
                  Positioned(
                    bottom: 24,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SizedBox(
                        width:
                        MediaQuery.of(ctx).size.width * 0.45,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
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
                          icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20),
                          label: Text(
                            'НАЧАТЬ · ${quickDay.exercises.length}',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          style: FilledButton.styleFrom(
                            foregroundColor: _Zal.forest,
                            backgroundColor: _Zal.lime,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ).whenComplete(searchCtrl.dispose);
  }

  List<Achievement> _getAchievements(FitnessProvider provider) {
    final stats = provider.getStats();
    final streak = _statInt(stats, 'currentStreak');
    final total = _statInt(stats, 'totalWorkouts');
    final volume = _statDouble(stats, 'totalVolume');
    final week = _statInt(stats, 'workoutsThisWeek');

    double progress(num current, num goal) {
      if (goal <= 0) return 0;
      return (current / goal).clamp(0.0, 1.0).toDouble();
    }

    return [
      Achievement('🏁', 'Первый шаг', 'Проведи первую тренировку',
          'Тренировки', _Zal.sage, total >= 1, progress(total, 1),
          '1 тренировка'),
      Achievement('💪', 'Десятка', '10 полноценных тренировок',
          'Тренировки', _Zal.blue, total >= 10, progress(total, 10),
          '10 тренировок'),
      Achievement(
          '🎖️',
          'Полтинник',
          'Пройди отметку в 50 тренировок',
          'Тренировки',
          _Zal.rose,
          total >= 50,
          progress(total, 50),
          '50 тренировок'),
      Achievement('🔥', 'Серия 3', '3 дня тренировок подряд', 'Серии',
          _Zal.peach, streak >= 3, progress(streak, 3), '3 дня подряд'),
      Achievement('🚀', 'Неделя силы', '7 дней тренировок подряд',
          'Серии', _Zal.rose, streak >= 7, progress(streak, 7),
          '7 дней подряд'),
      Achievement('🏋️', 'Тонна', 'Набери 10 000 кг тоннажа', 'Объёмы',
          _Zal.peach, volume >= 10000, progress(volume, 10000),
          '10 000 кг'),
      Achievement('⚡', 'Неделя в ударе', '3 тренировки за неделю',
          'Тренировки', _Zal.yellow, week >= 3, progress(week, 3),
          '3 тренировки'),
    ];
  }
}

// ═══════════════════════════════════════════════════════════
//  GOAL RING PAINTER
// ═══════════════════════════════════════════════════════════

class _GoalRingPainter extends CustomPainter {
  final double progress;
  final double? planProgress;
  final Color accent;
  final Color trackSnapshot;
  final Color inkSnapshot;

  _GoalRingPainter({
    required this.progress,
    required this.planProgress,
    required this.accent,
  })  : trackSnapshot = _Zal.track,
        inkSnapshot = _Zal.ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackSnapshot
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
      final angle =
          -math.pi / 2 + math.pi * 2 * pp.clamp(0.0, 1.0);
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * (radius - 4.5),
        center + dir * (radius + 4.5),
        Paint()
          ..color = inkSnapshot.withOpacity(.7)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoalRingPainter old) =>
      old.progress != progress ||
          old.planProgress != planProgress ||
          old.accent != accent ||
          old.trackSnapshot != trackSnapshot ||
          old.inkSnapshot != inkSnapshot;
}

// ═══════════════════════════════════════════════════════════
//  GOAL ROUTE PAINTER
// ═══════════════════════════════════════════════════════════

class _GoalRoutePainter extends CustomPainter {
  final double progress;
  final double? planProgress;
  final List<(double, bool)> milestones;
  final Color accent;
  final bool done;
  final Color trackSnapshot;
  final Color paperSnapshot;
  final Color inkSnapshot;
  final Color mutedSnapshot;
  final Color reachedSnapshot;
  final Color flagSnapshot;

  _GoalRoutePainter({
    required this.progress,
    required this.planProgress,
    required this.milestones,
    required this.accent,
    required this.done,
  })  : trackSnapshot = _Zal.track,
        paperSnapshot = _Zal.paper,
        inkSnapshot = _Zal.ink,
        mutedSnapshot = _Zal.muted,
        reachedSnapshot = _Zal.sage,
        flagSnapshot = done ? _Zal.sage : _Zal.gold;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const left = 2.0;
    final right = size.width - 11;
    final trackW = right - left;
    if (trackW <= 0) return;

    canvas.drawRRect(
      RRect.fromLTRBR(
          left, cy - 3, right, cy + 3, const Radius.circular(3)),
      Paint()..color = trackSnapshot,
    );

    final fillW = trackW * progress.clamp(0.0, 1.0);
    if (fillW > 0.5) {
      canvas.drawRRect(
        RRect.fromLTRBR(left, cy - 3, left + fillW, cy + 3,
            const Radius.circular(3)),
        Paint()
          ..shader = LinearGradient(
              colors: [accent.withOpacity(.65), accent])
              .createShader(Rect.fromLTWH(left, cy - 3, fillW, 6)),
      );
    }

    for (final (pos, reached) in milestones) {
      final x = left + trackW * pos;
      if (reached) {
        canvas.drawCircle(
            Offset(x, cy), 2.6, Paint()..color = reachedSnapshot);
      } else {
        canvas.drawCircle(
            Offset(x, cy), 2.4, Paint()..color = paperSnapshot);
        canvas.drawCircle(
          Offset(x, cy),
          2.4,
          Paint()
            ..color = mutedSnapshot
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    }

    final pp = planProgress;
    if (pp != null) {
      final x = left + trackW * pp.clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromLTRBR(
            x - 1, cy - 7, x + 1, cy + 7, const Radius.circular(1)),
        Paint()..color = inkSnapshot.withOpacity(.75),
      );
    }

    if (progress > 0.005) {
      final x = left + fillW;
      canvas.drawCircle(Offset(x, cy), 6.5,
          Paint()..color = accent.withOpacity(.25));
      canvas.drawCircle(
          Offset(x, cy), 4, Paint()..color = accent);
      canvas.drawCircle(
          Offset(x, cy), 1.7, Paint()..color = Colors.white);
    }

    final poleX = size.width - 4;
    canvas.drawLine(
      Offset(poleX, cy - 7),
      Offset(poleX, cy + 6),
      Paint()
        ..color = flagSnapshot.withOpacity(.9)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    final pennant = Path()
      ..moveTo(poleX, cy - 7)
      ..lineTo(poleX - 7, cy - 4.2)
      ..lineTo(poleX, cy - 1.4)
      ..close();
    canvas.drawPath(pennant, Paint()..color = flagSnapshot);
  }

  @override
  bool shouldRepaint(covariant _GoalRoutePainter old) =>
      old.progress != progress ||
          old.planProgress != planProgress ||
          old.milestones != milestones ||
          old.accent != accent ||
          old.done != done ||
          old.trackSnapshot != trackSnapshot ||
          old.paperSnapshot != paperSnapshot ||
          old.inkSnapshot != inkSnapshot ||
          old.mutedSnapshot != mutedSnapshot ||
          old.reachedSnapshot != reachedSnapshot ||
          old.flagSnapshot != flagSnapshot;
}

// ═══════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═══════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final Color accent;
  final String? action;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cb = onAction;
    final label = action;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 3,
          height: 42,
          decoration: BoxDecoration(
              color: accent, borderRadius: BorderRadius.circular(4)),
        ),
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
                            fontSize: 23,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label,
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 9,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(width: 5),
                    Icon(Icons.arrow_outward_rounded,
                        color: _Zal.muted, size: 12),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final Color accent;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> children;
  final double horizontalPadding;

  const _SectionBlock({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.action,
    this.onAction,
    required this.children,
    this.horizontalPadding = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          horizontalPadding, 38, horizontalPadding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            number: number,
            title: title,
            subtitle: subtitle,
            accent: accent,
            action: action,
            onAction: onAction,
          ),
          const SizedBox(height: 21),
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
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        borderRadius: BorderRadius.circular(21),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: _Zal.line, width: 1),
            boxShadow: [
              BoxShadow(
                color: Zal.cardShadow,
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;
  final double height;

  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
    value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fullWidth = constraints.maxWidth;
            final progressWidth = fullWidth * progress;
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: trackColor),
                if (progress > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: progressWidth,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 750),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                if (progress > 0.025 && fullWidth > 0)
                  Positioned(
                    left: (progressWidth - height * 0.72)
                        .clamp(0.0, fullWidth - height * 0.68)
                        .toDouble(),
                    top: height * 0.16,
                    child: Container(
                      width: height * 0.68,
                      height: height * 0.68,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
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
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
            color: _Zal.line, borderRadius: BorderRadius.circular(5)),
      ),
    );
  }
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
      heightFactor: 0.40,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 18),
          Text('Настройки спорта',
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('Фон шапки для каждой темы и шрифт заголовка',
              style:
              GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
          const SizedBox(height: 20),
          _SettingsAction(
            icon: Icons.landscape_rounded,
            title: 'Фон шапки',
            subtitle:
            '${isDark ? 'Тёмная тема' : 'Светлая тема'} · $backgroundName',
            onTap: () => Navigator.pop(context, 'background'),
          ),
          const SizedBox(height: 9),
          _SettingsAction(
            icon: Icons.font_download_rounded,
            title: 'Шрифт заголовка',
            subtitle: '10 характеров · сейчас «$fontName»',
            onTap: () => Navigator.pop(context, 'font'),
          ),
        ],
      ),
    );
  }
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

class Achievement {
  final String emoji;
  final String title;
  final String description;
  final String category;
  final Color color;
  final bool isUnlocked;
  final double progress;
  final String requirement;

  const Achievement(
      this.emoji,
      this.title,
      this.description,
      this.category,
      this.color,
      this.isUnlocked,
      this.progress,
      this.requirement,
      );
}

class _QuickItemData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color soft;
  final Color deep;
  final VoidCallback onTap;

  const _QuickItemData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.soft,
    required this.deep,
    required this.onTap,
  });
}

// ═══════════════════════════════════════════════════════════
//  ЦЕЛИ — вспомогательные функции
// ═══════════════════════════════════════════════════════════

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
  final d = t.isAscending
      ? value - t.startValue
      : t.startValue - value;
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
  const m = [
    'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
    'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
  ];
  return '${d.day} ${m[d.month - 1]}';
}

String _goalNumber(double value) {
  if (!value.isFinite) return '0';
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}

String _targetTypeLabelLocal(FitnessTargetType type) {
  final key = type.name.toLowerCase();
  if (key.contains('strength')) return 'Сила';
  if (key.contains('cardio')) return 'Кардио';
  if (key.contains('bodyweight')) return 'Свой вес';
  if (key.contains('body')) return 'Тело';
  if (key.contains('volume')) return 'Объём';
  if (key.contains('boxing')) return 'Бокс';
  if (key.contains('hold')) return 'Статика';
  if (key.contains('endurance')) return 'Выносливость';
  return 'Личная цель';
}

Widget _goalMissionTile(BuildContext context, FitnessTarget target,
    FitnessProvider provider) {
  final progress = _goalProgress(target);
  final accent = target.accentColor;
  final done = progress >= .999;
  final hasPlan = target.hasPlan;
  final showPlanMarks = hasPlan && !done;

  Exercise? exercise;
  final exerciseId = target.exerciseId;
  if (exerciseId != null && exerciseId.isNotEmpty) {
    for (final item in provider.exercises) {
      if (item.id == exerciseId) {
        exercise = item;
        break;
      }
    }
  }
  final imagePath = exercise?.imageUrl;
  final emoji = exercise?.exerciseType.emoji ?? target.type.emoji;

  final remaining = target.isAscending
      ? (target.targetValue - target.currentValue)
      .clamp(0.0, double.infinity)
      .toDouble()
      : (target.currentValue - target.targetValue)
      .clamp(0.0, double.infinity)
      .toDouble();

  final tileHeight = hasPlan ? 168.0 : 140.0;
  final (statusLabel, statusColor, statusIcon) = hasPlan
      ? _planStatusInfo(target)
      : ('', _Zal.muted, Icons.route_rounded);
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
  final planPos =
  planValue != null ? _goalPosOf(target, planValue) : null;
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
      : ('$days ДН',
  days != null && days <= 7 ? _Zal.peach : _Zal.muted);

  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: FitnessTargetDetailsScreen(target: target),
            ),
          ),
        );
      },
      borderRadius: BorderRadius.horizontal(
          left: Radius.circular(tileHeight / 2)),
      child: Ink(
        height: tileHeight,
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.horizontal(
              left: Radius.circular(tileHeight / 2)),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Zal.cardShadow,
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
                            child: imagePath != null &&
                                imagePath.isNotEmpty
                                ? _AppImage(
                              path: imagePath,
                              fit: BoxFit.cover,
                              fallback: Center(
                                child: Text(emoji,
                                    style: const TextStyle(
                                        fontSize: 32)),
                              ),
                            )
                                : Center(
                              child: Text(emoji,
                                  style: const TextStyle(
                                      fontSize: 32)),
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
                            border: Border.all(
                                color: statusColor, width: 1.6),
                            boxShadow: [
                              BoxShadow(
                                  color:
                                  statusColor.withOpacity(.3),
                                  blurRadius: 8),
                            ],
                          ),
                          child: Icon(statusIcon,
                              color: statusColor, size: 13),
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
                                : _targetTypeLabelLocal(target.type)
                                .toUpperCase(),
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
                      target.name.trim().isEmpty
                          ? 'Личная цель'
                          : target.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w900),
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
                              letterSpacing: .3,
                            ),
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
                                    color:
                                    statusColor.withOpacity(.5),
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
                              size: 9,
                              color: _Zal.muted.withOpacity(.8)),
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
                            Text(
                                'осталось ${_goalNumber(remaining)} ${target.unit}',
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
                              size: 10,
                              color: _Zal.peach.withOpacity(.8)),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Темп не задан · открой миссию и настрой маршрут',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color:
                                _Zal.peach.withOpacity(.75),
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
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

Widget _goalOverviewChip(String label, Color color) {
  return Container(
    padding:
    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(.10),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(.30)),
    ),
    child: Text(label,
        style: GoogleFonts.inter(
            color: color,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: .6)),
  );
}
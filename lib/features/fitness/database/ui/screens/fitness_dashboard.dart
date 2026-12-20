// features/fitness/ui/screens/fitness_dashboard_screen.dart
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../zal_nav_bar.dart';
import '../../../../ladder/providers/ladder_provider.dart';
import '../../../../ladder/ui/widgets/ladder_entry_card.dart';
import '../../../../nutrition/providers/nutrition_provider.dart';
import '../../../../nutrition/ui/screens/fuel_dashboard_screen.dart';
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

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE — LIGHT EDITORIAL (Fitness)
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);
  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF5E8E9);
  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EEF6);
  static const yellow = Color(0xFFC49B42);
  static const yellowSoft = Color(0xFFF5EFE0);
  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF5ECE6);
  static const track = Color(0xFFE9ECE6);
  static const dark = Color(0xFF202720);
  static const gold = Color(0xFFB98A3E);
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 6) return 'Доброй ночи';
  if (h < 12) return 'Доброе утро';
  if (h < 18) return 'Добрый день';
  return 'Добрый вечер';
}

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

// ═══════════════════════════════════════════════════════════════════
// DASHBOARD
// ═══════════════════════════════════════════════════════════════════
class FitnessDashboard extends StatefulWidget {
  final bool isDark;
  const FitnessDashboard({super.key, this.isDark = false});

  @override
  State<FitnessDashboard> createState() => _FitnessDashboardState();
}

class _FitnessDashboardState extends State<FitnessDashboard>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late AnimationController _pulseController;
  late final AnimationController _entranceController;
  NutritionProvider? _nutritionProvider;
  Future<NutritionProvider>? _nutritionFuture;
  String _avatarEmoji = '💪';
  String _profileName = 'Атлет';
  double _savedWeight = 0;
  String _heroBgImage = 'assets/images/nature_hero4.jpg';
  bool _showAllTargets = false;
  int _statsPeriod = 0;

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

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..forward();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _avatarEmoji = prefs.getString('avatar_emoji') ?? '💪';
      _profileName = prefs.getString('profile_name') ?? 'Александр';
      _savedWeight = prefs.getDouble('profile_weight') ?? 0;
      _heroBgImage = prefs.getString('fitness_hero_bg') ??
          'assets/images/nature_hero4.jpg';
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pulseController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  Future<NutritionProvider> _getNutritionProvider() {
    _nutritionFuture ??= _initNutritionProvider();
    return _nutritionFuture!;
  }

  Future<NutritionProvider> _initNutritionProvider() async {
    try {
      final existing = context.read<NutritionProvider>();
      _nutritionProvider = existing;
      return existing;
    } catch (_) {}
    final provider = NutritionProvider();
    await provider.init();
    _nutritionProvider = provider;
    return provider;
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
      await prefs.setString('fitness_hero_bg', result);
      if (mounted) setState(() => _heroBgImage = result);
      HapticFeedback.lightImpact();
    }
  }

  // ═════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final stats = provider.getStats();
    final activeSession = provider.activeSession;

    return Scaffold(
      backgroundColor: _Zal.canvas,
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
                child: _appear(0.16, _activeProgramSection(provider, activeSession)),
              ),
              SliverToBoxAdapter(child: _appear(0.27, _programsSection(provider))),
              SliverToBoxAdapter(child: _appear(0.33, _ladderSection(provider))),
              SliverToBoxAdapter(child: _appear(0.38, _targetsSection(provider))),
              SliverToBoxAdapter(child: _appear(0.49, _progressSection(provider, stats))),
              SliverToBoxAdapter(child: _appear(0.60, _extraSection(provider))),
              SliverToBoxAdapter(child: _appear(0.71, _achievementsSection(provider))),
              SliverToBoxAdapter(child: _appear(0.82, _quickActionsSection(provider, stats))),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 48, 22, 140),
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

  // ═════════════════════════════════════════════════════════════════
  // IMAGE HELPERS
  // ═════════════════════════════════════════════════════════════════
  Widget _buildProgramCover(String path) {
    return _AppImage(
      path: path,
      fit: BoxFit.cover,
      fallback: const ColoredBox(color: _Zal.sageSoft),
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

  // ═════════════════════════════════════════════════════════════════
  // HERO
  // ═════════════════════════════════════════════════════════════════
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
        final completedSets = item.sets
            .where((set) => set.status == SetStatus.completed && !set.isWarmup);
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

    Widget stat({
      required String label,
      required String value,
      required String hint,
      required Color accent,
      required VoidCallback onTap,
      double valueSize = 20,
    }) {
      return Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            borderRadius: BorderRadius.circular(13),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(.72),
                          fontSize: 7.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .75)),
                  const SizedBox(height: 8),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: valueSize,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.8)),
                  const SizedBox(height: 5),
                  Text(hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: accent, fontSize: 7.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: SizedBox(
        height: 430,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _AppImage(
              path: _heroBgImage,
              fit: BoxFit.cover,
              fallback: const ColoredBox(color: _Zal.sageSoft),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(.12),
                    Colors.black.withOpacity(.25),
                    Colors.black.withOpacity(.82),
                  ],
                  stops: const [0, .48, 1],
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 12,
              left: 18,
              right: 18,
              child: Row(
                children: [
                  Text('Fitness',
                      style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.8)),
                  const Spacer(),
                  Material(
                    color: Colors.black.withOpacity(.28),
                    borderRadius: BorderRadius.circular(15),
                    child: PopupMenuButton<String>(
                      tooltip: 'Настройки фитнеса',
                      icon: const Icon(Icons.tune_rounded,
                          color: Colors.white, size: 21),
                      color: _Zal.paper,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: _Zal.line)),
                      onSelected: (value) {
                        if (value == 'background') _openBackgroundPicker();
                        if (value == 'profile') _showEditProfileDialog(provider);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'background',
                          child: Row(children: [
                            Icon(Icons.wallpaper_rounded,
                                color: _Zal.sage, size: 19),
                            SizedBox(width: 10),
                            Text('Фон шапки',
                                style: TextStyle(color: _Zal.ink)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'profile',
                          child: Row(children: [
                            Icon(Icons.person_outline_rounded,
                                color: _Zal.sage, size: 19),
                            SizedBox(width: 10),
                            Text('Профиль',
                                style: TextStyle(color: _Zal.ink)),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 17,
              child: Column(
                children: [
                  Row(
                    children: [
                      stat(
                          label: 'Тренировки',
                          value: '$workoutsCount',
                          hint: periodLabel,
                          accent: _Zal.lime,
                          onTap: () =>
                              setState(() => _statsPeriod = (_statsPeriod + 1) % 3)),
                      Container(width: 1, height: 48, color: Colors.white24),
                      stat(
                          label: 'Тоннаж',
                          value: _formatTonnage(tonnage),
                          hint: periodLabel,
                          accent: _Zal.sage,
                          onTap: () =>
                              setState(() => _statsPeriod = (_statsPeriod + 1) % 3)),
                      Container(width: 1, height: 48, color: Colors.white24),
                      stat(
                          label: 'Цели',
                          value: '$targetTotal',
                          hint: '$targetActive актуальны',
                          accent: _Zal.peach,
                          onTap: () => _openTargets(provider)),
                      Container(width: 1, height: 48, color: Colors.white24),
                      stat(
                          label: 'Топ упражнение',
                          value: favorite?.name ?? '—',
                          hint: rankedExercises.isEmpty
                              ? 'ПОКА НЕТ ДАННЫХ'
                              : '${rankedExercises.first.value} раз · рейтинг',
                          accent: _Zal.blue,
                          valueSize: 11.5,
                          onTap: () => _showExerciseRanking(provider)),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text('Нажми на показатель, чтобы открыть подробности',
                      style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(.48),
                          fontSize: 8,
                          letterSpacing: .2)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTonnage(double value) {
    if (value >= 100000) return '${(value / 1000).toStringAsFixed(0)} т';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)} т';
    return '${value.toStringAsFixed(0)} кг';
  }

  void _showExerciseRanking(FitnessProvider provider) {
    final counts = <String, int>{};
    for (final log in provider.logs
        .where((item) => item.status == WorkoutDayStatus.completed)) {
      for (final item in log.exercisesLog) {
        if (item.sets
            .any((set) => set.status == SetStatus.completed && !set.isWarmup)) {
          counts.update(item.exerciseId, (value) => value + 1, ifAbsent: () => 1);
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
        constraints:
        BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * .78),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                    color: _Zal.line, borderRadius: BorderRadius.circular(5)),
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
                    const Icon(Icons.leaderboard_rounded,
                        color: _Zal.gold, size: 26),
                  ],
                ),
              ),
              Flexible(
                child: ranking.isEmpty
                    ? Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text('Завершённые тренировки пока не содержат упражнений.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(color: _Zal.muted)),
                )
                    : ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                  itemCount: ranking.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 7),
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
                            child: Text('${index + 1}'.padLeft(2, '0'),
                                style: GoogleFonts.manrope(
                                    color: accent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900)),
                          ),
                          ClipOval(
                            child: SizedBox(
                              width: 46,
                              height: 46,
                              child: _buildThumbImage(
                                  exercise?.imageUrl,
                                  exercise?.exerciseType.emoji ?? '🏋️',
                                  46),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(exercise?.name ?? 'Упражнение',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 8),
                          Text('${entry.value}×',
                              style: GoogleFonts.manrope(
                                  color: accent,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900)),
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

  // ═════════════════════════════════════════════════════════════════
  // ACTIVE PROGRAM
  // ═════════════════════════════════════════════════════════════════
  Widget _activeProgramSection(
      FitnessProvider provider, ProgramSession? session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 34, 22, 17),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 42,
                decoration: BoxDecoration(
                    color: _Zal.sage, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('01  ·  Активная программа',
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 21,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.6)),
                    const SizedBox(height: 5),
                    Text(
                        session == null
                            ? 'Выбери план и начни двигаться к результату'
                            : 'Продолжай с того места, где остановился',
                        style:
                        GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
            ],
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
                  child: const ProgramBuilderScreen(isDark: false),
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
                  color: const Color(0xFF344333).withOpacity(.035),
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
                  child: const Icon(Icons.add_rounded,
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
                const Icon(Icons.arrow_forward_rounded,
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
      orElse: () => WorkoutProgram(id: '', name: 'Неизвестная программа'),
    );
    final progress = session.progressPercent;
    final currentDayIndex = session.currentDayIndex;
    final hasCover =
        program.backgroundImage != null && program.backgroundImage!.isNotEmpty;

    void open() {
      HapticFeedback.selectionClick();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider.value(
            value: provider,
            child: ActiveProgramScreen(program: program, isDark: false),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: GestureDetector(
        onTap: open,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF344333).withOpacity(.08),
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
                    fallback: const ColoredBox(color: _Zal.sageSoft),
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
                        Container(
                          width: 33,
                          height: 33,
                          decoration: BoxDecoration(
                              color: _Zal.lime.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(11)),
                          child: const Icon(Icons.play_arrow_rounded,
                              color: _Zal.lime, size: 19),
                        ),
                        const SizedBox(width: 10),
                        Text('ПРОДОЛЖИТЬ ПУТЬ',
                            style: GoogleFonts.inter(
                                color: _Zal.lime,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5)),
                        const Spacer(),
                        Text('${(progress * 100).round()}%',
                            style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 18),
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
                    const SizedBox(height: 7),
                    Text(
                        'День ${currentDayIndex + 1} из ${program.days.length} · ${program.sessionDurationMinutes} мин',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.69),
                            fontSize: 12,
                            height: 1.45)),
                    const SizedBox(height: 16),
                    _ProgressTrack(
                      value: progress,
                      color: _Zal.lime,
                      trackColor: Colors.white.withOpacity(0.18),
                      height: 6,
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: open,
                        icon: const Icon(Icons.play_arrow_rounded, size: 19),
                        label: Text('Продолжить',
                            style: GoogleFonts.inter(
                                fontSize: 13, fontWeight: FontWeight.w800)),
                        style: FilledButton.styleFrom(
                          foregroundColor: _Zal.forest,
                          backgroundColor: _Zal.lime,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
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

  // ═════════════════════════════════════════════════════════════════
  // SECTIONS
  // ═════════════════════════════════════════════════════════════════
  Widget _achievementsSection(FitnessProvider provider) {
    return _SectionBlock(
      number: '06',
      title: 'Достижения',
      subtitle: 'Твой путь в наградах',
      accent: _Zal.gold,
      children: [_buildAchievementsStrip(provider)],
    );
  }

  Widget _targetsSection(FitnessProvider provider) {
    final subtitle = provider.activeTargets.isEmpty
        ? 'Начни свой путь'
        : 'К чему ты идёшь · ${provider.activeTargets.length} активных';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 38, 18, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 3,
                height: 42,
                decoration: BoxDecoration(
                  color: _Zal.peach,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('03',
                            style: GoogleFonts.inter(
                                color: _Zal.peach,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text('Мои цели',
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
              Material(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(30),
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _openTargets(provider);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 11, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Изменить',
                            style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 9,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 5),
                        const Icon(Icons.arrow_outward_rounded,
                            color: _Zal.muted, size: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 21),
        _buildTargetsPreview(provider),
      ],
    );
  }

  Widget _quickActionsSection(
      FitnessProvider provider, Map<String, dynamic> stats) {
    final items = [
      _QuickItemData(
        title: 'Начать тренировку',
        subtitle: 'Быстрый старт',
        icon: Icons.play_arrow_rounded,
        soft: _Zal.peachSoft,
        deep: _Zal.peach,
        onTap: () => _quickStartWorkout(provider),
      ),
      _QuickItemData(
        title: 'Упражнения',
        subtitle: 'Библиотека',
        icon: Icons.fitness_center_rounded,
        soft: _Zal.roseSoft,
        deep: _Zal.rose,
        onTap: () => _openExerciseLibrary(provider),
      ),
      _QuickItemData(
        title: 'Дневник',
        subtitle: 'Все тренировки',
        icon: Icons.book_rounded,
        soft: _Zal.blueSoft,
        deep: _Zal.blue,
        onTap: () => _openWorkoutLog(provider),
      ),
      _QuickItemData(
        title: 'Самочувствие',
        subtitle: 'Настроение',
        icon: Icons.mood_rounded,
        soft: _Zal.sageSoft,
        deep: _Zal.sage,
        onTap: () => _openWellbeing(provider),
      ),
    ];
    return _SectionBlock(
      number: '07',
      title: 'Быстрый старт',
      subtitle: 'Нужное — в одно касание',
      accent: _Zal.peach,
      children: [_buildAdaptiveGrid(items)],
    );
  }

  Widget _programsSection(FitnessProvider provider) {
    return _SectionBlock(
      number: '02',
      title: 'Создание программ',
      subtitle: 'Собери план под свои задачи',
      accent: _Zal.sage,
      action: 'Все',
      onAction: () => _showProgramsList(context, provider),
      children: [_buildProgramsRow(provider)],
    );
  }

  // ═════════════════════════════════════════════════════════════════
// LADDER · ЛЕСЕНКА
// ═════════════════════════════════════════════════════════════════
  Widget _ladderSection(FitnessProvider provider) {
    LadderProvider? ladder;
    try {
      ladder = context.read<LadderProvider>();
    } catch (_) {}

    // Если провайдер лесенки не подключён — секция не показывается,
    // чтобы не ломать дашборд на случай отключённого модуля.
    if (ladder == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 32, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 3,
                height: 42,
                decoration: BoxDecoration(
                  color: _Zal.sage,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '2.5',
                          style: GoogleFonts.inter(
                            color: _Zal.sage,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Быстрая игра',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 23,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Лесенка на турнике, брусьях или полу — до отказа',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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

  Widget _progressSection(
      FitnessProvider provider, Map<String, dynamic> stats) {
    return _SectionBlock(
      number: '04',
      title: 'Мой прогресс',
      subtitle: 'Каждый день — шаг вперёд',
      accent: _Zal.blue,
      action: 'Отчёт',
      onAction: () => _openProgress(provider),
      children: [_buildProgressCards(provider, stats)],
    );
  }

  Widget _extraSection(FitnessProvider provider) {
    final items = [
      _QuickItemData(
        title: 'Шаблоны',
        subtitle: 'Пресеты',
        icon: Icons.bookmark_border_rounded,
        soft: _Zal.roseSoft,
        deep: _Zal.rose,
        onTap: () {
          HapticFeedback.selectionClick();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Шаблоны скоро появятся'),
            backgroundColor: _Zal.paper,
            behavior: SnackBarBehavior.floating,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ));
        },
      ),
      _QuickItemData(
        title: 'Фотографии',
        subtitle: 'Прогресс в кадрах',
        icon: Icons.photo_library_outlined,
        soft: _Zal.peachSoft,
        deep: _Zal.peach,
        onTap: () => _openPhotoComparison(provider),
      ),
      _QuickItemData(
        title: 'История',
        subtitle: 'Программы',
        icon: Icons.history_rounded,
        soft: _Zal.blueSoft,
        deep: _Zal.blue,
        onTap: () => _openCompletedPrograms(provider),
      ),
      _QuickItemData(
        title: 'Самочувствие',
        subtitle: 'Сон и энергия',
        icon: Icons.self_improvement_rounded,
        soft: _Zal.sageSoft,
        deep: _Zal.sage,
        onTap: () => _openWellbeing(provider),
      ),
    ];
    return _SectionBlock(
      number: '05',
      title: 'Больше возможностей',
      subtitle: 'Инструменты для роста',
      accent: _Zal.yellow,
      children: [_buildAdaptiveGrid(items)],
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // ACHIEVEMENTS
  // ═════════════════════════════════════════════════════════════════
  Widget _buildAchievementsStrip(FitnessProvider provider) {
    final achievements = _getAchievements(provider);
    achievements.sort(
            (a, b) => (b.isUnlocked ? 1 : 0).compareTo(a.isUnlocked ? 1 : 0));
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
                  color: isLocked ? _Zal.line : a.color.withOpacity(0.45)),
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
                        size: 14),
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
                        color: _Zal.muted, fontSize: 9.5)),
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

  // ═════════════════════════════════════════════════════════════════
  // TARGETS PREVIEW
  // ═════════════════════════════════════════════════════════════════
  Widget _buildTargetsPreview(FitnessProvider provider) {
    final active = provider.activeTargets;
    if (active.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: _buildEmptyTarget(provider),
      );
    }

    final planned = active.where((t) => t.hasPlan).toList();
    final onTrackCount = planned
        .where((t) =>
    t.planStatus == TargetPlanStatus.onTrack ||
        t.planStatus == TargetPlanStatus.ahead)
        .length;
    final behindCount =
        planned.where((t) => t.planStatus == TargetPlanStatus.behind).length;
    final noPlanCount = active.length - planned.length;
    final visible = _showAllTargets ? active.length : math.min(active.length, 2);

    return Padding(
      padding: const EdgeInsets.only(left: 18),
      child: Column(
        children: [
          if (planned.isNotEmpty || noPlanCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 18, bottom: 12),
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
          for (var i = 0; i < visible; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _goalMissionTile(active[i], provider),
          ],
          if (active.length > 2)
            Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _showAllTargets = !_showAllTargets);
                  },
                  icon: Icon(
                    _showAllTargets
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: _Zal.sage,
                  ),
                  label: Text(
                    _showAllTargets
                        ? 'Свернуть'
                        : 'Показать ещё ${active.length - 2}',
                    style: GoogleFonts.inter(
                        color: _Zal.sage, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ],
      ),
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
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: .6)),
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
        return ('Опережение +${_goalNumber(t.planDelta ?? 0)}', _Zal.sage,
        Icons.trending_up_rounded);
      case TargetPlanStatus.onTrack:
        return ('В графике', _Zal.sage, Icons.check_circle_rounded);
      case TargetPlanStatus.behind:
        return ('Отставание −${_goalNumber((t.planDelta ?? 0).abs())}', _Zal.rose,
        Icons.trending_down_rounded);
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

  String _goalNumber(double value) {
    if (!value.isFinite) return '0';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  Widget _goalMissionTile(FitnessTarget target, FitnessProvider provider) {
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
                child: FitnessTargetDetailsScreen(
                    target: target, isDark: false),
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
                                        style: const TextStyle(
                                            fontSize: 32))),
                              )
                                  : Center(
                                  child: Text(emoji,
                                      style: const TextStyle(
                                          fontSize: 32))),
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
                              border:
                              Border.all(color: statusColor, width: 1.6),
                              boxShadow: [
                                BoxShadow(
                                    color: statusColor.withOpacity(.3),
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

  Widget _buildEmptyTarget(FitnessProvider provider) {
    return InkWell(
      onTap: () => _openTargets(provider),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(22),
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
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _Zal.sageSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.sage.withOpacity(0.25)),
              ),
              child: const Icon(Icons.add_rounded,
                  color: _Zal.sage, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Поставить первую цель',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Например, жим 100 кг',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_outward_rounded,
                color: _Zal.muted, size: 17),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // QUICK GRID
  // ═════════════════════════════════════════════════════════════════
  Widget _buildAdaptiveGrid(List<_QuickItemData> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 146,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildQuickCard(items[index]),
    );
  }

  Widget _buildQuickCard(_QuickItemData item) {
    return _PressCard(
      onTap: () {
        HapticFeedback.lightImpact();
        item.onTap();
      },
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: item.soft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.deep, size: 18),
              ),
              const Spacer(),
              const Icon(Icons.arrow_outward_rounded,
                  color: _Zal.muted, size: 14),
            ],
          ),
          const Spacer(),
          Text(item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.2)),
          const SizedBox(height: 3),
          Text(item.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PROGRAMS
  // ═════════════════════════════════════════════════════════════════
  Widget _buildProgramsRow(FitnessProvider provider) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Transform.translate(
      offset: const Offset(-22, 0),
      child: SizedBox(
        width: screenWidth,
        height: 180,
        child: ListView.separated(
          padding: const EdgeInsets.only(left: 16, right: 0),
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
              child: const ProgramBuilderScreen(isDark: false),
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
              decoration: const BoxDecoration(
                  color: _Zal.sageSoft, shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, color: _Zal.sage),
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
    final hasBg = p.backgroundImage != null && p.backgroundImage!.isNotEmpty;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: isActive
                  ? ActiveProgramScreen(program: p, isDark: false)
                  : ProgramViewScreen(program: p, isDark: false),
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
              color: const Color(0xFF344333).withOpacity(.05),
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
                fallback: const ColoredBox(color: _Zal.sageSoft),
              ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: hasBg
                      ? [Colors.transparent, Colors.black.withOpacity(0.82)]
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
                        child:
                        Text(p.emoji, style: const TextStyle(fontSize: 16)),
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
                  Text('${p.days.length} дней · ${p.sessionDurationMinutes} мин',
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

  // ═════════════════════════════════════════════════════════════════
  // PROGRESS
  // ═════════════════════════════════════════════════════════════════
  Widget _buildProgressCards(
      FitnessProvider provider, Map<String, dynamic> stats) {
    final streak = _statInt(stats, 'currentStreak');
    final total = _statInt(stats, 'totalWorkouts');
    final week = _statInt(stats, 'workoutsThisWeek');
    const weekGoal = 4;
    void open() => _openProgress(provider);

    return Row(
      children: [
        Expanded(
          child: _buildProgressCard(
            title: 'Серия',
            value: '$streak',
            unit: 'дн.',
            label: 'подряд',
            deep: _Zal.peach,
            progress: (streak / 30).clamp(0.0, 1.0).toDouble(),
            onTap: open,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _buildProgressCard(
            title: 'Всего',
            value: '$total',
            unit: '',
            label: 'тренировок',
            deep: _Zal.rose,
            progress: (total / 50).clamp(0.0, 1.0).toDouble(),
            onTap: open,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _buildProgressCard(
            title: 'Неделя',
            value: '$week',
            unit: '/$weekGoal',
            label: 'тренировок',
            deep: _Zal.sage,
            progress: (week / weekGoal).clamp(0.0, 1.0).toDouble(),
            onTap: open,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard({
    required String title,
    required String value,
    required String unit,
    required String label,
    required Color deep,
    required double progress,
    required VoidCallback onTap,
  }) {
    return _PressCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 10, letterSpacing: .5)),
              const Spacer(),
              const Icon(Icons.arrow_outward_rounded,
                  size: 12, color: _Zal.muted),
            ],
          ),
          const SizedBox(height: 8),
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
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        height: 1)),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 2),
                Text(unit,
                    style: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 11)),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
          const SizedBox(height: 12),
          _ProgressTrack(
              value: progress,
              color: deep,
              trackColor: _Zal.track,
              height: 4),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // NAVIGATION
  // ═════════════════════════════════════════════════════════════════
  void _openTargets(FitnessProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const FitnessTargetsScreen(isDark: false),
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
          child: const ProgressScreen(isDark: false),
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
          child: const WorkoutLogScreen(isDark: false),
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
          child: const ExerciseLibraryScreen(isDark: false),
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
          child: const WellbeingScreen(isDark: false),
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
          child: const PhotoComparisonScreen(isDark: false),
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
          child: const CompletedProgramsScreen(isDark: false),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PROGRAMS SHEET
  // ═════════════════════════════════════════════════════════════════
  void _showProgramsList(BuildContext context, FitnessProvider provider) {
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
                  child: const Icon(Icons.close_rounded, color: _Zal.muted),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: provider.programs.isEmpty
                  ? Center(
                  child: Text('Пока нет программ',
                      style: GoogleFonts.inter(color: _Zal.muted)))
                  : ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: provider.programs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = provider.programs[i];
                  return _PressCard(
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: provider,
                            child: ProgramViewScreen(
                                program: p, isDark: false),
                          ),
                        ),
                      );
                    },
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: SizedBox(
                            width: 78,
                            height: 66,
                            child: (p.backgroundImage != null &&
                                p.backgroundImage!.isNotEmpty)
                                ? _buildProgramCover(p.backgroundImage!)
                                : Container(
                              color: _Zal.sageSoft,
                              alignment: Alignment.center,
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
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text(
                                  '${p.days.length} дней · ${p.sessionDurationMinutes} мин',
                                  style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: 11)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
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

  // ═════════════════════════════════════════════════════════════════
  // QUICK START WORKOUT
  // ═════════════════════════════════════════════════════════════════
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
            query.isEmpty || e.name.toLowerCase().contains(query))
                .toList();
            final canStart = quickDay.exercises.isNotEmpty;

            return Stack(
              children: [
                Container(
                  height: MediaQuery.of(ctx).size.height * 0.85,
                  decoration: const BoxDecoration(
                    color: _Zal.canvas,
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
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
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.bolt_rounded,
                                color: _Zal.sage, size: 23),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                            child: Text('${quickDay.exercises.length} выбрано',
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
                          prefixIcon: const Icon(Icons.search_rounded,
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
                            icon: const Icon(Icons.close_rounded,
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
                              borderSide: const BorderSide(color: _Zal.line)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(
                                  color: _Zal.sage, width: 1.3)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                            child: Text('Упражнения не найдены',
                                style: GoogleFonts.inter(
                                    color: _Zal.muted, fontSize: 12)))
                            : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 105),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 7),
                          itemBuilder: (context, index) {
                            final exercise = filtered[index];
                            final added = quickDay.exercises
                                .any((item) =>
                            item.exerciseId == exercise.id);
                            final hasImage = exercise.imageUrl != null &&
                                exercise.imageUrl!.isNotEmpty;
                            return Material(
                              color: _Zal.paper,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheetState(() {
                                    if (added) {
                                      quickDay.exercises.removeWhere(
                                              (item) =>
                                          item.exerciseId ==
                                              exercise.id);
                                    } else {
                                      quickDay.exercises.add(
                                        WorkoutExercise(
                                          id:
                                          'quick_ex_${quickDay.exercises.length}',
                                          exerciseId: exercise.id,
                                          order:
                                          quickDay.exercises.length,
                                          sets: [
                                            ExerciseSet(
                                                setNumber: 1,
                                                reps: 10,
                                                weight: 0),
                                          ],
                                        ),
                                      );
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11, vertical: 9),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(16),
                                    border: Border.all(
                                      color: added
                                          ? _Zal.sage.withOpacity(0.6)
                                          : _Zal.line,
                                      width: added ? 1.3 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: _Zal.sageSoft,
                                          borderRadius:
                                          BorderRadius.circular(13),
                                        ),
                                        child: hasImage
                                            ? _buildThumbImage(
                                            exercise.imageUrl,
                                            exercise.exerciseType
                                                .emoji,
                                            46)
                                            : Center(
                                            child: Text(
                                                exercise.exerciseType
                                                    .emoji,
                                                style: const TextStyle(
                                                    fontSize: 21))),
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
                                          color: added
                                              ? _Zal.sage
                                              : _Zal.track,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          added
                                              ? Icons.check_rounded
                                              : Icons.add_rounded,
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
                        width: MediaQuery.of(ctx).size.width * 0.45,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: provider,
                                  child: WorkoutExecutionScreen(
                                      day: quickDay, isDark: false),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: Text(
                            'НАЧАТЬ · ${quickDay.exercises.length}',
                            style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          style: FilledButton.styleFrom(
                            foregroundColor: _Zal.forest,
                            backgroundColor: _Zal.lime,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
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

  // ═════════════════════════════════════════════════════════════════
  // PROFILE DIALOG
  // ═════════════════════════════════════════════════════════════════
  void _showEditProfileDialog(FitnessProvider provider) {
    final controller = TextEditingController(
        text: _profileName.isNotEmpty
            ? _profileName
            : (provider.profile?.name ?? ''));
    const emojis = [
      '💪', '🏋️', '🏃', '🧘', '🚴', '🤸', '🥊',
      '🔥', '⚡', '🦁', '🐺', '🦅', '👑', '🎯'
    ];
    String selectedEmoji = _avatarEmoji;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
            child: _SheetFrame(
              heightFactor: 0.78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 18),
                  Text('ПРОФИЛЬ',
                      style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0)),
                  const SizedBox(height: 4),
                  Text('Атлет',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: controller,
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Введите имя',
                      hintStyle: GoogleFonts.inter(color: _Zal.muted),
                      filled: true,
                      fillColor: _Zal.paper,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('АВАТАР',
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: emojis.map((emoji) {
                      final selected = selectedEmoji == emoji;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => selectedEmoji = emoji);
                        },
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: selected ? _Zal.sageSoft : _Zal.paper,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: selected ? _Zal.sage : _Zal.line,
                                width: 1.5),
                          ),
                          child: Center(
                              child: Text(emoji,
                                  style: const TextStyle(fontSize: 24))),
                        ),
                      );
                    }).toList(),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () async {
                        final newName = controller.text.trim();
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('avatar_emoji', selectedEmoji);
                        if (newName.isNotEmpty) {
                          await prefs.setString('profile_name', newName);
                        }
                        if (!mounted) return;
                        setState(() {
                          _avatarEmoji = selectedEmoji;
                          if (newName.isNotEmpty) _profileName = newName;
                        });
                        Navigator.pop(sheetContext);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _Zal.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('СОХРАНИТЬ',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(controller.dispose);
  }

  // ═════════════════════════════════════════════════════════════════
  // ACHIEVEMENTS DATA
  // ═════════════════════════════════════════════════════════════════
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
      Achievement('🎖️', 'Полтинник', 'Пройди отметку в 50 тренировок',
          'Тренировки', _Zal.rose, total >= 50, progress(total, 50),
          '50 тренировок'),
      Achievement('🔥', 'Серия 3', '3 дня тренировок подряд',
          'Серии', _Zal.peach, streak >= 3, progress(streak, 3),
          '3 дня подряд'),
      Achievement('🚀', 'Неделя силы', '7 дней тренировок подряд',
          'Серии', _Zal.rose, streak >= 7, progress(streak, 7),
          '7 дней подряд'),
      Achievement('🏋️', 'Тонна', 'Набери 10 000 кг тоннажа',
          'Объёмы', _Zal.peach, volume >= 10000, progress(volume, 10000),
          '10 000 кг'),
      Achievement('⚡', 'Неделя в ударе', '3 тренировки за неделю',
          'Тренировки', _Zal.yellow, week >= 3, progress(week, 3),
          '3 тренировки'),
    ];
  }
}

// ═══════════════════════════════════════════════════════════════════
// GOAL RING PAINTER
// ═══════════════════════════════════════════════════════════════════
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

// ═══════════════════════════════════════════════════════════════════
// GOAL ROUTE PAINTER
// ═══════════════════════════════════════════════════════════════════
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
        RRect.fromLTRBR(
            left, cy - 3, left + fillW, cy + 3, const Radius.circular(3)),
        Paint()
          ..shader = LinearGradient(
              colors: [accent.withOpacity(.65), accent])
              .createShader(Rect.fromLTWH(left, cy - 3, fillW, 6)),
      );
    }

    for (final (pos, reached) in milestones) {
      final x = left + trackW * pos;
      if (reached) {
        canvas.drawCircle(Offset(x, cy), 2.6, Paint()..color = _Zal.sage);
      } else {
        canvas.drawCircle(
            Offset(x, cy), 2.4, Paint()..color = _Zal.paper);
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
        RRect.fromLTRBR(
            x - 1, cy - 7, x + 1, cy + 7, const Radius.circular(1)),
        Paint()..color = _Zal.ink.withOpacity(.75),
      );
    }

    if (progress > 0.005) {
      final x = left + fillW;
      canvas.drawCircle(
          Offset(x, cy), 6.5, Paint()..color = accent.withOpacity(.25));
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

// ═══════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════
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
    final cb = onAction;
    final label = action;
    return Padding(
      padding:
      EdgeInsets.fromLTRB(horizontalPadding, 38, horizontalPadding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        ],
                      ),
                    ),
                  ),
                ),
            ],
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
            color: color,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: _Zal.line, width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF344333).withOpacity(.035),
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
    final progress = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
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

class _ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  final Color track;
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
              tween: Tween(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, animated, __) {
                return CircularProgressIndicator(
                  value: animated,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  backgroundColor: track,
                  valueColor: AlwaysStoppedAnimation(color),
                );
              },
            ),
          ),
          Text(label,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                  height: 1.1)),
        ],
      ),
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
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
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
          Text('Фон экрана фитнеса',
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('${backgrounds.length} вариантов на выбор',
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
                            fallback:
                            const ColoredBox(color: _Zal.sageSoft)),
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
                                child: Text(label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800)),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle_rounded,
                                    color: _Zal.lime, size: 15),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border:
                                Border.all(color: _Zal.sage, width: 3),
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
// DATA MODELS
// ═══════════════════════════════════════════════════════════════════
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
// features/fitness/database/ui/screens/exercise_library_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходной библиотеки сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, фото-hero с настраиваемым фоном,
//   нумерованная секция каталога, тёмные карточки иシート создания.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/exercise_image_selector.dart';
import 'exercise_detail_screen.dart';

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

class _R {
  final double scale;
  _R(BuildContext context)
      : scale =
  (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);
  double s(double v) => v * scale;
  double fs(double v) => v * scale;
}

// ═══════════════════════════════════════════════════════════════════
//  EXERCISE LIBRARY SCREEN
// ═══════════════════════════════════════════════════════════════════
class ExerciseLibraryScreen extends StatefulWidget {
  final bool isDark;
  final bool isCompact;

  const ExerciseLibraryScreen(
      {super.key, this.isDark = false, this.isCompact = false});

  @override
  State<ExerciseLibraryScreen> createState() =>
      _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _entranceController;

  String _searchQuery = '';
  MuscleGroup? _selectedMuscle;
  ExerciseType? _selectedType;
  bool _reduceMotion = false;

  String _heroBgImage = 'assets/images/nature_hero6.jpg';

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

  final List<Map<String, dynamic>> _tabsData = const [
    {'label': 'ВСЕ', 'type': null},
    {'label': 'СИЛОВЫЕ', 'type': ExerciseType.strength},
    {'label': 'КАРДИО', 'type': ExerciseType.cardio},
    {'label': 'СВОЙ ВЕС', 'type': ExerciseType.bodyweight},
    {'label': 'БОКС', 'type': ExerciseType.boxing},
    {'label': 'ЙОГА', 'type': ExerciseType.yoga},
  ];

  List<Tab> get _tabs =>
      _tabsData.map((t) => Tab(text: t['label'] as String)).toList();

  bool get _filtersActive =>
      _searchQuery.isNotEmpty ||
          _selectedMuscle != null ||
          _selectedType != null;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedType =
          _tabsData[_tabController.index]['type'] as ExerciseType?;
        });
      }
    });
    _entranceController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1250))
      ..forward();
    _loadHeroBg();
  }

  Future<void> _loadHeroBg() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _heroBgImage = prefs.getString('exercise_library_hero_bg') ??
          'assets/images/nature_hero6.jpg';
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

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

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  void _resetFilters() {
    HapticFeedback.selectionClick();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedMuscle = null;
      _selectedType = null;
    });
    _tabController.animateTo(0);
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
      await prefs.setString('exercise_library_hero_bg', result);
      if (mounted) setState(() => _heroBgImage = result);
      HapticFeedback.lightImpact();
    }
  }

  // ═════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final exercises = _getFilteredExercises(provider);
    final r = _R(context);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: r.s(8)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.s(16)),
            boxShadow: [
              BoxShadow(
                color: _Zal.lime.withOpacity(0.30),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: () {
              HapticFeedback.mediumImpact();
              _showAddExerciseDialog(context, provider, r);
            },
            backgroundColor: _Zal.lime,
            foregroundColor: _Zal.forest,
            elevation: 0,
            icon: Icon(Icons.add_rounded,
                color: _Zal.forest, size: r.s(20)),
            label: Text(
              'СОЗДАТЬ',
              style: GoogleFonts.inter(
                color: _Zal.forest,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
                fontSize: r.fs(12),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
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
                SliverToBoxAdapter(child: _hero(provider)),
                SliverToBoxAdapter(
                    child: _appear(0.08, _metricStrip(provider))),
                SliverToBoxAdapter(
                    child: _appear(0.14, _buildSearchBar(r))),
                SliverToBoxAdapter(
                    child: _appear(0.20, _buildTypeTabs(r))),
                SliverToBoxAdapter(
                    child: _appear(0.26, _buildMuscleFilter(r))),
                SliverToBoxAdapter(
                  child: _appear(
                    0.32,
                    _SectionHeader(
                      number: '01',
                      title: 'Каталог',
                      subtitle: _filtersActive
                          ? '${exercises.length} найдено по фильтрам'
                          : 'Все движения твоей базы',
                      accent: _Zal.limeDark,
                      action: _filtersActive ? 'Сбросить' : null,
                      onAction: _filtersActive ? _resetFilters : null,
                    ),
                  ),
                ),
                if (exercises.isEmpty)
                  SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(r))
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                        r.s(18), r.s(15), r.s(18), r.s(120)),
                    sliver: SliverGrid(
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: r.s(10),
                        mainAxisSpacing: r.s(10),
                        childAspectRatio: 0.78,
                      ),
                      delegate: SliverChildBuilderDelegate(
                            (context, index) {
                          final exercise = exercises[index];
                          return _buildExerciseCard(
                              exercise, provider, r);
                        },
                        childCount: exercises.length,
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                    const EdgeInsets.fromLTRB(18, 10, 18, 30),
                    child: Center(
                      child: Text(
                        'Каждое движение — кирпичик формы.',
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
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — фото + editorial dark
  // ═════════════════════════════════════════════════════════
  Widget _hero(FitnessProvider provider) {
    final customCount =
        provider.exercises.where((e) => e.isCustom).length;
    return SizedBox(
      height: 250,
      width: double.infinity,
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
                    Colors.black.withOpacity(0.15),
                    Colors.black.withOpacity(0.45),
                    Colors.black.withOpacity(0.88),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 60,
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
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _glassBtn(Icons.arrow_back_ios_new_rounded,
                              () => Navigator.pop(context)),
                      const SizedBox(width: 10),
                      Text('Упражнения',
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
                              color: _Zal.lime,
                              shape: BoxShape.circle)),
                      const Spacer(),
                      _glassBtn(Icons.wallpaper_rounded,
                          _openBackgroundPicker),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                              color: _Zal.lime,
                              shape: BoxShape.circle)),
                      const SizedBox(width: 7),
                      Text('БАЗА ЗНАНИЙ',
                          style: GoogleFonts.inter(
                              color:
                              Colors.white.withOpacity(0.72),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Твоя коллекция движений',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 24,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0)),
                  const SizedBox(height: 7),
                  Text(
                    '${provider.exercises.length} упражнений · $customCount твоих',
                    style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: .2),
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
          child: Icon(icon, color: Colors.white, size: 17),
        ),
      ),
    );
  }

  Widget _metricStrip(FitnessProvider provider) {
    final total = provider.exercises.length;
    final custom =
        provider.exercises.where((e) => e.isCustom).length;
    final withProgress = provider.exercises
        .where((e) => provider.getLastProgress(e.id) != null)
        .length;

    Widget metric(String value, String label, Color accent) {
      return Expanded(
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
                      letterSpacing: -1.0)),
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
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(children: [
        metric('$total', 'ВСЕГО', _Zal.limeDark),
        Container(width: 1, height: 37, color: _Zal.line),
        metric('$custom', 'ТВОИ', _Zal.peach),
        Container(width: 1, height: 37, color: _Zal.line),
        metric('$withProgress', 'С ПРОГРЕССОМ', _Zal.blue),
      ]),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  SEARCH
  // ═════════════════════════════════════════════════════════
  Widget _buildSearchBar(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(8), r.s(18), r.s(8)),
      child: Container(
        height: r.s(50),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(15)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Row(
          children: [
            SizedBox(width: r.s(12)),
            Container(
              width: r.s(28),
              height: r.s(28),
              decoration: BoxDecoration(
                color: _Zal.lime.withOpacity(0.14),
                borderRadius: BorderRadius.circular(r.s(8)),
              ),
              child: Icon(Icons.search_rounded,
                  color: _Zal.limeDark, size: r.s(16)),
            ),
            SizedBox(width: r.s(10)),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _searchQuery = value),
                cursorColor: _Zal.limeDark,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: r.fs(14),
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Найти упражнение…',
                  hintStyle: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: r.fs(14),
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                child: Padding(
                  padding: EdgeInsets.all(r.s(10)),
                  child: Icon(Icons.close_rounded,
                      color: _Zal.muted, size: r.s(16)),
                ),
              ),
            SizedBox(width: r.s(4)),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  TYPE TABS
  // ═════════════════════════════════════════════════════════
  Widget _buildTypeTabs(_R r) {
    return Container(
      margin:
      EdgeInsets.symmetric(horizontal: r.s(18), vertical: r.s(4)),
      padding: EdgeInsets.all(r.s(3)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(14)),
        border: Border.all(color: _Zal.line),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: const Color(0xFF10160D),
        unselectedLabelColor: _Zal.muted,
        indicator: BoxDecoration(
          color: _Zal.lime,
          borderRadius: BorderRadius.circular(r.s(11)),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: GoogleFonts.inter(
            fontSize: r.fs(10.5),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6),
        unselectedLabelStyle: GoogleFonts.inter(
            fontSize: r.fs(10.5),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3),
        labelPadding: EdgeInsets.symmetric(horizontal: r.s(14)),
        tabAlignment: TabAlignment.start,
        tabs: _tabs,
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  MUSCLE FILTER
  // ═════════════════════════════════════════════════════════
  Widget _buildMuscleFilter(_R r) {
    final muscles = MuscleGroup.values
        .where((m) =>
    m != MuscleGroup.cardio_vascular &&
        m != MuscleGroup.flexibility)
        .toList();

    return SizedBox(
      height: r.s(42),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(
            horizontal: r.s(18), vertical: r.s(4)),
        itemCount: muscles.length,
        separatorBuilder: (_, __) => SizedBox(width: r.s(8)),
        itemBuilder: (context, index) {
          final muscle = muscles[index];
          final isSelected = _selectedMuscle == muscle;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedMuscle = isSelected ? null : muscle;
              });
            },
            child: AnimatedContainer(
              duration: _dur(200),
              padding: EdgeInsets.symmetric(horizontal: r.s(13)),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? muscle.color.withOpacity(0.16)
                    : _Zal.paper,
                borderRadius: BorderRadius.circular(r.s(11)),
                border: Border.all(
                  color: isSelected ? muscle.color : _Zal.line,
                  width: isSelected ? 1.2 : 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected) ...[
                    Icon(Icons.check_rounded,
                        color: muscle.color, size: r.s(13)),
                    SizedBox(width: r.s(4)),
                  ],
                  Text(
                    muscle.displayName,
                    style: GoogleFonts.inter(
                      fontSize: r.fs(11),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.1,
                      color:
                      isSelected ? muscle.color : _Zal.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  EXERCISE CARD
  // ═════════════════════════════════════════════════════════
  Widget _buildExerciseCard(
      Exercise exercise, FitnessProvider provider, _R r) {
    final lastProgress = provider.getLastProgress(exercise.id);
    final accent = exercise.muscleGroups.isNotEmpty
        ? exercise.muscleGroups.first.color
        : _Zal.peach;
    final hasImage =
        exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
            ChangeNotifierProvider<FitnessProvider>.value(
              value: provider,
              child:
              ExerciseDetailScreen(exercise: exercise, isDark: false),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon / Image area
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withOpacity(0.14),
                      _Zal.forest2,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    if (hasImage)
                      Positioned.fill(
                        child: _buildExerciseImage(exercise.imageUrl!,
                            accent, exercise.exerciseType, r),
                      )
                    else
                      _buildIconPlaceholder(
                          accent, exercise.exerciseType, r),
                    if (hasImage)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.35),
                                ],
                                stops: const [0.55, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (exercise.isCustom)
                      Positioned(
                        top: r.s(8),
                        right: r.s(8),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: r.s(7), vertical: r.s(3)),
                          decoration: BoxDecoration(
                            color: _Zal.lime,
                            borderRadius:
                            BorderRadius.circular(r.s(7)),
                          ),
                          child: Text(
                            'МОЁ',
                            style: GoogleFonts.inter(
                              color: _Zal.forest,
                              fontSize: r.fs(8),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: r.s(8),
                      left: r.s(8),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: r.s(7), vertical: r.s(4)),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.45),
                          borderRadius:
                          BorderRadius.circular(r.s(8)),
                          border: Border.all(
                              color:
                              Colors.white.withOpacity(0.14),
                              width: 0.6),
                        ),
                        child: Text(exercise.exerciseType.emoji,
                            style: TextStyle(fontSize: r.fs(11))),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Info
            Expanded(
              flex: 4,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    r.s(11), r.s(9), r.s(11), r.s(9)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: r.fs(13),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        height: 1.2,
                        color: _Zal.ink,
                      ),
                    ),
                    SizedBox(height: r.s(5)),
                    if (lastProgress != null)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: r.s(6), vertical: r.s(3)),
                        decoration: BoxDecoration(
                          color: _Zal.peachSoft,
                          borderRadius:
                          BorderRadius.circular(r.s(5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.trending_up_rounded,
                                size: r.s(10), color: _Zal.peach),
                            SizedBox(width: r.s(3)),
                            Flexible(
                              child: Text(
                                '${lastProgress.bestWeight.toStringAsFixed(0)}×${lastProgress.bestReps}',
                                style: GoogleFonts.inter(
                                  fontSize: r.fs(10.5),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.1,
                                  color: _Zal.peach,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'НЕТ ДАННЫХ',
                        style: GoogleFonts.inter(
                          fontSize: r.fs(9),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: _Zal.muted,
                        ),
                      ),
                    const Spacer(),
                    Wrap(
                      spacing: r.s(3),
                      runSpacing: r.s(3),
                      children:
                      exercise.muscleGroups.take(2).map((m) {
                        return Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: r.s(5), vertical: r.s(2)),
                          decoration: BoxDecoration(
                            color: m.color.withOpacity(0.12),
                            borderRadius:
                            BorderRadius.circular(r.s(4)),
                          ),
                          child: Text(
                            m.displayName,
                            style: GoogleFonts.inter(
                              fontSize: r.fs(7.5),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.1,
                              color: m.color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  IMAGE HELPERS
  // ═════════════════════════════════════════════════════════
  Widget _buildExerciseImage(
      String url, Color accent, ExerciseType type, _R r) {
    return _AppImage(
      path: url,
      fit: BoxFit.cover,
      fallback: _buildIconPlaceholder(accent, type, r),
    );
  }

  Widget _buildIconPlaceholder(
      Color accent, ExerciseType type, _R r) {
    return Center(
      child: Container(
        width: r.s(62),
        height: r.s(62),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.circular(r.s(18)),
          border:
          Border.all(color: accent.withOpacity(0.25), width: 1),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.12),
              blurRadius: 12,
              spreadRadius: -2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(_getExerciseIcon(type),
            size: r.s(30), color: accent),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  EMPTY STATE
  // ═════════════════════════════════════════════════════════
  Widget _buildEmptyState(_R r) {
    return Padding(
      padding: EdgeInsets.all(r.s(40)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: r.s(84),
            height: r.s(84),
            decoration: const BoxDecoration(
                color: _Zal.peachSoft, shape: BoxShape.circle),
            child: Icon(Icons.fitness_center_rounded,
                size: r.s(36), color: _Zal.peach),
          ),
          SizedBox(height: r.s(20)),
          Text(
            'Ничего не найдено',
            style: GoogleFonts.manrope(
              fontSize: r.fs(17),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: _Zal.ink,
            ),
          ),
          SizedBox(height: r.s(8)),
          Text(
            'Попробуй изменить фильтры\nили создай своё упражнение',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.fs(12),
              height: 1.4,
              color: _Zal.muted,
            ),
          ),
          if (_filtersActive) ...[
            SizedBox(height: r.s(16)),
            TextButton(
              onPressed: _resetFilters,
              style: TextButton.styleFrom(
                foregroundColor: _Zal.limeDark,
              ),
              child: Text('Сбросить фильтры',
                  style: GoogleFonts.inter(
                      fontSize: r.fs(12),
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  FILTER LOGIC
  // ═════════════════════════════════════════════════════════
  List<Exercise> _getFilteredExercises(FitnessProvider provider) {
    List<Exercise> result = List.from(provider.exercises);
    if (_searchQuery.isNotEmpty) {
      result = provider.searchExercises(_searchQuery);
    }
    if (_selectedMuscle != null) {
      result = result
          .where((e) => e.muscleGroups.contains(_selectedMuscle))
          .toList();
    }
    if (_selectedType != null) {
      result = result
          .where((e) => e.exerciseType == _selectedType)
          .toList();
    }
    return result;
  }

  // ═════════════════════════════════════════════════════════
  //  ADD EXERCISE SHEET — editorial dark
  // ═════════════════════════════════════════════════════════
  Future<void> _showAddExerciseDialog(
      BuildContext context, FitnessProvider provider, _R r) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final tipsController = TextEditingController();
    var selectedType = ExerciseType.strength;
    var selectedMuscles = <MuscleGroup>[];
    String? imageUrl;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: EdgeInsets.only(
            left: r.s(20),
            right: r.s(20),
            top: r.s(12),
            bottom: MediaQuery.of(ctx).viewInsets.bottom + r.s(24),
          ),
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(r.s(30))),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                SizedBox(height: r.s(18)),
                Row(
                  children: [
                    Container(
                      width: r.s(42),
                      height: r.s(42),
                      decoration: BoxDecoration(
                        color: _Zal.lime.withOpacity(0.16),
                        borderRadius:
                        BorderRadius.circular(r.s(12)),
                      ),
                      child: Icon(Icons.fitness_center_rounded,
                          color: _Zal.lime, size: r.s(20)),
                    ),
                    SizedBox(width: r.s(11)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'НОВОЕ УПРАЖНЕНИЕ',
                            style: GoogleFonts.inter(
                              color: _Zal.lime,
                              fontSize: r.fs(9),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          SizedBox(height: r.s(2)),
                          Text(
                            'Создать',
                            style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: r.fs(20),
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(18)),

                _buildField(nameController, 'НАЗВАНИЕ', r),
                SizedBox(height: r.s(12)),
                _buildField(descController, 'ОПИСАНИЕ', r,
                    maxLines: 3),

                // Селектор изображений
                SizedBox(height: r.s(14)),
                GestureDetector(
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final newUrl = await showExerciseImageSelector(
                      context: context,
                      currentImageUrl: imageUrl,
                      isCustom: true,
                      defaultImageUrl: null,
                    );
                    if (newUrl != null) {
                      setSheetState(() =>
                      imageUrl = newUrl.isEmpty ? null : newUrl);
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(r.s(14)),
                    decoration: BoxDecoration(
                      color: _Zal.paper,
                      borderRadius:
                      BorderRadius.circular(r.s(13)),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: r.s(40),
                          height: r.s(40),
                          decoration: BoxDecoration(
                            color: _Zal.peachSoft,
                            borderRadius:
                            BorderRadius.circular(r.s(10)),
                          ),
                          child: Icon(Icons.image_rounded,
                              color: _Zal.peach, size: r.s(20)),
                        ),
                        SizedBox(width: r.s(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ИЗОБРАЖЕНИЕ',
                                style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: r.fs(9),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: r.s(2)),
                              Text(
                                _imageStatusText(imageUrl),
                                style: GoogleFonts.inter(
                                  fontSize: r.fs(13),
                                  color: imageUrl != null &&
                                      imageUrl!.isNotEmpty
                                      ? _Zal.ink
                                      : _Zal.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: _Zal.muted, size: r.s(20)),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: r.s(12)),

                // Type dropdown
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                          left: r.s(2), bottom: r.s(5)),
                      child: Text(
                        'ТИП',
                        style: GoogleFonts.inter(
                          fontSize: r.fs(9),
                          letterSpacing: 1.2,
                          color: _Zal.muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius:
                        BorderRadius.circular(r.s(13)),
                        border:
                        Border.all(color: _Zal.line, width: 1),
                      ),
                      child: DropdownButtonFormField<ExerciseType>(
                        value: selectedType,
                        dropdownColor: _Zal.forest2,
                        style: GoogleFonts.inter(
                          fontSize: r.fs(14),
                          fontWeight: FontWeight.w600,
                          color: _Zal.ink,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: r.s(14),
                              vertical: r.s(13)),
                        ),
                        icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: _Zal.muted),
                        items: ExerciseType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(
                              '${type.emoji}  ${type.displayName}',
                              style: GoogleFonts.inter(
                                fontSize: r.fs(14),
                                fontWeight: FontWeight.w600,
                                color: _Zal.ink,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          HapticFeedback.selectionClick();
                          setSheetState(
                                  () => selectedType = value!);
                        },
                      ),
                    ),
                  ],
                ),

                SizedBox(height: r.s(14)),

                // Muscle groups
                Padding(
                  padding: EdgeInsets.only(
                      left: r.s(2), bottom: r.s(6)),
                  child: Text(
                    'ГРУППЫ МЫШЦ',
                    style: GoogleFonts.inter(
                      fontSize: r.fs(9),
                      letterSpacing: 1.2,
                      color: _Zal.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Wrap(
                  spacing: r.s(8),
                  runSpacing: r.s(8),
                  children: MuscleGroup.values
                      .where((m) =>
                  m != MuscleGroup.fullBody &&
                      m != MuscleGroup.cardio_vascular &&
                      m != MuscleGroup.flexibility)
                      .map((muscle) {
                    final isSelected =
                    selectedMuscles.contains(muscle);
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setSheetState(() {
                          if (isSelected) {
                            selectedMuscles.remove(muscle);
                          } else {
                            selectedMuscles.add(muscle);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: _dur(180),
                        padding: EdgeInsets.symmetric(
                            horizontal: r.s(11), vertical: r.s(6)),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? muscle.color.withOpacity(0.16)
                              : _Zal.paper,
                          borderRadius:
                          BorderRadius.circular(r.s(10)),
                          border: Border.all(
                            color: isSelected
                                ? muscle.color
                                : _Zal.line,
                            width: isSelected ? 1.2 : 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              Icon(Icons.check_rounded,
                                  color: muscle.color,
                                  size: r.s(12)),
                              SizedBox(width: r.s(4)),
                            ],
                            Text(
                              muscle.displayName,
                              style: GoogleFonts.inter(
                                fontSize: r.fs(11.5),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.1,
                                color: isSelected
                                    ? muscle.color
                                    : _Zal.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                SizedBox(height: r.s(14)),
                _buildField(
                    tipsController, 'СОВЕТЫ ПО ТЕХНИКЕ', r,
                    maxLines: 2),
                SizedBox(height: r.s(20)),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: r.s(50),
                        child: OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _Zal.ink,
                            side: const BorderSide(
                                color: _Zal.line, width: 1),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(13)),
                          ),
                          child: Text(
                            'Отмена',
                            style: GoogleFonts.inter(
                              fontSize: r.fs(14),
                              fontWeight: FontWeight.w700,
                              color: _Zal.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: r.s(10)),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: r.s(50),
                        child: FilledButton(
                          onPressed: () async {
                            if (nameController.text
                                .trim()
                                .isEmpty) {
                              HapticFeedback.mediumImpact();
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(
                                          Icons
                                              .warning_amber_rounded,
                                          color: _Zal.rose,
                                          size: 18),
                                      const SizedBox(width: 8),
                                      Text('Введите название',
                                          style:
                                          GoogleFonts.inter(
                                              color: _Zal.ink,
                                              fontSize: 13,
                                              fontWeight:
                                              FontWeight
                                                  .w700)),
                                    ],
                                  ),
                                  backgroundColor:
                                  _Zal.roseSoft,
                                  behavior:
                                  SnackBarBehavior.floating,
                                  margin:
                                  const EdgeInsets.all(16),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(
                                          14)),
                                ),
                              );
                              return;
                            }

                            HapticFeedback.mediumImpact();

                            await provider.addExercise(
                              name: nameController.text.trim(),
                              description:
                              descController.text.trim(),
                              muscleGroups: selectedMuscles,
                              exerciseType: selectedType,
                              imageUrl: imageUrl,
                              techniqueTips: tipsController
                                  .text
                                  .trim()
                                  .isNotEmpty
                                  ? tipsController.text.trim()
                                  : null,
                            );

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(
                                        Icons
                                            .check_circle_rounded,
                                        color: _Zal.limeDark,
                                        size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '«${nameController.text.trim()}» создано',
                                        style: GoogleFonts.inter(
                                            color: _Zal.ink,
                                            fontSize: 13,
                                            fontWeight:
                                            FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: _Zal.forest2,
                                behavior:
                                SnackBarBehavior.floating,
                                margin: const EdgeInsets.all(16),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(14)),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: _Zal.forest,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    r.s(13))),
                          ),
                          child: Text(
                            'СОЗДАТЬ',
                            style: GoogleFonts.inter(
                              color: _Zal.forest,
                              fontSize: r.fs(13),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    nameController.dispose();
    descController.dispose();
    tipsController.dispose();
  }

  String _imageStatusText(String? currentUrl) {
    if (currentUrl == null || currentUrl.isEmpty) {
      return 'Нажмите, чтобы выбрать изображение';
    }
    if (currentUrl.startsWith('assets/')) {
      final parts = currentUrl.split('/');
      return 'Из библиотеки: ${parts.last}';
    }
    if (currentUrl.startsWith('http')) {
      final short = currentUrl.length > 30
          ? '${currentUrl.substring(0, 30)}…'
          : currentUrl;
      return 'Ссылка: $short';
    }
    return 'Из галереи';
  }

  Widget _buildField(
      TextEditingController controller, String label, _R r,
      {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:
          EdgeInsets.only(left: r.s(2), bottom: r.s(5)),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.fs(9),
              letterSpacing: 1.2,
              color: _Zal.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.limeDark,
          style: GoogleFonts.inter(
            fontSize: r.fs(14),
            fontWeight: FontWeight.w600,
            color: _Zal.ink,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(13)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(13)),
              borderSide:
              const BorderSide(color: _Zal.line, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(13)),
              borderSide: const BorderSide(
                  color: _Zal.limeDark, width: 1.3),
            ),
            contentPadding: EdgeInsets.symmetric(
                horizontal: r.s(13), vertical: r.s(13)),
          ),
        ),
      ],
    );
  }

  IconData _getExerciseIcon(ExerciseType type) {
    switch (type) {
      case ExerciseType.strength:
        return Icons.fitness_center_rounded;
      case ExerciseType.cardio:
        return Icons.directions_run_rounded;
      case ExerciseType.bodyweight:
        return Icons.accessibility_new_rounded;
      case ExerciseType.boxing:
        return Icons.sports_mma_rounded;
      case ExerciseType.yoga:
        return Icons.self_improvement_rounded;
      case ExerciseType.other:
        return Icons.more_horiz_rounded;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS — эталон
// ═══════════════════════════════════════════════════════════════════
class _SectionHeader extends StatelessWidget {
  final String number, title, subtitle;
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 0),
      child: Row(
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
                        const Icon(Icons.refresh_rounded,
                            color: _Zal.muted, size: 12),
                      ]),
                ),
              ),
            ),
        ],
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
          Text('Фон библиотеки',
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
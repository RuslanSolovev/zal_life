import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/exercise_image_selector.dart';
import 'exercise_detail_screen.dart';

class _Zal {
  static const canvas = Color(0xFF090E0B);
  static const surface = Color(0xFF111914);
  static const surfaceSoft = Color(0xFF19231C);
  static const surfaceRaised = Color(0xFF202C23);

  static const ink = Color(0xFFF1F5EF);
  static const inkSoft = Color(0xFFB7C2B8);
  static const muted = Color(0xFF78877C);
  static const line = Color(0xFF29362D);
  static const lineStrong = Color(0xFF39483D);

  static const forestDeep = Color(0xFF14291C);
  static const forestSoft = Color(0xFF1D3023);

  static const lime = Color(0xFFD8F58B);
  static const limeDark = Color(0xFFA8D45C);

  static const peach = Color(0xFFE6A078);
  static const peachSoft = Color(0xFF35251D);
  static const sage = Color(0xFF79B58B);
}

class _R {
  final double scale;

  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.2);

  double s(double value) => value * scale;
  double fs(double value) => value * scale;
}

TextStyle _display({
  double size = 24,
  Color color = _Zal.ink,
  FontWeight weight = FontWeight.w800,
  double height = 1.0,
  double spacing = -0.8,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

TextStyle _body({
  double size = 12,
  Color color = _Zal.muted,
  FontWeight weight = FontWeight.w500,
  double height = 1.35,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

TextStyle _mono({
  double size = 10,
  Color color = _Zal.lime,
  FontWeight weight = FontWeight.w800,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: 1.0,
  );
}

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class ExerciseLibraryScreen extends StatefulWidget {
  final bool isDark;
  final bool isCompact;

  const ExerciseLibraryScreen({
    super.key,
    this.isDark = true,
    this.isCompact = false,
  });

  @override
  State<ExerciseLibraryScreen> createState() =>
      _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late final AnimationController _entranceController;

  final TextEditingController _searchController =
  TextEditingController();

  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  MuscleGroup? _selectedMuscle;
  ExerciseType? _selectedType;

  bool _searchExpanded = false;
  bool _categoriesExpanded = false;
  bool _musclesExpanded = false;
  bool _reduceMotion = false;

  final List<Map<String, dynamic>> _tabsData = const [
    {'label': 'Все', 'type': null},
    {'label': 'Силовые', 'type': ExerciseType.strength},
    {'label': 'Кардио', 'type': ExerciseType.cardio},
    {'label': 'Свой вес', 'type': ExerciseType.bodyweight},
    {'label': 'Бокс', 'type': ExerciseType.boxing},
    {'label': 'Йога', 'type': ExerciseType.yoga},
  ];

  List<Tab> get _tabs => _tabsData
      .map((item) => Tab(text: item['label'] as String))
      .toList();

  bool get _filtersActive =>
      _searchQuery.trim().isNotEmpty ||
          _selectedMuscle != null ||
          _selectedType != null;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
    );

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {
          _selectedType =
          _tabsData[_tabController.index]['type'] as ExerciseType?;
        });
      }
    });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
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

        final value = Curves.easeOutCubic.transform(t);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - value)),
            child: content,
          ),
        );
      },
    );
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();

    if (mounted) setState(() {});

    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    HapticFeedback.lightImpact();
  }

  void _resetFilters() {
    HapticFeedback.selectionClick();
    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _selectedMuscle = null;
      _selectedType = null;
      _searchExpanded = false;
      _categoriesExpanded = false;
      _musclesExpanded = false;
    });

    _tabController.animateTo(0);
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();

    setState(() {
      final opening = !_searchExpanded;
      _searchExpanded = opening;

      if (opening) {
        _categoriesExpanded = false;
        _musclesExpanded = false;
      } else {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  void _toggleCategories() {
    HapticFeedback.selectionClick();

    setState(() {
      final opening = !_categoriesExpanded;
      _categoriesExpanded = opening;

      if (opening) {
        _searchExpanded = false;
        _musclesExpanded = false;
      }
    });
  }

  void _toggleMuscles() {
    HapticFeedback.selectionClick();

    setState(() {
      final opening = !_musclesExpanded;
      _musclesExpanded = opening;

      if (opening) {
        _searchExpanded = false;
        _categoriesExpanded = false;
      }
    });
  }

  // ═════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final exercises = _getFilteredExercises(provider);
    final r = _R(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _Zal.canvas,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        floatingActionButton: _buildCreateButton(r, provider),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: _Zal.lime,
            backgroundColor: _Zal.surface,
            displacement: 45,
            onRefresh: _refresh,
            child: RawScrollbar(
              controller: _scrollController,
              thickness: 3,
              radius: const Radius.circular(4),
              thumbColor: _Zal.lime.withOpacity(0.35),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: _appear(
                      0.02,
                      _buildCompactHeader(provider, r),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(0.09, _buildControlRow(r)),
                  ),
                  SliverToBoxAdapter(
                    child: _buildExpandableSearch(r),
                  ),
                  SliverToBoxAdapter(
                    child: _buildExpandableCategories(r),
                  ),
                  SliverToBoxAdapter(
                    child: _buildExpandableMuscles(r),
                  ),
                  if (exercises.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(r),
                    )
                  else
                    SliverPadding(
                      // Минимальные боковые отступы:
                      // сетка практически касается краёв экрана.
                      padding: EdgeInsets.fromLTRB(
                        r.s(2),
                        r.s(20),
                        r.s(2),
                        r.s(120),
                      ),
                      sliver: SliverGrid(
                        gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: r.s(4),
                          mainAxisSpacing: r.s(22),
                          childAspectRatio: 0.69,
                        ),
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            return _buildExerciseCard(
                              exercises[index],
                              provider,
                              r,
                              index,
                            );
                          },
                          childCount: exercises.length,
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        18,
                        8,
                        18,
                        30,
                      ),
                      child: Center(
                        child: Text(
                          'Сильное тело строится из повторений.',
                          style: _body(
                            size: 10,
                            color: _Zal.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // HEADER
  // ═════════════════════════════════════════════════════════════════

  Widget _buildCompactHeader(
      FitnessProvider provider,
      _R r,
      ) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.s(19),
        r.s(12),
        r.s(19),
        r.s(17),
      ),
      child: Row(
        children: [
          Container(
            width: r.s(43),
            height: r.s(43),
            decoration: const BoxDecoration(
              color: _Zal.lime,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.fitness_center_rounded,
              color: _Zal.forestDeep,
              size: r.s(21),
            ),
          ),
          SizedBox(width: r.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ZAL / PERFORMANCE',
                  style: _mono(
                    size: 8,
                    color: _Zal.limeDark,
                  ),
                ),
                SizedBox(height: r.s(3)),
                Text(
                  'Упражнения',
                  style: _display(
                    size: 23,
                    weight: FontWeight.w900,
                    spacing: -1,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.s(10),
              vertical: r.s(8),
            ),
            decoration: BoxDecoration(
              color: _Zal.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bolt_rounded,
                  color: _Zal.lime,
                  size: r.s(15),
                ),
                SizedBox(width: r.s(5)),
                Text(
                  'LIBRARY',
                  style: _mono(
                    size: 8,
                    color: _Zal.lime,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CONTROL ROW
  // ═════════════════════════════════════════════════════════════════

  Widget _buildControlRow(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.s(18),
        r.s(2),
        r.s(18),
        r.s(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ControlButton(
              icon: Icons.tune_rounded,
              label: 'Фильтр',
              active: _musclesExpanded || _selectedMuscle != null,
              expanded: _musclesExpanded,
              onTap: _toggleMuscles,
              activeLabel: _selectedMuscle?.displayName,
            ),
          ),
          SizedBox(width: r.s(8)),
          Expanded(
            child: _ControlButton(
              icon: Icons.grid_view_rounded,
              label: 'Категории',
              active: _categoriesExpanded || _selectedType != null,
              expanded: _categoriesExpanded,
              onTap: _toggleCategories,
              activeLabel: _selectedType == null
                  ? null
                  : _tabsData.firstWhere(
                    (item) => item['type'] == _selectedType,
                orElse: () => _tabsData.first,
              )['label'] as String,
            ),
          ),
          SizedBox(width: r.s(8)),
          Expanded(
            child: _ControlButton(
              icon: Icons.search_rounded,
              label: 'Поиск',
              active: _searchExpanded || _searchQuery.isNotEmpty,
              expanded: _searchExpanded,
              onTap: _toggleSearch,
              activeLabel:
              _searchQuery.isEmpty ? null : _searchQuery,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // SEARCH PANEL
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExpandableSearch(_R r) {
    return AnimatedSize(
      duration: _dur(260),
      curve: Curves.easeOutCubic,
      child: _searchExpanded
          ? Padding(
        padding: EdgeInsets.fromLTRB(
          r.s(18),
          0,
          r.s(18),
          r.s(12),
        ),
        child: Container(
          height: r.s(53),
          decoration: BoxDecoration(
            color: _Zal.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _Zal.lineStrong),
          ),
          child: Row(
            children: [
              SizedBox(width: r.s(14)),
              const Icon(
                Icons.search_rounded,
                color: _Zal.lime,
                size: 19,
              ),
              SizedBox(width: r.s(10)),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                  cursorColor: _Zal.lime,
                  style: _body(
                    size: 13,
                    color: _Zal.ink,
                    weight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Например, жим лёжа...',
                    hintStyle: _body(
                      size: 12,
                      color: _Zal.muted,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: _Zal.muted,
                    size: 17,
                  ),
                ),
              SizedBox(width: r.s(5)),
            ],
          ),
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CATEGORY PANEL
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExpandableCategories(_R r) {
    return AnimatedSize(
      duration: _dur(260),
      curve: Curves.easeOutCubic,
      child: _categoriesExpanded
          ? Container(
        margin: EdgeInsets.fromLTRB(
          r.s(18),
          0,
          r.s(18),
          r.s(12),
        ),
        padding: EdgeInsets.all(r.s(5)),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(10),
          ),
          labelColor: _Zal.forestDeep,
          unselectedLabelColor: _Zal.inkSoft,
          labelPadding: EdgeInsets.symmetric(
            horizontal: r.s(13),
          ),
          labelStyle: GoogleFonts.inter(
            fontSize: r.fs(10),
            fontWeight: FontWeight.w800,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: r.fs(10),
            fontWeight: FontWeight.w600,
          ),
          tabs: _tabs,
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // MUSCLE FILTER PANEL
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExpandableMuscles(_R r) {
    final muscles = MuscleGroup.values
        .where(
          (m) =>
      m != MuscleGroup.cardio_vascular &&
          m != MuscleGroup.flexibility,
    )
        .toList();

    return AnimatedSize(
      duration: _dur(260),
      curve: Curves.easeOutCubic,
      child: _musclesExpanded
          ? Padding(
        padding: EdgeInsets.fromLTRB(
          r.s(18),
          0,
          r.s(18),
          r.s(12),
        ),
        child: Wrap(
          spacing: r.s(7),
          runSpacing: r.s(7),
          children: muscles.map((muscle) {
            final selected = _selectedMuscle == muscle;

            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedMuscle =
                  selected ? null : muscle;
                });
              },
              child: AnimatedContainer(
                duration: _dur(180),
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(12),
                  vertical: r.s(9),
                ),
                decoration: BoxDecoration(
                  color:
                  selected ? _Zal.lime : _Zal.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color:
                    selected ? _Zal.lime : _Zal.line,
                  ),
                ),
                child: Text(
                  muscle.displayName,
                  style: _body(
                    size: 10,
                    color: selected
                        ? _Zal.forestDeep
                        : _Zal.inkSoft,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CREATE BUTTON
  // ═════════════════════════════════════════════════════════════════

  Widget _buildCreateButton(
      _R r,
      FitnessProvider provider,
      ) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.s(8)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _Zal.lime.withOpacity(0.12),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showAddExerciseDialog(context, provider, r);
          },
          backgroundColor: _Zal.lime,
          foregroundColor: _Zal.forestDeep,
          elevation: 0,
          icon: const Icon(
            Icons.add_rounded,
            size: 21,
          ),
          label: Text(
            'СОЗДАТЬ',
            style: _mono(
              size: 10,
              color: _Zal.forestDeep,
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EXERCISE CARD
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExerciseCard(
      Exercise exercise,
      FitnessProvider provider,
      _R r,
      int index,
      ) {
    final lastProgress = provider.getLastProgress(exercise.id);

    final accent = exercise.muscleGroups.isNotEmpty
        ? exercise.muscleGroups.first.color
        : _Zal.lime;

    final hasImage =
        exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
            ChangeNotifierProvider<FitnessProvider>.value(
              value: provider,
              child: ExerciseDetailScreen(
                exercise: exercise,
                isDark: true,
              ),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 7,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Ненавязчивое свечение цвета мышечной группы.
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withOpacity(0.10),
                            blurRadius: r.s(18),
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                    ),

                    // Фото без эмодзи и декоративных наклеек.
                    ClipOval(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(0, -0.15),
                                radius: 1.0,
                                colors: [
                                  accent.withOpacity(0.20),
                                  _Zal.surfaceSoft,
                                  _Zal.canvas,
                                ],
                              ),
                            ),
                          ),
                          if (hasImage)
                            _buildExerciseImage(
                              exercise.imageUrl!,
                              accent,
                              exercise.exerciseType,
                              r,
                            )
                          else
                            _buildIconPlaceholder(
                              accent,
                              exercise.exerciseType,
                              r,
                            ),
                          if (lastProgress != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: r.s(62),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.72),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Тонкая обводка цветом мышечной группы.
                    IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withOpacity(0.58),
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),

                    if (exercise.isCustom)
                      Positioned(
                        right: r.s(9),
                        top: r.s(9),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.s(9),
                            vertical: r.s(6),
                          ),
                          decoration: BoxDecoration(
                            color: _Zal.lime,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            'МОЁ',
                            style: _mono(
                              size: 7.5,
                              color: _Zal.forestDeep,
                            ),
                          ),
                        ),
                      ),

                    if (lastProgress != null)
                      Positioned(
                        left: r.s(12),
                        bottom: r.s(12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.trending_up_rounded,
                              color: _Zal.lime,
                              size: r.s(14),
                            ),
                            SizedBox(width: r.s(4)),
                            Text(
                              '${lastProgress.bestWeight.toStringAsFixed(0)} × ${lastProgress.bestReps}',
                              style: _mono(
                                size: 8.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),

                    Positioned(
                      right: r.s(9),
                      bottom: r.s(9),
                      child: Container(
                        width: r.s(27),
                        height: r.s(27),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.52),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.12),
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_outward_rounded,
                          color: Colors.white,
                          size: r.s(13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            flex: 4,
            child: Padding(
              padding: EdgeInsets.only(
                top: r.s(10),
                left: r.s(2),
                right: r.s(2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    exercise.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: _display(
                      size: r.fs(13.5),
                      color: _Zal.ink,
                      weight: FontWeight.w800,
                      height: 1.16,
                      spacing: -0.4,
                    ),
                  ),
                  SizedBox(height: r.s(6)),
                  if (exercise.muscleGroups.isNotEmpty)
                    Text(
                      exercise.muscleGroups
                          .take(2)
                          .map((muscle) => muscle.displayName)
                          .join(' · ')
                          .toUpperCase(),
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: _mono(
                        size: 7.5,
                        color: accent.withOpacity(0.95),
                        weight: FontWeight.w700,
                      ),
                    ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: r.s(5),
                        height: r.s(5),
                        decoration: BoxDecoration(
                          color: lastProgress == null
                              ? _Zal.muted
                              : _Zal.sage,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: r.s(6)),
                      Flexible(
                        child: Text(
                          lastProgress == null
                              ? 'Ещё нет истории'
                              : 'Есть результаты',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _body(
                            size: 8.5,
                            color: _Zal.muted,
                          ),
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

  // ═════════════════════════════════════════════════════════════════
  // EXERCISE IMAGE
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExerciseImage(
      String url,
      Color accent,
      ExerciseType type,
      _R r,
      ) {
    return SizedBox.expand(
      child: _AppImage(
        path: url,
        fit: BoxFit.cover,
        fallback: _buildIconPlaceholder(
          accent,
          type,
          r,
        ),
      ),
    );
  }

  Widget _buildIconPlaceholder(
      Color accent,
      ExerciseType type,
      _R r,
      ) {
    return ColoredBox(
      color: _Zal.surfaceSoft,
      child: Center(
        child: Icon(
          _getExerciseIcon(type),
          size: r.s(53),
          color: accent.withOpacity(0.65),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═════════════════════════════════════════════════════════════════

  Widget _buildEmptyState(_R r) {
    return Padding(
      padding: EdgeInsets.all(r.s(38)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: r.s(86),
            height: r.s(86),
            decoration: BoxDecoration(
              color: _Zal.forestSoft,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: r.s(37),
              color: _Zal.lime,
            ),
          ),
          SizedBox(height: r.s(20)),
          Text(
            'Ничего не найдено',
            style: _display(
              size: 19,
              weight: FontWeight.w900,
            ),
          ),
          SizedBox(height: r.s(8)),
          Text(
            'Попробуй изменить фильтры\nили добавь своё упражнение',
            textAlign: TextAlign.center,
            style: _body(
              size: 12,
              color: _Zal.muted,
              height: 1.5,
            ),
          ),
          if (_filtersActive) ...[
            SizedBox(height: r.s(17)),
            TextButton(
              onPressed: _resetFilters,
              child: Text(
                'Сбросить фильтры',
                style: _body(
                  size: 12,
                  color: _Zal.lime,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FILTER LOGIC
  // ═════════════════════════════════════════════════════════════════

  List<Exercise> _getFilteredExercises(
      FitnessProvider provider,
      ) {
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

  // ═════════════════════════════════════════════════════════════════
  // ADD EXERCISE SHEET
  // ═════════════════════════════════════════════════════════════════

  Future<void> _showAddExerciseDialog(
      BuildContext context,
      FitnessProvider provider,
      _R r,
      ) async {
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
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.92,
              ),
              padding: EdgeInsets.only(
                left: r.s(20),
                right: r.s(20),
                top: r.s(12),
                bottom:
                MediaQuery.of(ctx).viewInsets.bottom + r.s(22),
              ),
              decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(r.s(29)),
                ),
                border: const Border(
                  top: BorderSide(color: _Zal.line),
                ),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SheetHandle(),
                    SizedBox(height: r.s(21)),
                    Row(
                      children: [
                        Container(
                          width: r.s(48),
                          height: r.s(48),
                          decoration: const BoxDecoration(
                            color: _Zal.lime,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: _Zal.forestDeep,
                            size: r.s(25),
                          ),
                        ),
                        SizedBox(width: r.s(13)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ТВОЯ БИБЛИОТЕКА',
                                style: _mono(
                                  size: 8,
                                  color: _Zal.limeDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Новое упражнение',
                                style: _display(
                                  size: 22,
                                  weight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(22)),
                    _buildField(
                      nameController,
                      'НАЗВАНИЕ',
                      r,
                    ),
                    SizedBox(height: r.s(13)),
                    _buildField(
                      descController,
                      'ОПИСАНИЕ',
                      r,
                      maxLines: 3,
                    ),
                    SizedBox(height: r.s(15)),
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.selectionClick();

                        final newUrl =
                        await showExerciseImageSelector(
                          context: context,
                          currentImageUrl: imageUrl,
                          isCustom: true,
                          defaultImageUrl: null,
                        );

                        if (newUrl != null) {
                          setSheetState(() {
                            imageUrl =
                            newUrl.isEmpty ? null : newUrl;
                          });
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.all(r.s(13)),
                        decoration: BoxDecoration(
                          color: _Zal.surface,
                          borderRadius:
                          BorderRadius.circular(r.s(15)),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: r.s(43),
                              height: r.s(43),
                              decoration: const BoxDecoration(
                                color: _Zal.peachSoft,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: _Zal.peach,
                                size: 21,
                              ),
                            ),
                            SizedBox(width: r.s(12)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ИЗОБРАЖЕНИЕ',
                                    style: _mono(
                                      size: 8,
                                      color: _Zal.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _imageStatusText(imageUrl),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _body(
                                      size: 11,
                                      color: _Zal.ink,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _Zal.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: r.s(17)),
                    _sheetLabel('ТИП УПРАЖНЕНИЯ', r),
                    Container(
                      decoration: BoxDecoration(
                        color: _Zal.surface,
                        borderRadius:
                        BorderRadius.circular(r.s(14)),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: DropdownButtonFormField<ExerciseType>(
                        value: selectedType,
                        dropdownColor: _Zal.surfaceRaised,
                        borderRadius: BorderRadius.circular(14),
                        style: _body(
                          size: 13,
                          color: _Zal.ink,
                          weight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: r.s(14),
                            vertical: r.s(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _Zal.muted,
                        ),
                        items: ExerciseType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(
                              type.displayName,
                              style: _body(
                                size: 13,
                                color: _Zal.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          HapticFeedback.selectionClick();

                          setSheetState(() {
                            selectedType = value;
                          });
                        },
                      ),
                    ),
                    SizedBox(height: r.s(18)),
                    _sheetLabel('РАБОТАЮЩИЕ МЫШЦЫ', r),
                    Wrap(
                      spacing: r.s(7),
                      runSpacing: r.s(7),
                      children: MuscleGroup.values
                          .where(
                            (m) =>
                        m != MuscleGroup.fullBody &&
                            m != MuscleGroup.cardio_vascular &&
                            m != MuscleGroup.flexibility,
                      )
                          .map((muscle) {
                        final selected =
                        selectedMuscles.contains(muscle);

                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();

                            setSheetState(() {
                              if (selected) {
                                selectedMuscles.remove(muscle);
                              } else {
                                selectedMuscles.add(muscle);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: _dur(180),
                            padding: EdgeInsets.symmetric(
                              horizontal: r.s(11),
                              vertical: r.s(8),
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? _Zal.lime
                                  : _Zal.surface,
                              borderRadius:
                              BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? _Zal.lime
                                    : _Zal.line,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 12,
                                    color: _Zal.forestDeep,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  muscle.displayName,
                                  style: _body(
                                    size: 10,
                                    color: selected
                                        ? _Zal.forestDeep
                                        : _Zal.inkSoft,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: r.s(18)),
                    _buildField(
                      tipsController,
                      'СОВЕТЫ ПО ТЕХНИКЕ',
                      r,
                      maxLines: 2,
                    ),
                    SizedBox(height: r.s(23)),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: r.s(51),
                            child: OutlinedButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(ctx);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _Zal.ink,
                                side: const BorderSide(
                                  color: _Zal.lineStrong,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'Отмена',
                                style: _body(
                                  size: 12,
                                  color: _Zal.ink,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: r.s(10)),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: r.s(51),
                            child: FilledButton(
                              onPressed: () async {
                                if (nameController.text
                                    .trim()
                                    .isEmpty) {
                                  HapticFeedback.mediumImpact();

                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    _snack(
                                      'Введите название упражнения',
                                      icon: Icons.warning_amber_rounded,
                                      accent: _Zal.peach,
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
                                  techniqueTips:
                                  tipsController.text
                                      .trim()
                                      .isNotEmpty
                                      ? tipsController.text.trim()
                                      : null,
                                );

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  _snack(
                                    '«${nameController.text.trim()}» создано',
                                    icon: Icons.check_circle_rounded,
                                    accent: _Zal.sage,
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _Zal.lime,
                                foregroundColor: _Zal.forestDeep,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'СОЗДАТЬ УПРАЖНЕНИЕ',
                                style: _mono(
                                  size: 9,
                                  color: _Zal.forestDeep,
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
            );
          },
        );
      },
    );

    nameController.dispose();
    descController.dispose();
    tipsController.dispose();
  }

  // ═════════════════════════════════════════════════════════════════
  // SHEET HELPERS
  // ═════════════════════════════════════════════════════════════════

  Widget _sheetLabel(String value, _R r) {
    return Padding(
      padding: EdgeInsets.only(
        left: r.s(2),
        bottom: r.s(7),
      ),
      child: Text(
        value,
        style: _mono(
          size: 8,
          color: _Zal.muted,
        ),
      ),
    );
  }

  SnackBar _snack(
      String message, {
        required IconData icon,
        required Color accent,
      }) {
    return SnackBar(
      content: Row(
        children: [
          Icon(
            icon,
            color: accent,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: _body(
                size: 12,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: _Zal.surfaceRaised,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _Zal.line),
      ),
    );
  }

  String _imageStatusText(String? currentUrl) {
    if (currentUrl == null || currentUrl.isEmpty) {
      return 'Нажми, чтобы выбрать изображение';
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
      TextEditingController controller,
      String label,
      _R r, {
        int maxLines = 1,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sheetLabel(label, r),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.lime,
          style: _body(
            size: 13,
            color: _Zal.ink,
            weight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.surface,
            hintStyle: _body(color: _Zal.muted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(
                color: _Zal.line,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(
                color: _Zal.limeDark,
                width: 1.3,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.s(14),
              vertical: r.s(14),
            ),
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
// COMPACT CONTROL BUTTON
// ═══════════════════════════════════════════════════════════════════

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool expanded;
  final VoidCallback onTap;
  final String? activeLabel;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.expanded,
    required this.onTap,
    this.activeLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? _Zal.forestSoft : _Zal.surface,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: active
                  ? _Zal.limeDark.withOpacity(0.65)
                  : _Zal.line,
              width: active ? 1.2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: active ? _Zal.lime : _Zal.inkSoft,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  active && activeLabel != null
                      ? activeLabel!
                      : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _body(
                    size: 9.5,
                    color: active ? _Zal.lime : _Zal.inkSoft,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 1),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 14,
                  color: active ? _Zal.lime : _Zal.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// IMAGE LOADER
// ═══════════════════════════════════════════════════════════════════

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

    if (source == null || source.isEmpty) {
      return placeholder;
    }

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') ||
        source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SHEET HANDLE
// ═══════════════════════════════════════════════════════════════════

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 39,
        height: 4,
        decoration: BoxDecoration(
          color: _Zal.lineStrong,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }
}
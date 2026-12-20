// features/fitness/database/ui/screens/exercise_library_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION
// Тот же дизайн-язык, что и DayFeedScreen: палитра _Zal, бумага,
// хайрлайны, орнаменты, Manrope (заголовки/цифры) + Inter (капс).
// Логика фильтров, сетка, создание упражнения и выбор фото сохранены.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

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

// ═══════════════════════════════════════════════════════════════════
// DESIGN SYSTEM — эталон DayFeedScreen (light editorial)
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);

  static const ink = Color(0xFF202720);
  static const inkSoft = Color(0xFF4C564C);
  static const muted = Color(0xFF858D83);

  static const line = Color(0xFFE2E6DE);
  static const lineStrong = Color(0xFFCFD6CB);

  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);

  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF6EBE2);

  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EFF8);

  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF7E9EA);

  static const yellow = Color(0xFFC49B42);
  static const track = Color(0xFFE9ECE6);
  static const gold = Color(0xFFB98A3E);
  static const shadow = Color(0xFF344333);
}

class _R {
  final double scale;

  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.2)
      .toDouble();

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
  double spacing = 0,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

/// Капс-подпись (editorial overline).
TextStyle _mono({
  double size = 10,
  Color color = _Zal.sage,
  FontWeight weight = FontWeight.w900,
  double spacing = 1.2,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: 1.15,
  );
}

/// Цифры — Manrope с табличными фигурами.
TextStyle _num({
  double size = 11,
  Color color = _Zal.ink,
  FontWeight weight = FontWeight.w800,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: -.3,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

String _fmtWeight(double v) {
  final s = v.toStringAsFixed(1);
  final trimmed = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  return trimmed.replaceAll('.', ',');
}

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

/// Яркий цвет мышечной группы не читается на бумаге как текст —
/// притягиваем его к лесному, сохраняя оттенок.
Color _inkAccent(Color c) => Color.lerp(c, _Zal.forest, .45)!;

BoxDecoration _surface({
  Color color = _Zal.paper,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : color,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: _Zal.shadow.withValues(alpha: .045),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ]
          : null,
    );

// ═══════════════════════════════════════════════════════════════════
// EDITORIAL-ЭЛЕМЕНТЫ
// ═══════════════════════════════════════════════════════════════════

class _Diamond extends StatelessWidget {
  final double size;
  final Color color;

  const _Diamond({this.size = 4, this.color = _Zal.gold});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color color;

  const _Ornament({this.width = 24, this.color = _Zal.sage});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: width, height: 1, color: color),
      SizedBox(width: width * .3),
      _Diamond(size: 4, color: color),
      SizedBox(width: width * .3),
      Container(width: width, height: 1, color: color),
    ],
  );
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

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class ExerciseLibraryScreen extends StatefulWidget {
  final bool isDark;
  final bool isCompact;

  const ExerciseLibraryScreen({
    super.key,
    this.isDark = false,
    this.isCompact = false,
  });

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late final AnimationController _entranceController;

  final TextEditingController _searchController = TextEditingController();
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

  List<Tab> get _tabs =>
      _tabsData.map((item) => Tab(text: item['label'] as String)).toList();

  bool get _filtersActive =>
      _searchQuery.trim().isNotEmpty ||
          _selectedMuscle != null ||
          _selectedType != null;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: _tabs.length, vsync: this);

    _tabController.addListener(() {
      if (_tabController.indexIsChanging || !mounted) return;
      final next = _tabsData[_tabController.index]['type'] as ExerciseType?;
      //.Listener дёргается на каждом тике анимации — перерисовываем
      // только когда тип реально изменился.
      if (next != _selectedType) setState(() => _selectedType = next);
    });

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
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
    await Future<void>.delayed(const Duration(milliseconds: 300));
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
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        floatingActionButton: _buildCreateButton(r, provider),
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _PaperWashPainter()),
              ),
            ),
            SafeArea(
              bottom: false,
              child: RefreshIndicator(
                color: _Zal.sage,
                backgroundColor: _Zal.paper,
                displacement: 45,
                onRefresh: _refresh,
                child: RawScrollbar(
                  controller: _scrollController,
                  thickness: 3,
                  radius: const Radius.circular(4),
                  thumbColor: _Zal.sage.withValues(alpha: .45),
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _appear(0.02, _buildCompactHeader(provider, r)),
                      ),
                      SliverToBoxAdapter(
                        child: _appear(0.09, _buildControlRow(r)),
                      ),
                      SliverToBoxAdapter(child: _buildExpandableSearch(r)),
                      SliverToBoxAdapter(child: _buildExpandableCategories(r)),
                      SliverToBoxAdapter(child: _buildExpandableMuscles(r)),
                      SliverToBoxAdapter(
                        child: _buildResultsHeader(r, exercises.length),
                      ),
                      if (exercises.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _buildEmptyState(r),
                        )
                      else
                        SliverPadding(
                          // Минимальные боковые отступы: сетка почти
                          // касается краёв экрана.
                          padding: EdgeInsets.fromLTRB(
                            r.s(2),
                            r.s(12),
                            r.s(2),
                            r.s(120),
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: r.s(4),
                              mainAxisSpacing: r.s(widget.isCompact ? 16 : 22),
                              childAspectRatio: widget.isCompact ? .74 : .69,
                            ),
                            delegate: SliverChildBuilderDelegate(
                                  (context, index) => _buildExerciseCard(
                                exercises[index],
                                provider,
                                r,
                                index,
                              ),
                              childCount: exercises.length,
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                          child: Column(
                            children: [
                              _Ornament(
                                width: r.s(26),
                                color: _Zal.sage.withValues(alpha: .45),
                              ),
                              SizedBox(height: r.s(10)),
                              Text(
                                'Сильное тело строится из повторений.',
                                style: _body(size: 10, color: _Zal.muted),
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
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // HEADER
  // ═════════════════════════════════════════════════════════════════

  Widget _buildCompactHeader(FitnessProvider provider, _R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(19), r.s(12), r.s(19), r.s(15)),
      child: Row(
        children: [
          Container(
            width: r.s(43),
            height: r.s(43),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_Zal.forest, _Zal.sage],
              ),
              border: Border.all(color: _Zal.sage.withValues(alpha: .45)),
              boxShadow: [
                BoxShadow(
                  color: _Zal.sage.withValues(alpha: .26),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.fitness_center_rounded,
              color: _Zal.lime,
              size: r.s(20),
            ),
          ),
          SizedBox(width: r.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _Diamond(size: 4, color: _Zal.gold),
                    SizedBox(width: r.s(6)),
                    Flexible(
                      child: Text(
                        'ZAL / MOVEMENT LIBRARY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _mono(size: r.fs(8)),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(4)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_Zal.forest, _Zal.sage, _Zal.gold],
                      stops: [0.0, 0.62, 1.0],
                    ).createShader(bounds),
                    child: Text(
                      'Упражнения',
                      style: _display(
                        size: r.fs(23),
                        color: Colors.white,
                        weight: FontWeight.w900,
                        spacing: -1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: r.s(8)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.s(10),
              vertical: r.s(8),
            ),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _Zal.sage.withValues(alpha: .30)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, color: _Zal.sage, size: r.s(14)),
                SizedBox(width: r.s(5)),
                Text(
                  '${provider.exercises.length}',
                  style: _num(size: r.fs(11), color: _Zal.ink),
                ),
                SizedBox(width: r.s(4)),
                Text('УПР.', style: _mono(size: r.fs(7.5), spacing: .8)),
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
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(2), r.s(18), r.s(12)),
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
              duration: _dur(180),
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
              duration: _dur(180),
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
              activeLabel: _searchQuery.isEmpty ? null : _searchQuery,
              duration: _dur(180),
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
        padding: EdgeInsets.fromLTRB(r.s(18), 0, r.s(18), r.s(12)),
        child: Container(
          height: r.s(53),
          decoration: _surface(radius: 30, shadow: false),
          child: Row(
            children: [
              SizedBox(width: r.s(14)),
              const Icon(Icons.search_rounded,
                  color: _Zal.sage, size: 19),
              SizedBox(width: r.s(10)),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value),
                  cursorColor: _Zal.sage,
                  style: _body(
                    size: 13,
                    color: _Zal.ink,
                    weight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Например, жим лёжа...',
                    hintStyle: _body(size: 12, color: _Zal.muted),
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
                  icon: const Icon(Icons.close_rounded,
                      color: _Zal.muted, size: 17),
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
        margin: EdgeInsets.fromLTRB(r.s(18), 0, r.s(18), r.s(12)),
        padding: EdgeInsets.all(r.s(5)),
        decoration: BoxDecoration(
          color: _Zal.paperAlt,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          indicator: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withValues(alpha: .26),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          labelColor: _Zal.lime,
          unselectedLabelColor: _Zal.muted,
          labelPadding: EdgeInsets.symmetric(horizontal: r.s(13)),
          labelStyle: GoogleFonts.inter(
            fontSize: r.fs(10),
            fontWeight: FontWeight.w900,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: r.fs(10),
            fontWeight: FontWeight.w700,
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
        .where((m) =>
    m != MuscleGroup.cardio_vascular && m != MuscleGroup.flexibility)
        .toList();

    return AnimatedSize(
      duration: _dur(260),
      curve: Curves.easeOutCubic,
      child: _musclesExpanded
          ? Padding(
        padding: EdgeInsets.fromLTRB(r.s(18), 0, r.s(18), r.s(12)),
        child: Wrap(
          spacing: r.s(7),
          runSpacing: r.s(7),
          children: muscles.map((muscle) {
            final selected = _selectedMuscle == muscle;

            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedMuscle = selected ? null : muscle;
                });
              },
              child: AnimatedContainer(
                duration: _dur(180),
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(12),
                  vertical: r.s(9),
                ),
                decoration: BoxDecoration(
                  color: selected ? _Zal.lime : _Zal.paper,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: selected
                        ? _Zal.sage.withValues(alpha: .55)
                        : _Zal.line,
                  ),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                      color: _Zal.lime.withValues(alpha: .5),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: r.s(6),
                      height: r.s(6),
                      decoration: BoxDecoration(
                        color: muscle.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: r.s(6)),
                    Text(
                      muscle.displayName,
                      style: _body(
                        size: 10,
                        color: selected ? _Zal.forest : _Zal.inkSoft,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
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
  // RESULTS HEADER — заголовок с волосной линейкой, как «Timeline»
  // ═════════════════════════════════════════════════════════════════

  Widget _buildResultsHeader(_R r, int count) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(19), r.s(4), r.s(19), 0),
      child: Row(
        children: [
          Text(
            'БИБЛИОТЕКА',
            style: _mono(size: r.fs(8.5), color: _Zal.sage),
          ),
          SizedBox(width: r.s(10)),
          Expanded(child: Container(height: 1, color: _Zal.line)),
          SizedBox(width: r.s(10)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.s(8),
              vertical: r.s(4),
            ),
            decoration: BoxDecoration(
              color: _Zal.sageSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count ${_plural(count, 'УПРАЖНЕНИЕ', 'УПРАЖНЕНИЯ', 'УПРАЖНЕНИЙ')}',
              style: _mono(size: r.fs(8), spacing: .8),
            ),
          ),
          if (_filtersActive) ...[
            SizedBox(width: r.s(8)),
            Tooltip(
              message: 'Сбросить фильтры',
              child: Material(
                color: _Zal.paper,
                shape: CircleBorder(
                  side: BorderSide(color: _Zal.rose.withValues(alpha: .35)),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _resetFilters,
                  child: SizedBox(
                    width: r.s(28),
                    height: r.s(28),
                    child: Icon(Icons.filter_alt_off_rounded,
                        size: r.s(14), color: _Zal.rose),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CREATE BUTTON
  // ═════════════════════════════════════════════════════════════════

  Widget _buildCreateButton(_R r, FitnessProvider provider) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.s(8)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _Zal.shadow.withValues(alpha: .18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: _Zal.sage.withValues(alpha: .22),
              blurRadius: 22,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showAddExerciseDialog(context, provider, r);
          },
          backgroundColor: _Zal.forest,
          foregroundColor: _Zal.lime,
          elevation: 0,
          icon: const Icon(Icons.add_rounded, size: 21),
          label: Text('СОЗДАТЬ', style: _mono(size: 10, color: _Zal.lime)),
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
        : _Zal.sage;

    final hasImage = exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChangeNotifierProvider<FitnessProvider>.value(
              value: provider,
              child: ExerciseDetailScreen(
                exercise: exercise,
                isDark: widget.isDark,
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
                child: Container(
                  padding: EdgeInsets.all(r.s(3)),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _Zal.paper,
                    border: Border.all(color: _Zal.line),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: .14),
                        blurRadius: r.s(16),
                      ),
                      BoxShadow(
                        color: _Zal.shadow.withValues(alpha: .07),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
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
                                    accent.withValues(alpha: .20),
                                    _Zal.sageSoft,
                                    _Zal.paperAlt,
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
                          ],
                        ),
                      ),

                      // Тонкая обводка цветом мышечной группы.
                      IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: .55),
                              width: 1.1,
                            ),
                          ),
                        ),
                      ),

                      if (exercise.isCustom)
                        Positioned(
                          right: r.s(6),
                          top: r.s(6),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: r.s(9),
                              vertical: r.s(5),
                            ),
                            decoration: BoxDecoration(
                              color: _Zal.lime,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: _Zal.sage.withValues(alpha: .40),
                              ),
                            ),
                            child: Text(
                              'МОЁ',
                              style: _mono(
                                size: 7.5,
                                color: _Zal.forest,
                                spacing: .8,
                              ),
                            ),
                          ),
                        ),

                      if (lastProgress != null)
                        Positioned(
                          left: r.s(8),
                          right: r.s(8),
                          bottom: r.s(13),
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.s(9),
                                vertical: r.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.paper.withValues(alpha: .94),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _Zal.sage.withValues(alpha: .32),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.trending_up_rounded,
                                      color: _Zal.sage, size: r.s(12)),
                                  SizedBox(width: r.s(4)),
                                  Text(
                                    '${_fmtWeight((lastProgress.bestWeight ?? 0).toDouble())}'
                                        ' × ${lastProgress.bestReps ?? 0}',
                                    style: _num(
                                      size: r.fs(9),
                                      color: _Zal.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                      Positioned(
                        right: r.s(2),
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Container(
                            width: r.s(26),
                            height: r.s(26),
                            decoration: BoxDecoration(
                              color: _Zal.paper,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _Zal.sage.withValues(alpha: .35),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _Zal.shadow.withValues(alpha: .08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.arrow_outward_rounded,
                              color: _Zal.forest,
                              size: r.s(12),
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
                        color: _inkAccent(accent),
                        weight: FontWeight.w900,
                        spacing: .9,
                      ),
                    ),
                  const Spacer(),
                  _Ornament(
                    width: r.s(14),
                    color: _Zal.sage.withValues(alpha: .35),
                  ),
                  SizedBox(height: r.s(7)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: r.s(5),
                        height: r.s(5),
                        decoration: BoxDecoration(
                          color:
                          lastProgress == null ? _Zal.lineStrong : _Zal.sage,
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
                          style: _body(size: 8.5, color: _Zal.muted),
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
        cachePx: (r.s(190) * 3).round(),
        fallback: _buildIconPlaceholder(accent, type, r),
      ),
    );
  }

  Widget _buildIconPlaceholder(Color accent, ExerciseType type, _R r) {
    return ColoredBox(
      color: _Zal.sageSoft,
      child: Center(
        child: Icon(
          _getExerciseIcon(type),
          size: r.s(53),
          color: _inkAccent(accent).withValues(alpha: .70),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EMPTY STATE — пунктирная рамка, как «День ещё не написан»
  // ═════════════════════════════════════════════════════════════════

  Widget _buildEmptyState(_R r) {
    return Padding(
      padding: EdgeInsets.all(r.s(28)),
      child: Center(
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: _Zal.sage.withValues(alpha: .55),
            radius: r.s(22),
          ),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: r.s(22),
              vertical: r.s(30),
            ),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: r.s(76),
                  height: r.s(76),
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.sage.withValues(alpha: .22)),
                  ),
                  child: Icon(Icons.search_off_rounded,
                      size: r.s(32), color: _Zal.sage),
                ),
                SizedBox(height: r.s(18)),
                Text(
                  'Ничего не найдено',
                  style: _display(size: r.fs(19), weight: FontWeight.w900),
                ),
                SizedBox(height: r.s(9)),
                _Ornament(
                  width: r.s(26),
                  color: _Zal.sage.withValues(alpha: .5),
                ),
                SizedBox(height: r.s(10)),
                Text(
                  'Попробуй изменить фильтры\nили добавь своё упражнение',
                  textAlign: TextAlign.center,
                  style: _body(size: 12, color: _Zal.muted, height: 1.5),
                ),
                if (_filtersActive) ...[
                  SizedBox(height: r.s(14)),
                  TextButton(
                    onPressed: _resetFilters,
                    child: Text(
                      'Сбросить фильтры',
                      style: _body(
                        size: 12,
                        color: _Zal.sage,
                        weight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FILTER LOGIC
  // ═════════════════════════════════════════════════════════════════

  List<Exercise> _getFilteredExercises(FitnessProvider provider) {
    List<Exercise> result = List.from(provider.exercises);

    if (_searchQuery.isNotEmpty) {
      result = provider.searchExercises(_searchQuery);
    }

    if (_selectedMuscle != null) {
      result =
          result.where((e) => e.muscleGroups.contains(_selectedMuscle)).toList();
    }

    if (_selectedType != null) {
      result = result.where((e) => e.exerciseType == _selectedType).toList();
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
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
                bottom: MediaQuery.of(ctx).viewInsets.bottom + r.s(22),
              ),
              decoration: const BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SheetHandle(),
                    SizedBox(height: r.s(20)),
                    Row(
                      children: [
                        Container(
                          width: r.s(48),
                          height: r.s(48),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_Zal.forest, _Zal.sage],
                            ),
                            borderRadius: BorderRadius.circular(r.s(15)),
                            boxShadow: [
                              BoxShadow(
                                color: _Zal.sage.withValues(alpha: .26),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(Icons.add_rounded,
                              color: _Zal.lime, size: r.s(24)),
                        ),
                        SizedBox(width: r.s(13)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ТВОЯ БИБЛИОТЕКА',
                                style: _mono(size: 8, color: _Zal.sage),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Новое упражнение',
                                style: _display(
                                  size: r.fs(22),
                                  weight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(14)),
                    _Ornament(
                      width: r.s(34),
                      color: _Zal.sage.withValues(alpha: .45),
                    ),
                    SizedBox(height: r.s(18)),
                    _buildField(nameController, 'НАЗВАНИЕ', r),
                    SizedBox(height: r.s(13)),
                    _buildField(descController, 'ОПИСАНИЕ', r, maxLines: 3),
                    SizedBox(height: r.s(15)),
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.selectionClick();

                        final newUrl = await showExerciseImageSelector(
                          context: ctx,
                          currentImageUrl: imageUrl,
                          isCustom: true,
                          defaultImageUrl: null,
                        );

                        if (newUrl != null && ctx.mounted) {
                          setSheetState(() {
                            imageUrl = newUrl.isEmpty ? null : newUrl;
                          });
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.all(r.s(13)),
                        decoration: _surface(radius: r.s(15), shadow: false),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ИЗОБРАЖЕНИЕ',
                                      style: _mono(size: 8)),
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
                            const Icon(Icons.chevron_right_rounded,
                                color: _Zal.muted),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: r.s(17)),
                    _sheetLabel('ТИП УПРАЖНЕНИЯ', r),
                    Container(
                      decoration: _surface(radius: r.s(14), shadow: false),
                      child: DropdownButtonFormField<ExerciseType>(
                        initialValue: selectedType,
                        dropdownColor: _Zal.paper,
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
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: _Zal.sage),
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
                          setSheetState(() => selectedType = value);
                        },
                      ),
                    ),
                    SizedBox(height: r.s(18)),
                    _sheetLabel('РАБОТАЮЩИЕ МЫШЦЫ', r),
                    Wrap(
                      spacing: r.s(7),
                      runSpacing: r.s(7),
                      children: MuscleGroup.values
                          .where((m) =>
                      m != MuscleGroup.fullBody &&
                          m != MuscleGroup.cardio_vascular &&
                          m != MuscleGroup.flexibility)
                          .map((muscle) {
                        final selected = selectedMuscles.contains(muscle);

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
                              color: selected ? _Zal.lime : _Zal.paper,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? _Zal.sage.withValues(alpha: .55)
                                    : _Zal.line,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  const Icon(Icons.check_rounded,
                                      size: 12, color: _Zal.forest),
                                  const SizedBox(width: 4),
                                ] else ...[
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: muscle.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  muscle.displayName,
                                  style: _body(
                                    size: 10,
                                    color:
                                    selected ? _Zal.forest : _Zal.inkSoft,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: r.s(18)),
                    _buildField(tipsController, 'СОВЕТЫ ПО ТЕХНИКЕ', r,
                        maxLines: 2),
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
                                foregroundColor: _Zal.muted,
                                side: const BorderSide(color: _Zal.lineStrong),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'Отмена',
                                style: _body(
                                  size: 12,
                                  color: _Zal.muted,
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
                                if (nameController.text.trim().isEmpty) {
                                  HapticFeedback.mediumImpact();
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(_snack(
                                      'Введите название упражнения',
                                      icon: Icons.warning_amber_rounded,
                                      accent: _Zal.peach,
                                    ));
                                  return;
                                }

                                HapticFeedback.mediumImpact();

                                final name = nameController.text.trim();

                                await provider.addExercise(
                                  name: name,
                                  description: descController.text.trim(),
                                  muscleGroups: selectedMuscles,
                                  exerciseType: selectedType,
                                  imageUrl: imageUrl,
                                  techniqueTips:
                                  tipsController.text.trim().isNotEmpty
                                      ? tipsController.text.trim()
                                      : null,
                                );

                                if (ctx.mounted) Navigator.pop(ctx);
                                if (!mounted) return;

                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(_snack(
                                    '«$name» создано',
                                    icon: Icons.check_circle_rounded,
                                    accent: _Zal.sage,
                                  ));
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _Zal.forest,
                                foregroundColor: _Zal.lime,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'СОЗДАТЬ УПРАЖНЕНИЕ',
                                style: _mono(size: 9, color: _Zal.lime),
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
      padding: EdgeInsets.only(left: r.s(2), bottom: r.s(7)),
      child: Row(
        children: [
          const _Diamond(size: 4, color: _Zal.gold),
          SizedBox(width: r.s(7)),
          Text(value, style: _mono(size: 8, color: _Zal.sage)),
        ],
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
          Icon(icon, color: accent, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: _body(
                size: 12,
                color: _Zal.ink,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: _Zal.paper,
      behavior: SnackBarBehavior.floating,
      elevation: 2,
      margin: const EdgeInsets.all(15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: .35)),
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
          cursorColor: _Zal.sage,
          textCapitalization: TextCapitalization.sentences,
          style: _body(
            size: 13,
            color: _Zal.ink,
            weight: FontWeight.w600,
            height: 1.5,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.paper,
            hintText: 'Введите текст...',
            hintStyle: _body(color: _Zal.muted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(color: _Zal.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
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
  final Duration duration;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.expanded,
    required this.onTap,
    required this.duration,
    this.activeLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? _Zal.lime : _Zal.paper,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: duration,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: active ? _Zal.sage.withValues(alpha: .55) : _Zal.line,
              width: active ? 1.2 : 1,
            ),
            boxShadow: active
                ? [
              BoxShadow(
                color: _Zal.lime.withValues(alpha: .5),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: active ? _Zal.forest : _Zal.sage),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  active && activeLabel != null ? activeLabel! : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _body(
                    size: 9.5,
                    color: active ? _Zal.forest : _Zal.inkSoft,
                    weight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 1),
              AnimatedRotation(
                turns: expanded ? .5 : 0,
                duration: duration,
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 14,
                  color: active ? _Zal.forest : _Zal.muted,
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
// IMAGE LOADER (с ограничением декодирования)
// ═══════════════════════════════════════════════════════════════════

class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  final int? cachePx;

  const _AppImage({
    this.path,
    this.fit = BoxFit.cover,
    this.fallback,
    this.cachePx,
  });

  @override
  Widget build(BuildContext context) {
    final source = path;
    final placeholder = fallback ?? const SizedBox.shrink();
    final px = cachePx?.clamp(64, 1600);

    if (source == null || source.isEmpty) return placeholder;

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: px,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: px,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: px,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PAINTERS — бумага и пунктир
// ═══════════════════════════════════════════════════════════════════

class _PaperWashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _wash(canvas, Offset(size.width * .92, -size.height * .03),
        size.width * .62, _Zal.lime.withValues(alpha: .14));
    _wash(canvas, Offset(-size.width * .12, size.height * .38),
        size.width * .66, _Zal.sage.withValues(alpha: .05));
    _wash(canvas, Offset(size.width * .95, size.height * .94),
        size.width * .55, _Zal.blue.withValues(alpha: .04));
  }

  void _wash(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _PaperWashPainter old) => false;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
    this.dash = 6,
    this.gap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length = math.min(dash, metric.length - distance);
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
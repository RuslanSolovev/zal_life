
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';
import '../../providers/wellness_provider.dart';
import '../widgets/product_knowledge_sheet.dart';
import 'add_food_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE — FOOD JOURNAL × NEO MARKET
// Editorial food discovery + modern product market.
// Existing NutritionProvider / WellnessProvider APIs are preserved.
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const paper2 = Color(0xFF1B241E);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF29342D);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const orange = Color(0xFFFFB17A);
  static const orangeSoft = Color(0xFF291E17);
  static const sage = Color(0xFF8CD9B4);
  static const sageSoft = Color(0xFF17251E);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF291B20);
  static const yellow = Color(0xFFF0D477);
  static const blue = Color(0xFF8EB8FF);
}

class _Type {
  static TextStyle display(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    height: 1.02,
    color: _Zal.ink,
  );

  static TextStyle title(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.55,
    color: _Zal.ink,
  );

  static TextStyle body(double size) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: _Zal.muted,
  );

  static TextStyle overline({Color color = _Zal.muted}) =>
      GoogleFonts.inter(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
        color: color,
      );

  static TextStyle number(double size, {Color color = _Zal.ink}) =>
      GoogleFonts.manrope(
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: color,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      );
}

class FoodSearchScreen extends StatelessWidget {
  final bool isDark;

  const FoodSearchScreen({super.key, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        bottom: false,
        child: FoodSearchContent(),
      ),
    );
  }
}

enum FoodSortMode { name, caloriesAsc, caloriesDesc, proteinDesc }

class FoodSearchContent extends StatefulWidget {
  const FoodSearchContent({super.key});

  @override
  State<FoodSearchContent> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchContent> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  final _scrollController = ScrollController();

  Timer? _debounceTimer;

  String _rawQuery = '';
  String _query = '';
  String? _selectedCategory;

  bool _favoritesOnly = false;
  bool _seasonalOnly = false;
  bool _reduceMotion = false;
  bool _initialLoad = true;

  FoodSortMode _sortMode = FoodSortMode.name;

  List<FoodProduct>? _cacheFiltered;
  String _cacheQuery = '__';
  String? _cacheCategory = '__';
  bool _cacheFavorites = false;
  bool _cacheSeasonal = false;
  FoodSortMode _cacheSort = FoodSortMode.name;
  int _cacheProductsId = -1;

  @override
  void initState() {
    super.initState();

    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });

    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _initialLoad = false);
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
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  void _onSearchChanged(String value) {
    setState(() => _rawQuery = value);
    _debounceTimer?.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchCtrl.clear();
    setState(() {
      _rawQuery = '';
      _query = '';
    });
  }

  void _clearAllFilters() {
    _debounceTimer?.cancel();
    _searchCtrl.clear();

    setState(() {
      _rawQuery = '';
      _query = '';
      _selectedCategory = null;
      _favoritesOnly = false;
      _seasonalOnly = false;
    });
  }

  void _focusSearch() {
    _searchFocus.requestFocus();

    if (_scrollController.hasClients &&
        _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: _dur(260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NutritionProvider>();
    final wellness = context.read<WellnessProvider>();

    final products = _filtered(provider);
    final categories = _categories(provider.products);

    final hasFavorites =
    provider.products.any((p) => p.isFavorite);
    final hasSeasonal =
    provider.products.any((p) => wellness.isInSeason(p));

    final nowEntries =
    provider.getEntriesForDate(DateTime.now());

    final inDiary = <String, double>{};
    for (final entry in nowEntries) {
      inDiary[entry.productId] =
          (inDiary[entry.productId] ?? 0) + entry.grams;
    }

    final showShimmer = _initialLoad &&
        products.isEmpty &&
        _query.isEmpty &&
        _selectedCategory == null &&
        !_favoritesOnly &&
        !_seasonalOnly;

    final filterActive = _query.isNotEmpty ||
        _selectedCategory != null ||
        _favoritesOnly ||
        _seasonalOnly;

    return Stack(
      children: [
        CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _JournalHeaderDelegate(
                count: products.length,
                sortActive: _sortMode != FoodSortMode.name,
                reduceMotion: _reduceMotion,
                onBack: () {
                  HapticFeedback.selectionClick();
                  Navigator.maybePop(context);
                },
                onSearch: _focusSearch,
                onSort: _showSortSheet,
              ),
            ),

            // FOOD JOURNAL COVER
            if (!filterActive) ...[
              SliverToBoxAdapter(
                child: _buildEditorialIntro(
                  provider.products.length,
                  categories.length,
                ),
              ),
            ] else ...[
              SliverToBoxAdapter(
                child: _buildFilteredIntro(products.length),
              ),
            ],

            SliverToBoxAdapter(child: _buildSearchField()),

            SliverToBoxAdapter(
              child: _buildCategoryRail(
                categories,
                hasFavorites: hasFavorites,
                hasSeasonal: hasSeasonal,
              ),
            ),

            if (!filterActive && categories.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildMarketSectionTitle(
                  'Выбирай продукты',
                  'КАТАЛОГ',
                  trailing: '${products.length}',
                ),
              )
            else
              SliverToBoxAdapter(
                child: _buildResultsHeading(
                  products.length,
                  filterActive,
                ),
              ),

            if (showShimmer)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (_, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ShimmerBox(
                        height: index == 0 ? 150 : 86,
                      ),
                    ),
                    childCount: 4,
                  ),
                ),
              )
            else if (products.isEmpty)
              SliverToBoxAdapter(child: _buildEmpty(provider))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final product = products[index];
                      final featured = !filterActive &&
                          index == 0;

                      return KeyedSubtree(
                        key: ValueKey('product_${product.id}'),
                        child: _staggered(
                          index,
                          featured
                              ? _buildFeaturedProduct(
                            product,
                            inDiary,
                            wellness,
                          )
                              : _buildMarketProduct(
                            product,
                            inDiary,
                            wellness,
                            index,
                          ),
                        ),
                      );
                    },
                    childCount: products.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(
              child: SizedBox(height: 130),
            ),
          ],
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: RepaintBoundary(
            child: _buildActionBar(provider),
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EDITORIAL INTRO
  // ═════════════════════════════════════════════════════════════════

  Widget _buildEditorialIntro(int productCount, int categoryCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: _Zal.lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'ZAL LIFE  /  FOOD LIBRARY',
                style: _Type.overline(color: _Zal.lime),
              ),
              const Spacer(),
              Text(
                '01 — 26',
                style: _Type.overline(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Еда, которая',
            style: _Type.display(35),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'работает на тебя.',
                  style: _Type.display(35).copyWith(
                    color: _Zal.lime,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Icon(
                  Icons.north_east_rounded,
                  color: _Zal.lime.withOpacity(0.9),
                  size: 25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Исследуй продукты, сравнивай состав и собирай свой рацион.',
            style: _Type.body(13).copyWith(height: 1.55),
          ),
          const SizedBox(height: 20),

          // Journal statistics strip — not a dashboard card.
          Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: _Zal.line),
                bottom: BorderSide(color: _Zal.line),
              ),
            ),
            child: Row(
              children: [
                _introMetric(
                  value: _formatCount(productCount),
                  label: 'ПРОДУКТОВ',
                ),
                const SizedBox(width: 26),
                Container(width: 1, height: 28, color: _Zal.line),
                const SizedBox(width: 26),
                _introMetric(
                  value: '$categoryCount',
                  label: 'КАТЕГОРИЙ',
                ),
                const Spacer(),
                Text(
                  'ЛИСТАЙ ↓',
                  style: _Type.overline(color: _Zal.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _introMetric({
    required String value,
    required String label,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: _Type.number(19, color: _Zal.ink)),
        const SizedBox(height: 2),
        Text(label, style: _Type.overline()),
      ],
    );
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toString();
  }

  Widget _buildFilteredIntro(int count) {
    final title = _query.isNotEmpty
        ? 'Результаты поиска'
        : _favoritesOnly
        ? 'Твоя коллекция'
        : _seasonalOnly
        ? 'Сейчас в сезоне'
        : _selectedCategory != null
        ? _catName(_selectedCategory!)
        : 'Каталог';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('FOOD JOURNAL  /  КАТАЛОГ',
              style: _Type.overline(color: _Zal.lime)),
          const SizedBox(height: 8),
          Text(title, style: _Type.display(29)),
          const SizedBox(height: 5),
          Text(
            '$count ${_productWord(count)} найдено',
            style: _Type.body(12),
          ),
          const SizedBox(height: 17),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // SEARCH
  // ═════════════════════════════════════════════════════════════════

  Widget _buildSearchField() {
    final focused = _searchFocus.hasFocus;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      child: AnimatedContainer(
        duration: _dur(180),
        height: 58,
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: focused
                ? _Zal.lime.withOpacity(0.55)
                : _Zal.line,
            width: focused ? 1.3 : 1,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 17),
            Icon(
              Icons.search_rounded,
              size: 21,
              color: focused ? _Zal.lime : _Zal.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                focusNode: _searchFocus,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                cursorColor: _Zal.lime,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Продукт, ингредиент, название…',
                  hintStyle: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 12,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_rawQuery.isNotEmpty)
              _Tap(
                onTap: _clearSearch,
                child: const SizedBox(
                  width: 45,
                  height: 48,
                  child: Icon(
                    Icons.close_rounded,
                    color: _Zal.muted,
                    size: 18,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Text(
                  '⌘ K',
                  style: _Type.overline(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CATEGORY RAIL — editorial categories, not generic chips
  // ═════════════════════════════════════════════════════════════════

  Widget _buildCategoryRail(
      List<String> categories, {
        required bool hasFavorites,
        required bool hasSeasonal,
      }) {
    return Padding(
      padding: const EdgeInsets.only(top: 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'РАЗДЕЛЫ',
                  style: _Type.overline(color: _Zal.muted),
                ),
                const Spacer(),
                Text(
                  'ПРОЛИСТАЙ →',
                  style: _Type.overline(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 108,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _categoryTile(
                  title: 'Все',
                  subtitle: 'Каталог',
                  emoji: '✳',
                  selected: _selectedCategory == null &&
                      !_favoritesOnly &&
                      !_seasonalOnly,
                  accent: _Zal.lime,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedCategory = null;
                      _favoritesOnly = false;
                      _seasonalOnly = false;
                    });
                  },
                ),
                if (hasFavorites)
                  _categoryTile(
                    title: 'Избранное',
                    subtitle: 'Твоя подборка',
                    emoji: '♡',
                    selected: _favoritesOnly,
                    accent: _Zal.rose,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _favoritesOnly = !_favoritesOnly;
                        if (_favoritesOnly) {
                          _selectedCategory = null;
                          _seasonalOnly = false;
                        }
                      });
                    },
                  ),
                if (hasSeasonal)
                  _categoryTile(
                    title: 'Сезон',
                    subtitle: 'Время урожая',
                    emoji: '✿',
                    selected: _seasonalOnly,
                    accent: _Zal.sage,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _seasonalOnly = !_seasonalOnly;
                        if (_seasonalOnly) {
                          _favoritesOnly = false;
                          _selectedCategory = null;
                        }
                      });
                    },
                  ),
                ...categories.map((category) {
                  final selected = _selectedCategory == category;
                  final emoji = _categoryEmoji(category);

                  return _categoryTile(
                    title: _catName(category),
                    subtitle: 'Открыть раздел',
                    emoji: emoji,
                    selected: selected,
                    accent: _categoryAccent(category),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedCategory =
                        selected ? null : category;
                        _favoritesOnly = false;
                        _seasonalOnly = false;
                      });
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryTile({
    required String title,
    required String subtitle,
    required String emoji,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: _Tap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: _dur(180),
          width: 137,
          padding: const EdgeInsets.fromLTRB(13, 11, 12, 10),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(0.11) : _Zal.paper,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected
                  ? accent.withOpacity(0.48)
                  : _Zal.line,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    emoji,
                    style: TextStyle(
                      color: accent,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 14,
                      color: accent,
                    )
                  else
                    Icon(
                      Icons.north_east_rounded,
                      size: 13,
                      color: _Zal.muted.withOpacity(0.6),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  color: selected ? accent : _Zal.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryEmoji(String category) {
    const values = {
      'meat': '🥩',
      'fish': '🐟',
      'dairy': '🥛',
      'grains': '🌾',
      'vegetables': '🥬',
      'fruits': '🍊',
      'nuts': '🥜',
      'seeds': '🌻',
      'legumes': '🫘',
      'oils': '🫒',
      'sweets': '🍯',
      'drinks': '🥤',
      'bakery': '🥐',
      'fastfood': '🍔',
      'supplements': '⚡',
      'sauces': '🫙',
      'other': '🍽️',
    };
    return values[category] ?? '◈';
  }

  Color _categoryAccent(String category) {
    switch (category) {
      case 'meat':
      case 'fish':
        return _Zal.orange;
      case 'vegetables':
      case 'fruits':
      case 'legumes':
        return _Zal.sage;
      case 'dairy':
      case 'grains':
        return _Zal.yellow;
      case 'sweets':
      case 'bakery':
        return _Zal.rose;
      case 'supplements':
        return _Zal.blue;
      default:
        return _Zal.lime;
    }
  }

  // ═════════════════════════════════════════════════════════════════
  // SECTION HEADINGS
  // ═════════════════════════════════════════════════════════════════

  Widget _buildMarketSectionTitle(
      String title,
      String eyebrow, {
        String? trailing,
      }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: _Type.overline(color: _Zal.lime),
                ),
                const SizedBox(height: 5),
                Text(title, style: _Type.title(21)),
              ],
            ),
          ),
          if (trailing != null)
            Text(
              trailing,
              style: _Type.number(16, color: _Zal.muted),
            ),
        ],
      ),
    );
  }

  Widget _buildResultsHeading(int count, bool filterActive) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 23, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  filterActive ? 'ВЫБРАННАЯ КОЛЛЕКЦИЯ' : 'КАТАЛОГ',
                  style: _Type.overline(color: _Zal.lime),
                ),
                const SizedBox(height: 5),
                Text(
                  filterActive ? 'Найдено' : 'Все продукты',
                  style: _Type.title(21),
                ),
              ],
            ),
          ),
          Text(
            '$count',
            style: _Type.number(19, color: _Zal.muted),
          ),
          if (filterActive) ...[
            const SizedBox(width: 12),
            _Tap(
              onTap: _clearAllFilters,
              child: Text(
                'СБРОСИТЬ',
                style: _Type.overline(color: _Zal.lime),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PRODUCT PRESENTATION
  // ═════════════════════════════════════════════════════════════════

  Widget _buildFeaturedProduct(
      FoodProduct product,
      Map<String, double> inDiary,
      WellnessProvider wellness,
      ) {
    final added = inDiary[product.id] ?? 0;
    final seasonal = wellness.isInSeason(product);

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: _Tap(
        onTap: () => _showProductSheet(product),
        onLongPress: () => _toggleFavorite(product),
        child: Container(
          constraints: const BoxConstraints(minHeight: 178),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: _Zal.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: -15,
                top: -23,
                child: Text(
                  product.categoryEmoji.isNotEmpty
                      ? product.categoryEmoji
                      : '🍽️',
                  style: TextStyle(
                    fontSize: 116,
                    color: _Zal.ink.withOpacity(0.055),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _eyebrowTag(
                          product.isCustom ? 'ТВОЙ ПРОДУКТ' : 'ВЫБОР РЕДАКЦИИ',
                          _Zal.lime,
                        ),
                        const Spacer(),
                        if (seasonal)
                          const Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: _Zal.sage,
                          ),
                        if (added > 0) ...[
                          const SizedBox(width: 7),
                          _addedIndicator(added),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: _Type.title(23).copyWith(
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _catName(product.category).toUpperCase(),
                                style: _Type.overline(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${product.calories.round()}',
                              style: _Type.number(
                                32,
                                color: _Zal.lime,
                              ).copyWith(height: 1),
                            ),
                            Text(
                              'ККАЛ / 100 Г',
                              style: _Type.overline(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 17),
                    Container(height: 1, color: _Zal.line),
                    const SizedBox(height: 12),
                    _macroLine(product),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMarketProduct(
      FoodProduct product,
      Map<String, double> inDiary,
      WellnessProvider wellness,
      int index,
      ) {
    final added = inDiary[product.id] ?? 0;
    final seasonal = wellness.isInSeason(product);
    final accent = _categoryAccent(product.category);

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: _Tap(
        onTap: () => _showProductSheet(product),
        onLongPress: () => _toggleFavorite(product),
        child: Container(
          constraints: const BoxConstraints(minHeight: 91),
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: index % 4 == 0 ? _Zal.paper2 : _Zal.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            children: [
              Container(
                width: 49,
                height: 55,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  product.categoryEmoji.isNotEmpty
                      ? product.categoryEmoji
                      : _categoryEmoji(product.category),
                  style: const TextStyle(fontSize: 25),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        if (seasonal) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.eco_rounded,
                            size: 13,
                            color: _Zal.sage,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      product.isCustom
                          ? '${_catName(product.category).toUpperCase()}  ·  МОЙ'
                          : _catName(product.category).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _Type.overline(),
                    ),
                    const SizedBox(height: 8),
                    _macroLine(product, compact: true),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${product.calories.round()}',
                    style: _Type.number(
                      20,
                      color: _Zal.lime,
                    ),
                  ),
                  Text(
                    'ККАЛ',
                    style: _Type.overline(),
                  ),
                  if (added > 0) ...[
                    const SizedBox(height: 5),
                    _addedIndicator(added),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _macroLine(
      FoodProduct product, {
        bool compact = false,
      }) {
    final size = compact ? 9.5 : 10.5;

    return Row(
      children: [
        _macroDot('Б', product.protein, _Zal.sage, size),
        SizedBox(width: compact ? 9 : 15),
        _macroDot('Ж', product.fat, _Zal.yellow, size),
        SizedBox(width: compact ? 9 : 15),
        _macroDot('У', product.carbs, _Zal.rose, size),
        const Spacer(),
        if (!compact)
          Text(
            'НА 100 Г',
            style: _Type.overline(),
          ),
      ],
    );
  }

  Widget _macroDot(
      String label,
      double value,
      Color color,
      double size,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$label ${value.toStringAsFixed(1)}',
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: size,
            fontWeight: FontWeight.w600,
            fontFeatures: const [
              ui.FontFeature.tabularFigures(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _eyebrowTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: _Type.overline(color: color).copyWith(
          fontSize: 8,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _addedIndicator(double grams) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: _Zal.sage.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_rounded,
            size: 10,
            color: _Zal.sage,
          ),
          const SizedBox(width: 3),
          Text(
            '${grams.round()} г',
            style: GoogleFonts.inter(
              color: _Zal.sage,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  void _toggleFavorite(FoodProduct product) {
    HapticFeedback.mediumImpact();

    context
        .read<NutritionProvider>()
        .toggleFavorite(product.id);

    final wasFavorite = product.isFavorite;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasFavorite
              ? 'Убрано из избранного'
              : 'Добавлено в избранное',
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _Zal.paper2,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        action: SnackBarAction(
          label: 'Отменить',
          textColor: _Zal.lime,
          onPressed: () {
            HapticFeedback.heavyImpact();
            context
                .read<NutritionProvider>()
                .toggleFavorite(product.id);
          },
        ),
      ),
    );
  }

  Widget _staggered(int index, Widget child) {
    if (_reduceMotion || index >= 8) return child;

    final start = (index * 35).clamp(0, 280) / 400.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Interval(
        start,
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (_, value, current) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 12),
          child: current,
        ),
      ),
      child: child,
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═════════════════════════════════════════════════════════════════

  Widget _buildEmpty(NutritionProvider provider) {
    final special = _favoritesOnly || _seasonalOnly;

    final IconData icon;
    final String title;
    final String subtitle;
    final Color accent;

    if (_favoritesOnly) {
      icon = Icons.bookmark_border_rounded;
      title = 'Здесь пока пусто';
      subtitle =
      'Сохраняй продукты в избранное долгим нажатием';
      accent = _Zal.rose;
    } else if (_seasonalOnly) {
      icon = Icons.spa_outlined;
      title = 'Сезонная полка пуста';
      subtitle =
      'В базе пока нет продуктов, подходящих под этот месяц';
      accent = _Zal.sage;
    } else if (_selectedCategory != null && _query.isEmpty) {
      icon = Icons.inventory_2_outlined;
      title = 'Раздел пока пуст';
      subtitle = 'Попробуй выбрать другую категорию';
      accent = _Zal.orange;
    } else {
      icon = Icons.search_off_rounded;
      title = 'Ничего не найдено';
      subtitle = 'Измени запрос или создай свой продукт';
      accent = _Zal.orange;
    }

    final active = _query.isNotEmpty ||
        _selectedCategory != null ||
        _favoritesOnly ||
        _seasonalOnly;

    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 45, 25, 35),
      child: Column(
        children: [
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.09),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withOpacity(0.24),
              ),
            ),
            child: Icon(icon, size: 33, color: accent),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: _Type.title(21),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: _Type.body(13).copyWith(height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 23),
          if (active)
            _primaryButton(
              label: special ? 'ПОКАЗАТЬ ВСЁ' : 'СБРОСИТЬ ФИЛЬТРЫ',
              onTap: _clearAllFilters,
            ),
          if (!special) ...[
            const SizedBox(height: 10),
            _secondaryButton(
              label: 'Создать продукт',
              onTap: _showCustomProductSheet,
            ),
          ],
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return _Tap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: _Zal.lime,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.canvas,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  Widget _secondaryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return _Tap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Zal.line),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FLOATING ACTION BAR
  // ═════════════════════════════════════════════════════════════════

  Widget _buildActionBar(NutritionProvider provider) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: _Zal.canvas.withOpacity(0.91),
            border: const Border(
              top: BorderSide(color: _Zal.line),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 11, 18, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _Tap(
                      onTap: _showCustomProductSheet,
                      child: Container(
                        height: 51,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.paper2,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_rounded,
                              color: _Zal.lime,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Свой продукт',
                              style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Tap(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.maybePop(context);
                    },
                    child: Container(
                      width: 51,
                      height: 51,
                      decoration: const BoxDecoration(
                        color: _Zal.lime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: _Zal.canvas,
                        size: 24,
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
  // SORT
  // ═════════════════════════════════════════════════════════════════

  void _showSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SortPanel(
        current: _sortMode,
        onSelected: (mode) {
          setState(() => _sortMode = mode);
        },
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PRODUCT DETAIL
  // ═════════════════════════════════════════════════════════════════

  void _showProductSheet(FoodProduct product) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ProductDetailSheet(
        product: product,
        provider: context.read<NutritionProvider>(),
        wellness: context.read<WellnessProvider>(),
        date: DateTime.now(),
        reduceMotion: _reduceMotion,
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CREATE CUSTOM PRODUCT
  // ═════════════════════════════════════════════════════════════════

  Future<void> _showCustomProductSheet() async {
    final createdName = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CustomProductSheet(
        provider: context.read<NutritionProvider>(),
        reduceMotion: _reduceMotion,
      ),
    );

    if (createdName == null || !mounted) return;

    final provider = context.read<NutritionProvider>();

    FoodProduct? created;
    for (final product in provider.products) {
      if (product.isCustom && product.name == createdName) {
        created = product;
        break;
      }
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Продукт добавлен в базу',
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _Zal.paper2,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        action: created != null
            ? SnackBarAction(
          label: 'Открыть',
          textColor: _Zal.lime,
          onPressed: () => _showProductSheet(created!),
        )
            : null,
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FILTERING / SORTING
  // ═════════════════════════════════════════════════════════════════

  List<FoodProduct> _filtered(NutritionProvider provider) {
    final productsId = identityHashCode(provider.products);

    if (_cacheFiltered != null &&
        _cacheQuery == _query &&
        _cacheCategory == _selectedCategory &&
        _cacheFavorites == _favoritesOnly &&
        _cacheSeasonal == _seasonalOnly &&
        _cacheSort == _sortMode &&
        _cacheProductsId == productsId) {
      return _cacheFiltered!;
    }

    List<FoodProduct> result = _query.isEmpty
        ? List<FoodProduct>.from(provider.products)
        : List<FoodProduct>.from(
      provider.searchProducts(_query),
    );

    if (_favoritesOnly) {
      result = result.where((p) => p.isFavorite).toList();
    }

    if (_seasonalOnly) {
      final wellness = context.read<WellnessProvider>();
      result = result
          .where((p) => wellness.isInSeason(p))
          .toList();
    }

    if (_selectedCategory != null) {
      result = result
          .where((p) => p.category == _selectedCategory)
          .toList();
    }

    switch (_sortMode) {
      case FoodSortMode.name:
        result.sort(
              (a, b) => a.name
              .toLowerCase()
              .compareTo(b.name.toLowerCase()),
        );
        break;
      case FoodSortMode.caloriesAsc:
        result.sort(
              (a, b) => a.calories.compareTo(b.calories),
        );
        break;
      case FoodSortMode.caloriesDesc:
        result.sort(
              (a, b) => b.calories.compareTo(a.calories),
        );
        break;
      case FoodSortMode.proteinDesc:
        result.sort(
              (a, b) => b.protein.compareTo(a.protein),
        );
        break;
    }

    _cacheFiltered = result;
    _cacheQuery = _query;
    _cacheCategory = _selectedCategory;
    _cacheFavorites = _favoritesOnly;
    _cacheSeasonal = _seasonalOnly;
    _cacheSort = _sortMode;
    _cacheProductsId = productsId;

    return result;
  }

  List<String> _categories(List<FoodProduct> products) {
    final result = products
        .map((p) => p.category)
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    result.sort(
          (a, b) => _catName(a).compareTo(_catName(b)),
    );

    return result;
  }

  String _catName(String category) {
    const names = {
      'meat': 'Мясо',
      'fish': 'Рыба',
      'dairy': 'Молочное',
      'grains': 'Крупы',
      'vegetables': 'Овощи',
      'fruits': 'Фрукты',
      'nuts': 'Орехи',
      'seeds': 'Семена',
      'legumes': 'Бобовые',
      'oils': 'Масла',
      'sweets': 'Сладкое',
      'drinks': 'Напитки',
      'bakery': 'Выпечка',
      'fastfood': 'Фастфуд',
      'supplements': 'Добавки',
      'sauces': 'Соусы',
      'other': 'Другое',
    };

    return names[category] ?? category;
  }

  String _productWord(int count) {
    if (count == 1) return 'продукт';
    if (count >= 2 && count <= 4) return 'продукта';
    return 'продуктов';
  }
}

// ═══════════════════════════════════════════════════════════════════
// COLLAPSING JOURNAL HEADER
// ═══════════════════════════════════════════════════════════════════

class _JournalHeaderDelegate extends SliverPersistentHeaderDelegate {
  final int count;
  final bool sortActive;
  final bool reduceMotion;
  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onSort;

  _JournalHeaderDelegate({
    required this.count,
    required this.sortActive,
    required this.reduceMotion,
    required this.onBack,
    required this.onSearch,
    required this.onSort,
  });

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 78;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    final t = (shrinkOffset / (maxExtent - minExtent))
        .clamp(0.0, 1.0);

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: 14 * t,
            sigmaY: 14 * t,
          ),
          child: Container(
            color: _Zal.canvas.withOpacity(0.93 * t),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _Zal.line.withOpacity(t),
                ),
              ),
            ),
            child: Row(
              children: [
                _HeaderIcon(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: onBack,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Opacity(
                        opacity: 1 - t,
                        child: Text(
                          'ZAL LIFE  /  FOOD JOURNAL',
                          style: _Type.overline(
                            color: _Zal.lime,
                          ).copyWith(fontSize: 8),
                        ),
                      ),
                      Text(
                        'Продукты',
                        style: _Type.title(22 - 3 * t).copyWith(
                          height: 1.05,
                        ),
                      ),
                    ],
                  ),
                ),
                _HeaderIcon(
                  icon: Icons.search_rounded,
                  onTap: onSearch,
                ),
                const SizedBox(width: 8),
                _HeaderIcon(
                  icon: Icons.tune_rounded,
                  onTap: onSort,
                  active: sortActive,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(
      covariant _JournalHeaderDelegate oldDelegate,
      ) {
    return oldDelegate.count != count ||
        oldDelegate.sortActive != sortActive ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  const _HeaderIcon({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return _Tap(
      onTap: onTap,
      child: Container(
        width: 39,
        height: 39,
        decoration: BoxDecoration(
          color: active
              ? _Zal.lime.withOpacity(0.12)
              : _Zal.paper,
          shape: BoxShape.circle,
          border: Border.all(
            color: active
                ? _Zal.lime.withOpacity(0.4)
                : _Zal.line,
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: active ? _Zal.lime : _Zal.ink,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SORT PANEL
// ═══════════════════════════════════════════════════════════════════

class _SortPanel extends StatelessWidget {
  final FoodSortMode current;
  final ValueChanged<FoodSortMode> onSelected;

  const _SortPanel({
    required this.current,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(27),
        ),
        border: Border(top: BorderSide(color: _Zal.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _grabber(),
              const SizedBox(height: 19),
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Упорядочить', style: _Type.title(23)),
                    const SizedBox(height: 4),
                    Text(
                      'Как показать каталог',
                      style: _Type.body(12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              _sortOption(
                context,
                FoodSortMode.name,
                'По названию',
                'А → Я',
                Icons.sort_by_alpha_rounded,
              ),
              _sortOption(
                context,
                FoodSortMode.caloriesAsc,
                'Меньше калорий',
                'По возрастанию',
                Icons.south_rounded,
              ),
              _sortOption(
                context,
                FoodSortMode.caloriesDesc,
                'Больше калорий',
                'По убыванию',
                Icons.north_rounded,
              ),
              _sortOption(
                context,
                FoodSortMode.proteinDesc,
                'Больше белка',
                'Белковый приоритет',
                Icons.fitness_center_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sortOption(
      BuildContext context,
      FoodSortMode mode,
      String title,
      String subtitle,
      IconData icon,
      ) {
    final selected = current == mode;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: _Tap(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.pop(context);
          onSelected(mode);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: selected
                ? _Zal.lime.withOpacity(0.08)
                : _Zal.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? _Zal.lime.withOpacity(0.4)
                  : _Zal.line,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? _Zal.lime : _Zal.muted,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: _Type.body(10)),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: _Zal.lime,
                  size: 19,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRODUCT DETAIL — EDITORIAL NUTRITION VIEW
// ═══════════════════════════════════════════════════════════════════

class _ProductDetailSheet extends StatefulWidget {
  final FoodProduct product;
  final NutritionProvider provider;
  final WellnessProvider wellness;
  final DateTime date;
  final bool reduceMotion;

  const _ProductDetailSheet({
    required this.product,
    required this.provider,
    required this.wellness,
    required this.date,
    required this.reduceMotion,
  });

  @override
  State<_ProductDetailSheet> createState() =>
      _ProductDetailSheetState();
}

class _ProductDetailSheetState
    extends State<_ProductDetailSheet> {
  late final TextEditingController _gramsCtrl;
  late MealType _meal;

  @override
  void initState() {
    super.initState();
    _gramsCtrl = TextEditingController(text: '100');
    _meal = MealType.suggestForNow();
  }

  @override
  void dispose() {
    _gramsCtrl.dispose();
    super.dispose();
  }

  Duration _dur(int ms) => widget.reduceMotion
      ? Duration.zero
      : Duration(milliseconds: ms);

  FoodProduct get _current {
    try {
      return widget.provider.products.firstWhere(
            (p) => p.id == widget.product.id,
      );
    } catch (_) {
      return widget.product;
    }
  }

  Future<void> _add() async {
    final grams = double.tryParse(
      _gramsCtrl.text.replaceAll(',', '.'),
    ) ??
        0;

    if (grams <= 0) return;

    HapticFeedback.mediumImpact();

    final beforeIds = widget.provider
        .getEntriesForDate(widget.date)
        .map((entry) => entry.id)
        .toSet();

    await widget.provider.addEntry(
      product: _current,
      grams: grams,
      mealType: _meal,
      date: widget.date,
    );

    if (!mounted) return;

    final after =
    widget.provider.getEntriesForDate(widget.date);

    FoodDiaryEntry? newEntry;

    for (final entry in after) {
      if (!beforeIds.contains(entry.id)) {
        newEntry = entry;
        break;
      }
    }

    final messenger = ScaffoldMessenger.of(context);
    final mealName = _meal.displayName.toLowerCase();

    Navigator.pop(context);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Добавлено в $mealName · ${grams.round()} г',
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _Zal.paper2,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        action: newEntry != null
            ? SnackBarAction(
          label: 'Отменить',
          textColor: _Zal.rose,
          onPressed: () {
            HapticFeedback.heavyImpact();
            widget.provider.removeEntry(newEntry!.id);
          },
        )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = _current;
    final grams = double.tryParse(
      _gramsCtrl.text.replaceAll(',', '.'),
    ) ??
        0;

    final liveMacros =
    product.forGrams(grams > 0 ? grams : 0);

    final canAdd = grams > 0;
    final knowledge = widget.wellness.knowledgeFor(product);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.94,
        ),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(27),
          ),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _grabber()),
                const SizedBox(height: 21),

                // Product title.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FOOD PROFILE  /  100 GRAMS',
                            style: _Type.overline(
                              color: _Zal.lime,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            product.name,
                            style: _Type.display(27),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            _catName(product.category).toUpperCase(),
                            style: _Type.overline(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        _Tap(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.provider.toggleFavorite(product.id);
                            setState(() {});
                          },
                          child: Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: product.isFavorite
                                  ? _Zal.roseSoft
                                  : _Zal.paper,
                              shape: BoxShape.circle,
                              border: Border.all(color: _Zal.line),
                            ),
                            child: Icon(
                              product.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: product.isFavorite
                                  ? _Zal.rose
                                  : _Zal.muted,
                              size: 19,
                            ),
                          ),
                        ),
                        if (widget.wellness.isInSeason(product)) ...[
                          const SizedBox(height: 9),
                          const Icon(
                            Icons.eco_rounded,
                            color: _Zal.sage,
                            size: 19,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // Calorie hero.
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(17, 15, 17, 16),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ЭНЕРГЕТИЧЕСКАЯ ЦЕННОСТЬ',
                        style: _Type.overline(),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${product.calories.round()}',
                            style: _Type.number(
                              49,
                              color: _Zal.lime,
                            ).copyWith(height: 1),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(
                              left: 7,
                              bottom: 7,
                            ),
                            child: Text(
                              'ККАЛ',
                              style: TextStyle(
                                color: _Zal.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'НА 100 Г',
                              style: _Type.overline(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _macroSpectrum(product),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _spectrumLegend('БЕЛКИ', _Zal.sage),
                          const SizedBox(width: 16),
                          _spectrumLegend('ЖИРЫ', _Zal.yellow),
                          const SizedBox(width: 16),
                          _spectrumLegend('УГЛЕВОДЫ', _Zal.rose),
                        ],
                      ),
                      const SizedBox(height: 17),
                      Container(height: 1, color: _Zal.line),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          _macroStat(
                            'Б',
                            product.protein,
                            _Zal.sage,
                          ),
                          _macroStat(
                            'Ж',
                            product.fat,
                            _Zal.yellow,
                          ),
                          _macroStat(
                            'У',
                            product.carbs,
                            _Zal.rose,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Grams input.
                _sectionLabel('КОЛИЧЕСТВО', '01 / PORTION'),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment:
                            CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                grams > 0
                                    ? grams.round().toString()
                                    : '—',
                                style: _Type.number(38),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'грамм',
                                style: _Type.body(13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Укажи вес порции',
                            style: _Type.body(11),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 112,
                      height: 49,
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _Zal.lime.withOpacity(0.42),
                        ),
                      ),
                      child: TextField(
                        controller: _gramsCtrl,
                        keyboardType:
                        const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        textAlign: TextAlign.center,
                        cursorColor: _Zal.lime,
                        style: _Type.number(18),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: '100',
                          hintStyle: _Type.number(
                            18,
                            color: _Zal.muted,
                          ),
                          suffixText: 'г',
                          suffixStyle: _Type.body(12),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final value in const [
                      50,
                      100,
                      150,
                      200,
                      250,
                    ])
                      _gramPreset(
                        '$value',
                        grams.round() == value,
                            () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _gramsCtrl.text = '$value';
                          });
                        },
                      ),
                    _gramPreset(
                      'Своё',
                      !const [50, 100, 150, 200, 250]
                          .contains(grams.round()),
                          () {
                        FocusScope.of(context).requestFocus(
                          FocusNode(),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 19),

                // Live macros.
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ТВОЯ ПОРЦИЯ',
                        style: _Type.overline(
                          color: _Zal.lime,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _liveStat(
                            'ККАЛ',
                            liveMacros.calories.round().toString(),
                            _Zal.lime,
                          ),
                          _liveStat(
                            'БЕЛКИ',
                            liveMacros.protein.toStringAsFixed(1),
                            _Zal.sage,
                          ),
                          _liveStat(
                            'ЖИРЫ',
                            liveMacros.fat.toStringAsFixed(1),
                            _Zal.yellow,
                          ),
                          _liveStat(
                            'УГЛЕВ.',
                            liveMacros.carbs.toStringAsFixed(1),
                            _Zal.rose,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Meal selector.
                _sectionLabel('ПРИЁМ ПИЩИ', '02 / MEAL'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 47,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: MealType.values.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final meal = MealType.values[index];
                      final selected = meal == _meal;

                      return _Tap(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _meal = meal);
                        },
                        child: AnimatedContainer(
                          duration: _dur(160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? _Zal.lime.withOpacity(0.11)
                                : _Zal.paper,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: selected
                                  ? _Zal.lime.withOpacity(0.45)
                                  : _Zal.line,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${meal.emoji} ${meal.displayName}',
                              style: GoogleFonts.inter(
                                color: selected
                                    ? _Zal.lime
                                    : _Zal.muted,
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (knowledge != null) ...[
                  const SizedBox(height: 17),
                  _Tap(
                    onTap: () => showProductKnowledgeSheet(
                      context,
                      product: product,
                      knowledge: knowledge,
                      nutrition: widget.provider,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _Zal.sageSoft,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: _Zal.sage.withOpacity(0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.spa_outlined,
                            color: _Zal.sage,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Знания о продукте',
                                  style: GoogleFonts.inter(
                                    color: _Zal.sage,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Витамины · польза · противопоказания',
                                  style: _Type.body(10),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_outward_rounded,
                            color: _Zal.sage,
                            size: 17,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: _Tap(
                    onTap: canAdd ? _add : null,
                    child: Opacity(
                      opacity: canAdd ? 1 : 0.4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _Zal.lime,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            canAdd
                                ? 'ДОБАВИТЬ В ДНЕВНИК  ·  ${grams.round()} Г'
                                : 'УКАЖИ КОЛИЧЕСТВО',
                            style: GoogleFonts.inter(
                              color: _Zal.canvas,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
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
    );
  }

  Widget _macroSpectrum(FoodProduct product) {
    final total = product.protein + product.fat + product.carbs;
    final safeTotal = total <= 0 ? 1.0 : total;

    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            Expanded(
              flex: ((product.protein / safeTotal) * 1000)
                  .round()
                  .clamp(1, 1000),
              child: Container(color: _Zal.sage),
            ),
            Expanded(
              flex: ((product.fat / safeTotal) * 1000)
                  .round()
                  .clamp(1, 1000),
              child: Container(color: _Zal.yellow),
            ),
            Expanded(
              flex: ((product.carbs / safeTotal) * 1000)
                  .round()
                  .clamp(1, 1000),
              child: Container(color: _Zal.rose),
            ),
          ],
        ),
      ),
    );
  }

  Widget _spectrumLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: _Type.overline()),
      ],
    );
  }

  Widget _macroStat(String label, double value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value.toStringAsFixed(1),
            style: _Type.number(19, color: color),
          ),
          const SizedBox(height: 3),
          Text(
            '$label · Г',
            style: _Type.overline(),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String title, String index) {
    return Row(
      children: [
        Text(
          title,
          style: _Type.overline(color: _Zal.ink),
        ),
        const Spacer(),
        Text(index, style: _Type.overline()),
      ],
    );
  }

  Widget _gramPreset(
      String label,
      bool selected,
      VoidCallback onTap,
      ) {
    return _Tap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: _dur(150),
        height: 39,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected
              ? _Zal.lime.withOpacity(0.12)
              : _Zal.paper,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected
                ? _Zal.lime.withOpacity(0.4)
                : _Zal.line,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: selected ? _Zal.lime : _Zal.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _liveStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: _dur(180),
            child: Text(
              value,
              key: ValueKey(value),
              style: _Type.number(16, color: color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: _Type.overline().copyWith(fontSize: 8),
          ),
        ],
      ),
    );
  }

  Widget _grabber() => Container(
    width: 37,
    height: 4,
    decoration: BoxDecoration(
      color: _Zal.line,
      borderRadius: BorderRadius.circular(4),
    ),
  );

  String _catName(String category) {
    const names = {
      'meat': 'Мясо',
      'fish': 'Рыба',
      'dairy': 'Молочное',
      'grains': 'Крупы',
      'vegetables': 'Овощи',
      'fruits': 'Фрукты',
      'nuts': 'Орехи',
      'seeds': 'Семена',
      'legumes': 'Бобовые',
      'oils': 'Масла',
      'sweets': 'Сладкое',
      'drinks': 'Напитки',
      'bakery': 'Выпечка',
      'fastfood': 'Фастфуд',
      'supplements': 'Добавки',
      'sauces': 'Соусы',
      'other': 'Другое',
    };
    return names[category] ?? category;
  }
}

// ═══════════════════════════════════════════════════════════════════
// CUSTOM PRODUCT — CREATE YOUR OWN PRODUCT
// ═══════════════════════════════════════════════════════════════════

class _CustomProductSheet extends StatefulWidget {
  final NutritionProvider provider;
  final bool reduceMotion;

  const _CustomProductSheet({
    required this.provider,
    required this.reduceMotion,
  });

  @override
  State<_CustomProductSheet> createState() =>
      _CustomProductSheetState();
}

class _CustomProductSheetState
    extends State<_CustomProductSheet> {
  final _nameCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  final _proCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _carbCtrl = TextEditingController();

  String _category = 'other';
  String? _nameError;
  String? _calError;
  bool _saving = false;

  static const _categories = [
    'meat',
    'fish',
    'dairy',
    'grains',
    'vegetables',
    'fruits',
    'nuts',
    'other',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _calCtrl.dispose();
    _proCtrl.dispose();
    _fatCtrl.dispose();
    _carbCtrl.dispose();
    super.dispose();
  }

  Duration _dur(int ms) => widget.reduceMotion
      ? Duration.zero
      : Duration(milliseconds: ms);

  double _num(TextEditingController controller) {
    return double.tryParse(
      controller.text.replaceAll(',', '.'),
    ) ??
        0;
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final calories = _num(_calCtrl);

    final nameError =
    name.isEmpty ? 'Введите название продукта' : null;
    final caloriesError =
    calories <= 0 ? 'Укажите калорийность' : null;

    if (nameError != null || caloriesError != null) {
      HapticFeedback.lightImpact();
      setState(() {
        _nameError = nameError;
        _calError = caloriesError;
      });
      return;
    }

    setState(() => _saving = true);
    HapticFeedback.mediumImpact();

    try {
      await widget.provider.addCustomProduct(
        name: name,
        category: _category,
        calories: calories,
        protein: _num(_proCtrl),
        fat: _num(_fatCtrl),
        carbs: _num(_carbCtrl),
      );

      if (!mounted) return;
      Navigator.pop(context, name);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final calories = _num(_calCtrl);
    final protein = _num(_proCtrl);
    final fat = _num(_fatCtrl);
    final carbs = _num(_carbCtrl);

    final canCreate =
        _nameCtrl.text.trim().isNotEmpty && calories > 0;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.94,
        ),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(27),
          ),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _grabber()),
                const SizedBox(height: 23),

                Text(
                  'YOUR OWN PRODUCT',
                  style: _Type.overline(color: _Zal.lime),
                ),
                const SizedBox(height: 7),
                Text(
                  'Добавить в каталог.',
                  style: _Type.display(28),
                ),
                const SizedBox(height: 7),
                Text(
                  'Создай собственную запись с точными значениями.',
                  style: _Type.body(12),
                ),

                const SizedBox(height: 25),

                _fieldLabel('НАЗВАНИЕ'),
                const SizedBox(height: 8),
                _textField(
                  controller: _nameCtrl,
                  hint: 'Например, домашняя гранола',
                  error: _nameError,
                  keyboard: TextInputType.text,
                  onChanged: (_) {
                    setState(() => _nameError = null);
                  },
                ),
                if (_nameError != null)
                  _errorText(_nameError!),

                const SizedBox(height: 22),

                _fieldLabel('КАТЕГОРИЯ'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in _categories)
                      _categoryChoice(category),
                  ],
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    _fieldLabel('ПИЩЕВАЯ ЦЕННОСТЬ'),
                    const Spacer(),
                    Text(
                      'НА 100 Г',
                      style: _Type.overline(color: _Zal.lime),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _macroInput(
                        'КАЛОРИИ',
                        'ккал',
                        _Zal.lime,
                        _calCtrl,
                        error: _calError,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _macroInput(
                        'БЕЛКИ',
                        'г',
                        _Zal.sage,
                        _proCtrl,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _macroInput(
                        'ЖИРЫ',
                        'г',
                        _Zal.yellow,
                        _fatCtrl,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _macroInput(
                        'УГЛЕВОДЫ',
                        'г',
                        _Zal.rose,
                        _carbCtrl,
                      ),
                    ),
                  ],
                ),

                if (_calError != null)
                  _errorText(_calError!),

                const SizedBox(height: 18),

                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ПРЕДПРОСМОТР',
                        style: _Type.overline(color: _Zal.lime),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _previewValue(
                            '${calories.round()}',
                            'ККАЛ',
                            _Zal.lime,
                          ),
                          _previewValue(
                            protein.toStringAsFixed(1),
                            'БЕЛКИ',
                            _Zal.sage,
                          ),
                          _previewValue(
                            fat.toStringAsFixed(1),
                            'ЖИРЫ',
                            _Zal.yellow,
                          ),
                          _previewValue(
                            carbs.toStringAsFixed(1),
                            'УГЛЕВ.',
                            _Zal.rose,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: _Tap(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: _Zal.paper,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _Zal.line),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Отмена',
                            style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _Tap(
                        onTap: canCreate && !_saving ? _save : null,
                        child: Opacity(
                          opacity:
                          canCreate && !_saving ? 1 : 0.45,
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: _Zal.lime,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: _saving
                                ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _Zal.canvas,
                              ),
                            )
                                : Text(
                              'СОЗДАТЬ ПРОДУКТ',
                              style: GoogleFonts.inter(
                                color: _Zal.canvas,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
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
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: _Type.overline(color: _Zal.muted),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required TextInputType keyboard,
    String? error,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: error != null ? _Zal.rose : _Zal.line,
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        onChanged: onChanged,
        cursorColor: _Zal.lime,
        style: GoogleFonts.inter(
          color: _Zal.ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: _Type.body(12),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }

  Widget _macroInput(
      String label,
      String unit,
      Color color,
      TextEditingController controller, {
        String? error,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _Type.overline()),
        const SizedBox(height: 7),
        Container(
          height: 51,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: error != null ? _Zal.rose : _Zal.line,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  cursorColor: color,
                  style: _Type.number(15),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle: _Type.number(
                      15,
                      color: _Zal.muted,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              Text(
                unit,
                style: _Type.body(10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryChoice(String category) {
    final selected = _category == category;

    return _Tap(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _category = category);
      },
      child: AnimatedContainer(
        duration: _dur(150),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? _Zal.lime.withOpacity(0.1)
              : _Zal.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? _Zal.lime.withOpacity(0.4)
                : _Zal.line,
          ),
        ),
        child: Text(
          _catName(category),
          style: GoogleFonts.inter(
            color: selected ? _Zal.lime : _Zal.muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _previewValue(
      String value,
      String label,
      Color color,
      ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: _Type.number(17, color: color),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: _Type.overline().copyWith(fontSize: 8),
          ),
        ],
      ),
    );
  }

  Widget _errorText(String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 5, left: 2),
      child: Text(
        value,
        style: GoogleFonts.inter(
          color: _Zal.rose,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _grabber() => Container(
    width: 37,
    height: 4,
    decoration: BoxDecoration(
      color: _Zal.line,
      borderRadius: BorderRadius.circular(4),
    ),
  );

  String _catName(String category) {
    const names = {
      'meat': 'Мясо',
      'fish': 'Рыба',
      'dairy': 'Молочное',
      'grains': 'Крупы',
      'vegetables': 'Овощи',
      'fruits': 'Фрукты',
      'nuts': 'Орехи',
      'other': 'Другое',
    };
    return names[category] ?? category;
  }
}

// ═══════════════════════════════════════════════════════════════════
// SHIMMER
// ═══════════════════════════════════════════════════════════════════

class _ShimmerBox extends StatefulWidget {
  final double height;

  const _ShimmerBox({this.height = 85});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
  AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          final x = _controller.value * 2 - 1;

          return Container(
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(17),
              gradient: LinearGradient(
                begin: Alignment(x - 0.6, 0),
                end: Alignment(x + 0.6, 0),
                colors: const [
                  _Zal.paper,
                  _Zal.paper2,
                  _Zal.paper,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRESS / TAP FEEDBACK
// ═══════════════════════════════════════════════════════════════════

class _Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _Tap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final interactive =
        widget.onTap != null || widget.onLongPress != null;

    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
      interactive ? (_) => _setPressed(true) : null,
      onTapUp:
      interactive ? (_) => _setPressed(false) : null,
      onTapCancel:
      interactive ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: widget.child,
    );

    if (!interactive ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
      return child;
    }

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: child,
    );
  }
}

Widget _grabber() => Container(
  width: 37,
  height: 4,
  decoration: BoxDecoration(
    color: _Zal.line,
    borderRadius: BorderRadius.circular(4),
  ),
);

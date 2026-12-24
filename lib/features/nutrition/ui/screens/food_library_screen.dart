
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/theme/zal_theme.dart';
import 'package:zal_life/theme/zal_theme_switch.dart';

import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';
import 'food_search_screen.dart';
import 'recipe_editor_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE — FOOD JOURNAL × NEO MARKET
// Premium Editorial Dark / Food Atlas
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  // Единая палитра приложения. Значения обновляются ZalThemeProvider.
  static Color get canvas => Zal.canvas;
  static Color get surface => Zal.paper;
  static Color get surface2 => Zal.paperAlt;
  static Color get surface3 => Zal.paperSoft;

  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get faint => Zal.muted.withOpacity(0.62);
  static Color get line => Zal.line;

  static Color get lime => Zal.lime;
  static Color get limeSoft => Zal.sageSoft;
  static Color get orange => Zal.peach;
  static Color get orangeSoft => Zal.peachSoft;
  static Color get green => Zal.sage;
  static Color get blue => Zal.blue;
  static Color get yellow => Zal.yellow;
  static Color get rose => Zal.rose;
}

class _Type {
  static TextStyle get display => GoogleFonts.manrope(
    color: _Zal.ink,
    fontSize: 32,
    height: 1.05,
    letterSpacing: -1.5,
    fontWeight: FontWeight.w800,
  );

  static TextStyle get title => GoogleFonts.manrope(
    color: _Zal.ink,
    fontSize: 22,
    height: 1.1,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w800,
  );

  static TextStyle get heading => GoogleFonts.manrope(
    color: _Zal.ink,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
  );

  static TextStyle get body => GoogleFonts.inter(
    color: _Zal.ink,
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w500,
  );

  static TextStyle get muted => GoogleFonts.inter(
    color: _Zal.muted,
    fontSize: 12,
    height: 1.4,
  );

  static TextStyle get label => GoogleFonts.inter(
    color: _Zal.muted,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.3,
  );

  static TextStyle get number => GoogleFonts.manrope(
    color: _Zal.ink,
    fontWeight: FontWeight.w800,
    fontFeatures: const [ui.FontFeature.tabularFigures()],
  );
}

enum RecipeSortMode {
  name,
  caloriesDesc,
  caloriesAsc,
  proteinDesc,
  recent,
}

// ═══════════════════════════════════════════════════════════════════
// MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════

class FoodLibraryScreen extends StatefulWidget {
  final int initialTab;
  final bool isDark;

  const FoodLibraryScreen({
    super.key,
    this.initialTab = 0,
    this.isDark = true,
  });

  @override
  State<FoodLibraryScreen> createState() => _FoodLibraryScreenState();
}

class _FoodLibraryScreenState extends State<FoodLibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();

    _tab = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );

    _tab.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tab.indexIsChanging && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tab.removeListener(_onTabChanged);
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();

    return Scaffold(
      backgroundColor: Zal.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(),
            _tabs(),
            Expanded(
              child: TabBarView(
                controller: _tab,
                physics: const BouncingScrollPhysics(),
                children: const [
                  FoodSearchContent(),
                  _RecipeLibraryTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 3, 18, 0),
      child: SizedBox(
        height: 45,
        child: Row(
          children: [
            _Press(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: Zal.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: Zal.line),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 17,
                  color: Zal.ink,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ZAL LIFE  /  NUTRITION',
                    style: _Type.label.copyWith(
                      fontSize: 8,
                      letterSpacing: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Food library',
                    style: GoogleFonts.manrope(
                      color: Zal.ink,
                      fontSize: 17,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            const ZalThemeToggle(size: 37),
          ],
        ),
      ),
    );
  }

  Widget _tabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 5),
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _Zal.line),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth / 2;

            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  left: _tab.index == 0 ? 0 : width,
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _Zal.surface3,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _Zal.line),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _tabButton(
                      'Продукты',
                      '01',
                      0,
                      Icons.eco_outlined,
                    ),
                    _tabButton(
                      'Мои блюда',
                      '02',
                      1,
                      Icons.restaurant_outlined,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tabButton(
      String title,
      String index,
      int tabIndex,
      IconData icon,
      ) {
    final selected = _tab.index == tabIndex;

    return Expanded(
      child: _Press(
        onTap: () {
          HapticFeedback.selectionClick();
          _tab.animateTo(tabIndex);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? _Zal.lime : _Zal.faint,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                color: selected ? _Zal.ink : _Zal.muted,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              index,
              style: _Type.number.copyWith(
                color: selected ? _Zal.lime : _Zal.faint,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// RECIPE LIBRARY
// ═══════════════════════════════════════════════════════════════════

class _RecipeLibraryTab extends StatefulWidget {
  const _RecipeLibraryTab();

  @override
  State<_RecipeLibraryTab> createState() => _RecipeLibraryTabState();
}

class _RecipeLibraryTabState extends State<_RecipeLibraryTab> {
  final TextEditingController _searchCtrl = TextEditingController();

  String _query = '';
  RecipeSortMode _sort = RecipeSortMode.recent;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  ({double cal, double pro, double fat, double carb}) _macros(
      NutritionProvider provider,
      MealTemplate template,
      ) {
    if (template.calories > 0 || template.protein > 0) {
      return (
      cal: template.calories,
      pro: template.protein,
      fat: template.fat,
      carb: template.carbs,
      );
    }

    double cal = 0;
    double pro = 0;
    double fat = 0;
    double carb = 0;

    for (final item in template.items) {
      final product = provider.products
          .where((x) => x.id == item.productId)
          .firstOrNull;

      if (product == null) continue;

      final macros = product.forGrams(item.grams);

      cal += macros.calories;
      pro += macros.protein;
      fat += macros.fat;
      carb += macros.carbs;
    }

    return (cal: cal, pro: pro, fat: fat, carb: carb);
  }

  List<MealTemplate> _filtered(NutritionProvider provider) {
    var list = List<MealTemplate>.from(provider.templates);

    if (_query.trim().isNotEmpty) {
      final query = _query.trim().toLowerCase();

      list = list.where((template) {
        return template.name.toLowerCase().contains(query) ||
            template.items.any(
                  (item) => item.name.toLowerCase().contains(query),
            );
      }).toList();
    }

    switch (_sort) {
      case RecipeSortMode.name:
        list.sort((a, b) => a.name.compareTo(b.name));
        break;

      case RecipeSortMode.caloriesDesc:
        list.sort(
              (a, b) => _macros(provider, b)
              .cal
              .compareTo(_macros(provider, a).cal),
        );
        break;

      case RecipeSortMode.caloriesAsc:
        list.sort(
              (a, b) => _macros(provider, a)
              .cal
              .compareTo(_macros(provider, b).cal),
        );
        break;

      case RecipeSortMode.proteinDesc:
        list.sort(
              (a, b) => _macros(provider, b)
              .pro
              .compareTo(_macros(provider, a).pro),
        );
        break;

      case RecipeSortMode.recent:
        list.sort(
              (a, b) => (b.createdAt ?? DateTime(2000))
              .compareTo(a.createdAt ?? DateTime(2000)),
        );
        break;
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final recipes = _filtered(provider);

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _journalIntro(recipes.length),
            ),
            SliverToBoxAdapter(
              child: _searchField(),
            ),
            SliverToBoxAdapter(
              child: _collectionHeader(recipes.length),
            ),
            if (recipes.isEmpty)
              SliverToBoxAdapter(
                child: _emptyState(),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 5, 16, 0),
                sliver: SliverGrid(
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 11,
                    mainAxisSpacing: 11,
                    childAspectRatio: 0.70,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      return _recipeCard(
                        provider,
                        recipes[index],
                        index,
                      );
                    },
                    childCount: recipes.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 116),
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _createBar(provider),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // INTRO
  // ─────────────────────────────────────────────────────────────────

  Widget _journalIntro(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(21, 21, 19, 19),
        decoration: BoxDecoration(
          color: _Zal.surface2,
          borderRadius: BorderRadius.circular(29),
          border: Border.all(color: _Zal.line),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -7,
              top: -15,
              child: Transform.rotate(
                angle: -0.18,
                child: Icon(
                  Icons.restaurant_rounded,
                  size: 116,
                  color: _Zal.lime.withOpacity(0.055),
                ),
              ),
            ),
            Column(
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
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'YOUR PERSONAL COOKBOOK',
                      style: _Type.label.copyWith(color: _Zal.lime),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Еда, которая\nработает на тебя.',
                  style: _Type.display.copyWith(fontSize: 29),
                ),
                const SizedBox(height: 10),
                Text(
                  'Собирай рецепты, сохраняй состав и следи за КБЖУ каждого блюда.',
                  style: _Type.muted.copyWith(
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      '$count',
                      style: _Type.number.copyWith(
                        color: _Zal.lime,
                        fontSize: 25,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _dishesWord(count).toUpperCase(),
                      style: _Type.label.copyWith(
                        color: _Zal.ink,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_outward_rounded,
                      color: _Zal.lime,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // SEARCH
  // ─────────────────────────────────────────────────────────────────

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      child: Container(
        height: 55,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: _Zal.lime,
              size: 20,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (value) => setState(() => _query = value),
                cursorColor: _Zal.lime,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Рецепт или ингредиент',
                  hintStyle: GoogleFonts.inter(
                    color: _Zal.faint,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              _Press(
                onTap: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: _Zal.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // COLLECTION HEADER
  // ─────────────────────────────────────────────────────────────────

  Widget _collectionHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 18, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('THE COLLECTION', style: _Type.label),
                const SizedBox(height: 5),
                Text(
                  'Мои рецепты',
                  style: _Type.title.copyWith(fontSize: 23),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count ${_dishesWord(count)} в коллекции',
                  style: _Type.muted.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          _Press(
            onTap: _showSortSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: _Zal.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: _Zal.lime,
                    size: 15,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _sortLabel(_sort),
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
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

  // ─────────────────────────────────────────────────────────────────
  // RECIPE CARD — TWO COLUMN GRID
  // ─────────────────────────────────────────────────────────────────

  Widget _recipeCard(
      NutritionProvider provider,
      MealTemplate template,
      int index,
      ) {
    final macros = _macros(provider, template);
    final portions = template.portions > 0 ? template.portions : 1;
    final perPortion = macros.cal / portions;

    final accents = [
      _Zal.lime,
      _Zal.orange,
      _Zal.green,
      _Zal.blue,
    ];

    final symbols = [
      '🍲',
      '🥗',
      '🍝',
      '🥑',
      '🥩',
      '🍳',
      '🥣',
      '🍓',
    ];

    final accent = accents[index % accents.length];
    final symbol = symbols[index % symbols.length];

    return _Press(
      onTap: () => _showRecipeDetail(template),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Artwork
            Expanded(
              flex: 10,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accent.withOpacity(0.13),
                  ),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -13,
                      top: -19,
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withOpacity(0.09),
                            width: 17,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.canvas.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'RECIPE',
                          style: _Type.label.copyWith(
                            color: accent,
                            fontSize: 8,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 11,
                      top: 11,
                      child: Container(
                        width: 27,
                        height: 27,
                        decoration: BoxDecoration(
                          color: _Zal.canvas.withOpacity(0.55),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_outward_rounded,
                          size: 13,
                          color: accent,
                        ),
                      ),
                    ),
                    Center(
                      child: Transform.rotate(
                        angle: -0.08,
                        child: Text(
                          symbol,
                          style: const TextStyle(fontSize: 48),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 13,
                      bottom: 11,
                      child: Text(
                        '#${(index + 1).toString().padLeft(2, '0')}',
                        style: _Type.number.copyWith(
                          color: accent.withOpacity(0.75),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 13,
                      bottom: 13,
                      child: Container(
                        width: 21,
                        height: 3,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Name and description
            Expanded(
              flex: 7,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 3, 12, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 14,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Expanded(
                      child: Text(
                        (template.description ?? '').isNotEmpty
                            ? template.description!
                            : '${template.items.length} ингредиентов в составе',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _Type.muted.copyWith(
                          fontSize: 9,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Calories and protein
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 1,
                    color: _Zal.line,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${perPortion.round()}',
                              maxLines: 1,
                              style: _Type.number.copyWith(
                                color: accent,
                                fontSize: 21,
                                letterSpacing: -0.8,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ККАЛ / ПОРЦИЯ',
                              maxLines: 1,
                              style: _Type.label.copyWith(
                                fontSize: 7,
                                letterSpacing: 0.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 29,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: _Zal.line,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${macros.pro.round()} г',
                              maxLines: 1,
                              style: _Type.number.copyWith(
                                color: _Zal.green,
                                fontSize: 16,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'БЕЛОК',
                              maxLines: 1,
                              style: _Type.label.copyWith(
                                fontSize: 7,
                                letterSpacing: 0.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _miniInfo(
                        Icons.restaurant_outlined,
                        '${template.items.length}',
                      ),
                      const SizedBox(width: 12),
                      if (template.totalTimeMin != null)
                        _miniInfo(
                          Icons.schedule_rounded,
                          '${template.totalTimeMin} мин',
                        ),
                      const Spacer(),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: accent.withOpacity(0.8),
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

  Widget _miniInfo(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 12,
          color: _Zal.faint,
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // EMPTY STATE
  // ─────────────────────────────────────────────────────────────────

  Widget _emptyState() {
    final hasQuery = _query.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 55, 28, 30),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: _Zal.limeSoft,
              shape: BoxShape.circle,
              border: Border.all(
                color: _Zal.lime.withOpacity(0.18),
              ),
            ),
            child: Icon(
              hasQuery
                  ? Icons.search_off_rounded
                  : Icons.menu_book_rounded,
              color: _Zal.lime,
              size: 30,
            ),
          ),
          const SizedBox(height: 19),
          Text(
            hasQuery ? 'Ничего не найдено' : 'Твоя книга пока пуста',
            textAlign: TextAlign.center,
            style: _Type.title.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            hasQuery
                ? 'Попробуй изменить запрос или название ингредиента'
                : 'Добавь первое блюдо — сохрани состав, калорийность и способ приготовления',
            textAlign: TextAlign.center,
            style: _Type.muted.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // CREATE BUTTON
  // ─────────────────────────────────────────────────────────────────

  Widget _createBar(NutritionProvider provider) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          decoration: BoxDecoration(
            color: _Zal.canvas.withOpacity(0.94),
            border: Border(
              top: BorderSide(color: _Zal.line),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 56,
              child: _Press(
                onTap: () {
                  HapticFeedback.mediumImpact();

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: provider,
                        child: const RecipeEditorScreen(),
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _Zal.lime,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: _Zal.canvas,
                        size: 21,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'НОВЫЙ РЕЦЕПТ',
                        style: GoogleFonts.inter(
                          color: _Zal.canvas,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: _Zal.canvas,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // SORT
  // ─────────────────────────────────────────────────────────────────

  String _sortLabel(RecipeSortMode mode) {
    switch (mode) {
      case RecipeSortMode.name:
        return 'По названию';
      case RecipeSortMode.caloriesDesc:
        return 'Калории ↓';
      case RecipeSortMode.caloriesAsc:
        return 'Калории ↑';
      case RecipeSortMode.proteinDesc:
        return 'Белок ↓';
      case RecipeSortMode.recent:
        return 'Недавние';
    }
  }

  void _showSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
          decoration: BoxDecoration(
            color: _Zal.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(29),
            ),
            border: Border(
              top: BorderSide(color: _Zal.line),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _Zal.faint,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 21),
                Text('Сортировка', style: _Type.title),
                const SizedBox(height: 5),
                Text(
                  'Выбери порядок отображения рецептов',
                  style: _Type.muted,
                ),
                const SizedBox(height: 14),
                ...RecipeSortMode.values.map((mode) {
                  final selected = mode == _sort;

                  return _Press(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() => _sort = mode);
                    },
                    child: Container(
                      height: 49,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      margin: const EdgeInsets.only(bottom: 5),
                      decoration: BoxDecoration(
                        color: selected
                            ? _Zal.limeSoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selected ? _Zal.lime : _Zal.faint,
                            size: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _sortLabel(mode),
                              style: GoogleFonts.inter(
                                color: selected ? _Zal.lime : _Zal.ink,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_rounded,
                              color: _Zal.lime,
                              size: 17,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRecipeDetail(MealTemplate template) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _RecipeDetailSheet(template: template),
    );
  }

  String _dishesWord(int count) {
    if (count == 1) return 'блюдо';
    if (count >= 2 && count <= 4) return 'блюда';
    return 'блюд';
  }
}

// ═══════════════════════════════════════════════════════════════════
// RECIPE DETAIL
// ═══════════════════════════════════════════════════════════════════

class _RecipeDetailSheet extends StatelessWidget {
  final MealTemplate template;

  const _RecipeDetailSheet({required this.template});

  ({double cal, double pro, double fat, double carb}) _macros(
      NutritionProvider provider,
      ) {
    if (template.calories > 0 || template.protein > 0) {
      return (
      cal: template.calories,
      pro: template.protein,
      fat: template.fat,
      carb: template.carbs,
      );
    }

    double cal = 0;
    double pro = 0;
    double fat = 0;
    double carb = 0;

    for (final item in template.items) {
      final product = provider.products
          .where((x) => x.id == item.productId)
          .firstOrNull;

      if (product == null) continue;

      final macros = product.forGrams(item.grams);

      cal += macros.calories;
      pro += macros.protein;
      fat += macros.fat;
      carb += macros.carbs;
    }

    return (cal: cal, pro: pro, fat: fat, carb: carb);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final macros = _macros(provider);
    final portions = template.portions > 0 ? template.portions : 1;
    final perPortion = macros.cal / portions;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(30),
            ),
            border: Border(
              top: BorderSide(color: _Zal.line),
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 37,
                height: 4,
                decoration: BoxDecoration(
                  color: _Zal.faint,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 25),
                  children: [
                    _detailHeader(context),
                    if ((template.description ?? '').isNotEmpty) ...[
                      const SizedBox(height: 17),
                      Text(
                        template.description!,
                        style: _Type.body.copyWith(
                          color: _Zal.muted,
                          height: 1.65,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _detailHero(perPortion),
                    const SizedBox(height: 24),
                    _sectionTitle(
                      'NUTRITION FACTS',
                      'КБЖУ на всё блюдо',
                    ),
                    const SizedBox(height: 11),
                    _macroPanel(macros),
                    if (template.tags.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _sectionTitle(
                        'FOOD PROFILE',
                        'Категории',
                      ),
                      const SizedBox(height: 11),
                      _tags(),
                    ],
                    const SizedBox(height: 25),
                    _sectionTitle(
                      'INGREDIENTS',
                      'Состав блюда',
                      trailing: '${template.items.length} позиций',
                    ),
                    const SizedBox(height: 12),
                    ..._ingredients(provider),
                    if (template.steps.isNotEmpty) ...[
                      const SizedBox(height: 25),
                      _sectionTitle(
                        'COOKING PROCESS',
                        'Приготовление',
                        trailing: '${template.steps.length} шагов',
                      ),
                      const SizedBox(height: 12),
                      ..._steps(),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              _editBar(context, provider),
            ],
          ),
        );
      },
    );
  }

  Widget _detailHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: _Zal.limeSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _Zal.lime.withOpacity(0.18),
            ),
          ),
          child: const Center(
            child: Text('🍲', style: TextStyle(fontSize: 27)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR RECIPE',
                style: _Type.label.copyWith(color: _Zal.lime),
              ),
              const SizedBox(height: 5),
              Text(
                template.name,
                style: _Type.title.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text(
                    template.difficulty.emoji,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    template.difficulty.displayName,
                    style: _Type.muted.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _Press(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: _Zal.surface,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: Icon(
              Icons.close_rounded,
              color: _Zal.muted,
              size: 17,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailHero(double perPortion) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _Zal.surface2,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ENERGY PER SERVING', style: _Type.label),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${perPortion.round()}',
                style: _Type.number.copyWith(
                  color: _Zal.lime,
                  fontSize: 42,
                  height: 1,
                  letterSpacing: -2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5, left: 8),
                child: Text(
                  'ККАЛ',
                  style: TextStyle(
                    color: _Zal.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(height: 1, color: _Zal.line),
          const SizedBox(height: 14),
          Row(
            children: [
              _heroMeta(
                Icons.restaurant_outlined,
                '${template.portions} порц.',
              ),
              const SizedBox(width: 17),
              if (template.totalTimeMin != null)
                _heroMeta(
                  Icons.schedule_rounded,
                  '${template.totalTimeMin} мин',
                ),
              const Spacer(),
              _heroMeta(
                Icons.scale_outlined,
                '${template.totalGrams.round()} г',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMeta(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _Zal.muted),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(
      String overline,
      String title, {
        String? trailing,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(overline, style: _Type.label),
              const SizedBox(height: 4),
              Text(title, style: _Type.heading),
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: _Type.muted.copyWith(fontSize: 10),
          ),
      ],
    );
  }

  Widget _macroPanel(
      ({double cal, double pro, double fat, double carb}) macros,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 10,
      ),
      decoration: BoxDecoration(
        color: _Zal.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          _macroItem('${macros.cal.round()}', 'ККАЛ', _Zal.orange),
          _macroItem(macros.pro.toStringAsFixed(1), 'БЕЛКИ', _Zal.green),
          _macroItem(macros.fat.toStringAsFixed(1), 'ЖИРЫ', _Zal.yellow),
          _macroItem(macros.carb.toStringAsFixed(1), 'УГЛЕВ.', _Zal.blue),
        ],
      ),
    );
  }

  Widget _macroItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: _Type.number.copyWith(
              color: color,
              fontSize: 17,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: _Type.label.copyWith(
              fontSize: 8,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tags() {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: template.tags.map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: _Zal.surface2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                RecipeTags.emoji(tag),
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 6),
              Text(
                RecipeTags.label(tag),
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  List<Widget> _ingredients(NutritionProvider provider) {
    return template.items.map((item) {
      final product = provider.products
          .where((x) => x.id == item.productId)
          .firstOrNull;

      final ingredientMacros = product?.forGrams(item.grams);

      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: _Zal.surface2,
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Text(
                product?.categoryEmoji ?? '🍽️',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.grams.round()} г',
                    style: _Type.muted.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
            Text(
              '${ingredientMacros?.calories.round() ?? 0}',
              style: _Type.number.copyWith(
                color: _Zal.orange,
                fontSize: 15,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'ккал',
              style: _Type.muted.copyWith(fontSize: 9),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _steps() {
    return template.steps.map((step) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: _Zal.limeSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text(
                '${step.order}',
                style: _Type.number.copyWith(
                  color: _Zal.lime,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  step.text,
                  style: _Type.body.copyWith(
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ),
            if (step.timerSec != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _Zal.surface2,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 12,
                      color: _Zal.lime,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _fmtTimer(step.timerSec!),
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  Widget _editBar(
      BuildContext context,
      NutritionProvider provider,
      ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 15),
      decoration: BoxDecoration(
        color: _Zal.canvas,
        border: Border(
          top: BorderSide(color: _Zal.line),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 54,
          width: double.infinity,
          child: _Press(
            onTap: () {
              Navigator.pop(context);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: provider,
                    child: RecipeEditorScreen(existing: template),
                  ),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: _Zal.lime,
                borderRadius: BorderRadius.circular(19),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.edit_rounded,
                    size: 17,
                    color: _Zal.canvas,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    'РЕДАКТИРОВАТЬ РЕЦЕПТ',
                    style: GoogleFonts.inter(
                      color: _Zal.canvas,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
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

  String _fmtTimer(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;

    if (minutes == 0) return '${remaining}с';

    return remaining == 0
        ? '${minutes}м'
        : '${minutes}м ${remaining}с';
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRESS INTERACTION
// ═══════════════════════════════════════════════════════════════════

class _Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Press({
    required this.child,
    this.onTap,
  });

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) {
      setState(() => _down = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;

    final content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive ? (_) => _setDown(true) : null,
      onTapUp: interactive ? (_) => _setDown(false) : null,
      onTapCancel: interactive ? () => _setDown(false) : null,
      onTap: interactive
          ? () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      }
          : null,
      child: widget.child,
    );

    if (!interactive) return content;

    return AnimatedScale(
      scale: _down ? 0.975 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: content,
    );
  }
}


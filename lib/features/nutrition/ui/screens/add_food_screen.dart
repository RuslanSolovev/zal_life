
// features/nutrition/ui/screens/add_food_screen.dart
//
// ZAL LIFE — NUTRITION STUDIO 2026
// Premium Editorial Dark × Food Journal
//
// REDESIGN:
// • Products: 3-column rounded grid.
// • Recipes: 2-column rounded grid.
// • Selected item editor is displayed separately below the grid.
// • Compact editorial cards with clear macro hierarchy.
// • Expandable Search + Filter.
// • Categories are visible only when Filter is expanded.
// • Existing provider, diary, recipe and nutrition logic preserved.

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
import 'recipe_editor_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// DESIGN SYSTEM
// ═══════════════════════════════════════════════════════════════════

class _Z {
  static const bg = Color(0xFF090C0B);
  static const surface = Color(0xFF121815);
  static const surface2 = Color(0xFF19211C);
  static const surface3 = Color(0xFF222C25);
  static const line = Color(0xFF29352D);

  static const white = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89958D);
  static const faint = Color(0xFF59655D);

  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);

  static const peach = Color(0xFFFFB17A);
  static const peachBg = Color(0xFF2A2019);

  static const blue = Color(0xFF91B9FF);
  static const blueBg = Color(0xFF192334);

  static const green = Color(0xFF8CD9B4);
  static const greenBg = Color(0xFF19271F);

  static const yellow = Color(0xFFF0D477);
  static const rose = Color(0xFFFF8F9B);
  static const roseBg = Color(0xFF2A1D21);
}

class _Style {
  static TextStyle display(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.5,
    height: 0.99,
    color: _Z.white,
  );

  static TextStyle heading(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.65,
    color: _Z.white,
  );

  static TextStyle body(double size) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: _Z.muted,
  );

  static TextStyle label(double size) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.15,
    color: _Z.muted,
  );

  static TextStyle number(double size, {Color color = _Z.white}) =>
      GoogleFonts.manrope(
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.55,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
        color: color,
      );
}

const _categories = <String>[
  'meat',
  'fish',
  'dairy',
  'grains',
  'vegetables',
  'fruits',
  'nuts',
  'legumes',
  'drinks',
];

String _categoryName(String value) {
  const names = {
    'meat': 'Мясо',
    'fish': 'Рыба',
    'dairy': 'Молочное',
    'grains': 'Крупы',
    'vegetables': 'Овощи',
    'fruits': 'Фрукты',
    'nuts': 'Орехи',
    'legumes': 'Бобовые',
    'drinks': 'Напитки',
  };
  return names[value] ?? value;
}

enum _Kind { product, recipe }

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class AddFoodScreen extends StatefulWidget {
  final bool isDark;
  final DateTime date;
  final MealType? initialMeal;
  final FoodProduct? preselectedProduct;
  final NutritionProvider nutritionProvider;

  const AddFoodScreen({
    super.key,
    this.isDark = true,
    required this.date,
    required this.nutritionProvider,
    this.initialMeal,
    this.preselectedProduct,
  });

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  final _gramsCtrl = TextEditingController(text: '100');
  final _gramsFocus = FocusNode();
  final _scrollCtrl = ScrollController();

  Timer? _debounce;

  String _rawQuery = '';
  String _query = '';

  int _segment = 0;
  String? _category;

  FoodProduct? _selectedProduct;
  MealTemplate? _selectedRecipe;

  late MealType _meal;

  final Set<int> _checkedIngredients = {};
  final Map<String, double> _lastGrams = {};

  double _portion = 1;

  bool _reduceMotion = false;
  bool _searchExpanded = false;
  bool _filterExpanded = false;

  Duration _duration(int ms) => _reduceMotion
      ? Duration.zero
      : Duration(milliseconds: ms);

  @override
  void initState() {
    super.initState();

    _meal = widget.initialMeal ?? MealType.suggestForNow();

    final initial = widget.preselectedProduct;
    if (initial != null) {
      _selectedProduct = initial;
      _searchCtrl.text = initial.name;
      _rawQuery = initial.name;
      _query = initial.name;
      _searchExpanded = true;
    }

    _searchFocus.addListener(() {
      if (mounted) setState(() {});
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
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _gramsCtrl.dispose();
    _gramsFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH / FILTERS
  // ═══════════════════════════════════════════════════════════════

  void _onSearch(String value) {
    setState(() => _rawQuery = value);

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      setState(() => _query = value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchCtrl.clear();

    setState(() {
      _rawQuery = '';
      _query = '';
      _selectedProduct = null;
      _selectedRecipe = null;
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _searchCtrl.clear();

    setState(() {
      _rawQuery = '';
      _query = '';
      _category = null;
      _selectedProduct = null;
      _selectedRecipe = null;
      _filterExpanded = false;
    });
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();

    setState(() {
      _searchExpanded = !_searchExpanded;

      if (!_searchExpanded) {
        _searchFocus.unfocus();
        if (_rawQuery.isEmpty) _searchCtrl.clear();
      }
    });
  }

  void _toggleFilter() {
    HapticFeedback.selectionClick();
    setState(() => _filterExpanded = !_filterExpanded);
  }

  void _setSegment(int value) {
    if (_segment == value) return;

    HapticFeedback.selectionClick();
    _debounce?.cancel();

    setState(() {
      _segment = value;
      _selectedProduct = null;
      _selectedRecipe = null;
      _category = null;
      _rawQuery = '';
      _query = '';
      _searchCtrl.clear();
      _searchExpanded = false;
      _filterExpanded = false;
      _searchFocus.unfocus();
    });

    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: _duration(300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _setCategory(String? value) {
    HapticFeedback.selectionClick();

    setState(() {
      _category = value == _category ? null : value;
      _selectedProduct = null;
      _selectedRecipe = null;
    });
  }

  void _selectProduct(FoodProduct product) {
    HapticFeedback.selectionClick();

    setState(() {
      _selectedProduct = product;
      _selectedRecipe = null;
      _gramsCtrl.text =
          (_lastGrams[product.id] ?? 100).toStringAsFixed(0);
    });
  }

  void _selectRecipe(MealTemplate recipe) {
    HapticFeedback.selectionClick();

    setState(() {
      _selectedRecipe = recipe;
      _selectedProduct = null;
      _checkedIngredients
        ..clear()
        ..addAll(List.generate(recipe.items.length, (i) => i));
      _portion = 1;
    });
  }

  List<({ _Kind kind, FoodProduct? product, MealTemplate? recipe })>
  _results(NutritionProvider provider) {
    final result =
    <({ _Kind kind, FoodProduct? product, MealTemplate? recipe })>[];

    final q = _query.trim().toLowerCase();

    if (_segment == 0) {
      var products =
      q.isEmpty ? provider.products : provider.searchProducts(q);

      if (_category != null) {
        products =
            products.where((p) => p.category == _category).toList();
      }

      for (final product in products) {
        result.add((
        kind: _Kind.product,
        product: product,
        recipe: null,
        ));
      }
    } else {
      final recipes = provider.templates.where((recipe) {
        if (q.isEmpty) return true;
        if (recipe.name.toLowerCase().contains(q)) return true;

        return recipe.items.any(
              (item) => item.name.toLowerCase().contains(q),
        );
      });

      for (final recipe in recipes) {
        result.add((
        kind: _Kind.recipe,
        product: null,
        recipe: recipe,
        ));
      }
    }

    return result;
  }

  // ═══════════════════════════════════════════════════════════════
  // MEAL PICKER
  // ═══════════════════════════════════════════════════════════════

  Future<void> _pickMeal() async {
    final entries =
    widget.nutritionProvider.getEntriesForDate(widget.date);

    final totals = <MealType, double>{};

    for (final meal in MealType.values) {
      totals[meal] = entries
          .where((entry) => entry.mealType == meal)
          .fold(0.0, (sum, entry) => sum + entry.calories);
    }

    final selected = await showModalBottomSheet<MealType>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _MealPickerSheet(
        selected: _meal,
        totals: totals,
      ),
    );

    if (selected != null && mounted) {
      setState(() => _meal = selected);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // ADD TO DIARY
  // ═══════════════════════════════════════════════════════════════

  Future<void> _addProduct(
      FoodProduct product,
      double grams, {
        required bool close,
      }) async {
    if (grams <= 0) return;

    HapticFeedback.mediumImpact();

    await widget.nutritionProvider.addEntry(
      product: product,
      grams: grams,
      mealType: _meal,
      date: widget.date,
    );

    _lastGrams[product.id] = grams;

    if (!mounted) return;

    if (close) {
      Navigator.pop(context);
    } else {
      setState(() => _gramsCtrl.text = '100');
      _showSnack('${product.name} · ${grams.round()} г добавлен');
    }
  }

  Future<void> _addRecipe(
      MealTemplate recipe, {
        required bool close,
      }) async {
    final provider = widget.nutritionProvider;

    final selected = <int>[
      for (int i = 0; i < recipe.items.length; i++)
        if (_checkedIngredients.contains(i)) i,
    ];

    if (selected.isEmpty) {
      _showSnack('Выбери хотя бы один ингредиент');
      return;
    }

    HapticFeedback.mediumImpact();

    var totalKcal = 0.0;

    for (final index in selected) {
      final item = recipe.items[index];

      FoodProduct? product;

      if (item.productId.isNotEmpty) {
        try {
          product = provider.products.firstWhere(
                (p) => p.id == item.productId,
          );
        } catch (_) {}
      }

      product ??= FoodProduct(
        id: 'recipe_${recipe.id}_$index',
        name: item.name,
        category: 'other',
        calories: 0,
        protein: 0,
        fat: 0,
        carbs: 0,
      );

      final grams = item.grams * _portion;

      await provider.addEntry(
        product: product,
        grams: grams,
        mealType: _meal,
        date: widget.date,
        templateId: recipe.id,
        templateName: recipe.name,
      );

      totalKcal += product.forGrams(grams).calories;
    }

    if (!mounted) return;

    _showSnack(
      '🍱 ${recipe.name} · ${selected.length} инг. · '
          '~${totalKcal.round()} ккал',
    );

    if (close) Navigator.pop(context);
  }

  Future<void> _quickAdd(FoodProduct product) async {
    final grams = _lastGrams[product.id] ?? 100.0;

    final before = widget.nutritionProvider
        .getEntriesForDate(widget.date)
        .length;

    await _addProduct(product, grams, close: false);

    if (!mounted) return;

    final after =
    widget.nutritionProvider.getEntriesForDate(widget.date);

    if (after.length > before) {
      final entry = after.last;

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${product.name} · ${grams.round()} г добавлен',
            style: GoogleFonts.inter(
              color: _Z.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _Z.surface3,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          action: SnackBarAction(
            label: 'Отменить',
            textColor: _Z.rose,
            onPressed: () {
              widget.nutritionProvider.removeEntry(entry.id);
              if (mounted) setState(() {});
            },
          ),
        ),
      );
    }
  }

  Future<void> _quickAddRecipe(MealTemplate recipe) async {
    setState(() {
      _checkedIngredients
        ..clear()
        ..addAll(List.generate(recipe.items.length, (i) => i));
      _portion = 1;
    });

    await _addRecipe(recipe, close: false);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            color: _Z.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _Z.surface3,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // RECIPE CALCULATIONS
  // ═══════════════════════════════════════════════════════════════

  ({double kcal, double protein, double fat, double carbs})
  _recipeMacros(MealTemplate recipe) {
    final provider = widget.nutritionProvider;

    var kcal = 0.0;
    var protein = 0.0;
    var fat = 0.0;
    var carbs = 0.0;

    for (int i = 0; i < recipe.items.length; i++) {
      if (!_checkedIngredients.contains(i)) continue;

      final item = recipe.items[i];

      FoodProduct? product;

      if (item.productId.isNotEmpty) {
        try {
          product = provider.products.firstWhere(
                (p) => p.id == item.productId,
          );
        } catch (_) {}
      }

      if (product == null) continue;

      final macros = product.forGrams(item.grams * _portion);

      kcal += macros.calories;
      protein += macros.protein;
      fat += macros.fat;
      carbs += macros.carbs;
    }

    return (
    kcal: kcal,
    protein: protein,
    fat: fat,
    carbs: carbs,
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final provider = widget.nutritionProvider;
    final wellness = context.watch<WellnessProvider>();

    final results = _results(provider);
    final quickMode = _rawQuery.isEmpty && _category == null;
    final entries = provider.getEntriesForDate(widget.date);

    final addedGrams = <String, double>{};

    for (final entry in entries) {
      addedGrams[entry.productId] =
          (addedGrams[entry.productId] ?? 0) + entry.grams;
    }

    int? preview;

    if (_selectedProduct != null) {
      final grams = double.tryParse(_gramsCtrl.text) ?? 0;
      if (grams > 0) {
        preview =
            _selectedProduct!.forGrams(grams).calories.round();
      }
    } else if (_selectedRecipe != null) {
      preview = _recipeMacros(_selectedRecipe!).kcal.round();
    }

    final seasonal = quickMode && _segment == 0
        ? provider.products.where(wellness.isInSeason).take(8).toList()
        : <FoodProduct>[];

    return Scaffold(
      backgroundColor: _Z.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            CustomScrollView(
              controller: _scrollCtrl,
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(child: _buildTopBar(preview)),
                SliverToBoxAdapter(child: _buildHero()),
                SliverToBoxAdapter(child: _buildMealSelector()),
                SliverToBoxAdapter(child: _buildSegments()),
                SliverToBoxAdapter(child: _buildSearchTools()),

                if (_segment == 0)
                  SliverToBoxAdapter(child: _buildCategories()),

                if (quickMode && seasonal.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 22),
                  ),
                  SliverToBoxAdapter(
                    child: _buildSeasonal(seasonal),
                  ),
                ],

                if (quickMode && _segment == 0) ...[
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 23),
                  ),
                  SliverToBoxAdapter(
                    child: _buildQuickRail(provider),
                  ),
                ],

                if (quickMode &&
                    _segment == 1 &&
                    provider.templates.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 22),
                  ),
                  SliverToBoxAdapter(
                    child: _buildRecipeRail(provider),
                  ),
                ],

                const SliverToBoxAdapter(
                  child: SizedBox(height: 25),
                ),

                SliverToBoxAdapter(
                  child: _buildResultsHeader(results.length),
                ),

                if (results.isEmpty)
                  SliverToBoxAdapter(child: _buildEmpty())
                else if (_segment == 0)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 0),
                    sliver: SliverGrid(
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 9,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.73,
                      ),
                      delegate: SliverChildBuilderDelegate(
                            (context, index) {
                          final product = results[index].product!;
                          return _buildProductCard(
                            product,
                            addedGrams,
                            wellness,
                          );
                        },
                        childCount: results.length,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    sliver: SliverGrid(
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.91,
                      ),
                      delegate: SliverChildBuilderDelegate(
                            (context, index) {
                          return _buildRecipeCard(
                            results[index].recipe!,
                          );
                        },
                        childCount: results.length,
                      ),
                    ),
                  ),

                // The selected editor is intentionally outside the grid.
                if (_selectedProduct != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: _buildProductEditor(
                        _selectedProduct!,
                        addedGrams[_selectedProduct!.id] ?? 0,
                        wellness,
                      ),
                    ),
                  ),

                if (_selectedRecipe != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: _buildRecipeEditor(
                        _selectedRecipe!,
                        _recipeMacros(_selectedRecipe!),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(
                  child: SizedBox(height: 190),
                ),
              ],
            ),

            if (_selectedProduct != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: _buildProductBottom(_selectedProduct!),
                ),
              ),

            if (_selectedRecipe != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: _buildRecipeBottom(_selectedRecipe!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TOP BAR
  // ═══════════════════════════════════════════════════════════════

  Widget _buildTopBar(int? preview) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(19, 5, 19, 0),
      child: Row(
        children: [
          _RoundButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const Spacer(),
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ZAL',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.4,
                      color: _Z.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'LIFE',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2.4,
                      color: _Z.lime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text('NUTRITION STUDIO', style: _Style.label(7)),
            ],
          ),
          const Spacer(),
          if (preview != null)
            AnimatedSwitcher(
              duration: _duration(180),
              child: Container(
                key: ValueKey(preview),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _Z.peachBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _Z.peach.withOpacity(0.35),
                  ),
                ),
                child: Text(
                  '+ $preview',
                  style: _Style.number(13, color: _Z.peach),
                ),
              ),
            )
          else
            _RoundButton(
              icon: Icons.close_rounded,
              onTap: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // HERO
  // ═══════════════════════════════════════════════════════════════

  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 17, 21, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 21, height: 2, color: _Z.lime),
              const SizedBox(width: 8),
              Text('YOUR DAILY FUEL / 01', style: _Style.label(8)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Питайся.', style: _Style.display(32)),
                    Text(
                      'Осознанно.',
                      style: _Style.display(32).copyWith(
                        color: _Z.lime,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: _Z.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _Z.line),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '🥑',
                  style: TextStyle(fontSize: 25),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Продукты, блюда и баланс твоего рациона.',
            style: _Style.body(11).copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // MEAL SELECTOR
  // ═══════════════════════════════════════════════════════════════

  Widget _buildMealSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 13),
      child: _Press(
        onTap: _pickMeal,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF222C24), Color(0xFF141B17)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _Z.lime.withOpacity(0.19),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _Z.lime.withOpacity(0.11),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  _meal.emoji,
                  style: const TextStyle(fontSize: 21),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ДОБАВЛЯЕМ В', style: _Style.label(7)),
                    const SizedBox(height: 3),
                    Text(
                      _meal.displayName,
                      style: _Style.heading(14),
                    ),
                  ],
                ),
              ),
              Text(
                'ИЗМЕНИТЬ',
                style: GoogleFonts.inter(
                  color: _Z.lime,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _Z.lime,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEGMENTS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildSegments() {
    const labels = ['Продукты', 'Мои блюда'];
    const icons = [
      Icons.spa_outlined,
      Icons.restaurant_menu_rounded,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _Z.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Z.line),
        ),
        child: Row(
          children: List.generate(2, (index) {
            final selected = _segment == index;

            return Expanded(
              child: _Press(
                onTap: () => _setSegment(index),
                child: AnimatedContainer(
                  duration: _duration(200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: selected ? _Z.lime : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: selected
                        ? [
                      BoxShadow(
                        color: _Z.lime.withOpacity(0.12),
                        blurRadius: 13,
                        offset: const Offset(0, 3),
                      ),
                    ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icons[index],
                        size: 15,
                        color: selected ? _Z.bg : _Z.muted,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        labels[index],
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected ? _Z.bg : _Z.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH / FILTER TOOLBAR
  // ═══════════════════════════════════════════════════════════════

  Widget _buildSearchTools() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: _segment == 0 ? 6 : 1,
                child: _toolButton(
                  icon: Icons.search_rounded,
                  label: 'Поиск',
                  expanded: _searchExpanded,
                  active: _rawQuery.isNotEmpty || _searchExpanded,
                  onTap: _toggleSearch,
                  accent: _segment == 1 ? _Z.blue : _Z.lime,
                  trailing: _rawQuery.isNotEmpty
                      ? const Icon(
                    Icons.circle,
                    color: _Z.lime,
                    size: 6,
                  )
                      : null,
                ),
              ),
              if (_segment == 0) ...[
                const SizedBox(width: 9),
                Expanded(
                  flex: 5,
                  child: _toolButton(
                    icon: Icons.tune_rounded,
                    label: 'Фильтр',
                    expanded: _filterExpanded,
                    active: _category != null || _filterExpanded,
                    onTap: _toggleFilter,
                    accent: _Z.peach,
                    trailing: _category != null
                        ? const Icon(
                      Icons.circle,
                      color: _Z.peach,
                      size: 6,
                    )
                        : null,
                  ),
                ),
              ],
            ],
          ),
          AnimatedSize(
            duration: _duration(230),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _searchExpanded
                ? Padding(
              padding: const EdgeInsets.only(top: 9),
              child: _buildSearchField(),
            )
                : const SizedBox(
              width: double.infinity,
              height: 0,
            ),
          ),
          if (_segment == 0)
            AnimatedSize(
              duration: _duration(250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _filterExpanded
                  ? Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _buildCategoryPanel(),
              )
                  : const SizedBox(
                width: double.infinity,
                height: 0,
              ),
            ),
        ],
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String label,
    required bool expanded,
    required bool active,
    required VoidCallback onTap,
    required Color accent,
    Widget? trailing,
  }) {
    return _Press(
      onTap: onTap,
      child: AnimatedContainer(
        duration: _duration(180),
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? accent.withOpacity(0.10) : _Z.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? accent.withOpacity(0.45) : _Z.line,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: active ? accent : _Z.muted,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: active ? _Z.white : _Z.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              trailing,
            ],
            const SizedBox(width: 5),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: _duration(180),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: active ? accent : _Z.faint,
                size: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    final focused = _searchFocus.hasFocus;
    final accent = _segment == 0 ? _Z.lime : _Z.blue;

    return AnimatedContainer(
      duration: _duration(180),
      height: 50,
      decoration: BoxDecoration(
        color: _Z.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: focused ? accent.withOpacity(0.65) : _Z.line,
          width: focused ? 1.2 : 1,
        ),
        boxShadow: focused
            ? [
          BoxShadow(
            color: accent.withOpacity(0.05),
            blurRadius: 15,
          ),
        ]
            : null,
      ),
      child: Row(
        children: [
          const SizedBox(width: 15),
          Icon(
            Icons.search_rounded,
            color: focused ? accent : _Z.muted,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              autofocus: false,
              onChanged: _onSearch,
              cursorColor: accent,
              style: GoogleFonts.inter(
                color: _Z.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: _segment == 0
                    ? 'Найти продукт...'
                    : 'Найти блюдо или ингредиент...',
                hintStyle: GoogleFonts.inter(
                  color: _Z.faint,
                  fontSize: 11,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_rawQuery.isNotEmpty)
            _Press(
              onTap: _clearSearch,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: _Z.muted,
                ),
              ),
            )
          else
            const SizedBox(width: 13),
        ],
      ),
    );
  }

  Widget _buildCategoryPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 14),
      decoration: BoxDecoration(
        color: _Z.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Z.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('КАТЕГОРИИ', style: _Style.label(8)),
              const Spacer(),
              if (_category != null)
                _Press(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _category = null;
                      _selectedProduct = null;
                    });
                  },
                  child: Text(
                    'Сбросить',
                    style: GoogleFonts.inter(
                      color: _Z.peach,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _categoryChip(null, 'Все'),
              ..._categories.map(
                    (category) => _categoryChip(
                  category,
                  _categoryName(category),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() => const SizedBox.shrink();

  Widget _categoryChip(String? category, String label) {
    final selected =
    category == null ? _category == null : _category == category;

    return _Press(
      onTap: () => _setCategory(category),
      child: AnimatedContainer(
        duration: _duration(160),
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? _Z.lime : _Z.surface2,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? _Z.lime : _Z.line,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: selected ? _Z.bg : _Z.muted,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION TITLES
  // ═══════════════════════════════════════════════════════════════

  Widget _sectionTitle(
      String eyebrow,
      String title, {
        Color accent = _Z.lime,
        VoidCallback? onMore,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: _Style.label(8)),
                const SizedBox(height: 5),
                Text(title, style: _Style.heading(20)),
              ],
            ),
          ),
          if (onMore != null)
            _Press(
              onTap: onMore,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  children: [
                    Text(
                      'Все',
                      style: GoogleFonts.inter(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: accent,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEASONAL
  // ═══════════════════════════════════════════════════════════════

  Widget _buildSeasonal(List<FoodProduct> products) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'SEASONAL SELECTION',
          'Сейчас в сезоне',
          accent: _Z.green,
          onMore: () => _setSegment(0),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 145,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            physics: const BouncingScrollPhysics(),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final product = products[index];

              return _Press(
                onTap: () => _selectProduct(product),
                child: Container(
                  width: 132,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _Z.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _Z.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            product.categoryEmoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.eco_rounded,
                            color: _Z.green,
                            size: 16,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _Z.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${product.calories.round()} ккал',
                        style: _Style.number(12, color: _Z.green),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // QUICK PRODUCTS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildQuickRail(NutritionProvider provider) {
    final favorites = provider.favoriteProducts.take(3).toList();
    final recent = provider.getRecentProducts(limit: 6);

    if (favorites.isEmpty && recent.isEmpty) {
      return const SizedBox.shrink();
    }

    final products = <FoodProduct>[
      ...favorites,
      ...recent.where(
            (p) => !favorites.any((f) => f.id == p.id),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'YOUR COLLECTION',
          'Быстрый выбор',
          onMore: () => _setSegment(0),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            physics: const BouncingScrollPhysics(),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) => _quickCard(products[index]),
          ),
        ),
      ],
    );
  }

  Widget _quickCard(FoodProduct product) {
    return _Press(
      onTap: () => _quickAdd(product),
      onLongPress: () => _selectProduct(product),
      child: Container(
        width: 225,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: _Z.surface,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: _Z.line),
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: _Z.peachBg,
                borderRadius: BorderRadius.circular(19),
              ),
              alignment: Alignment.center,
              child: Text(
                product.categoryEmoji,
                style: const TextStyle(fontSize: 24),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: _Z.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${product.calories.round()} ккал / 100 г',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _Style.number(10, color: _Z.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            const Icon(
              Icons.add_circle_rounded,
              color: _Z.lime,
              size: 25,
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // RECIPE RAIL
  // ═══════════════════════════════════════════════════════════════

  Widget _buildRecipeRail(NutritionProvider provider) {
    final recipes = provider.templates.take(8).toList();
    if (recipes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'SAVED RECIPES',
          'Мои блюда',
          accent: _Z.blue,
          onMore: () => _setSegment(1),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            physics: const BouncingScrollPhysics(),
            itemCount: recipes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final recipe = recipes[index];

              return _Press(
                onTap: () => _quickAddRecipe(recipe),
                onLongPress: () => _selectRecipe(recipe),
                child: Container(
                  width: 160,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _Z.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _Z.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: _Z.blueBg,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🍱',
                              style: TextStyle(fontSize: 19),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${recipe.items.length} инг.',
                            style: _Style.number(10, color: _Z.blue),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        recipe.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _Z.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${recipe.calories.round()} ккал',
                        style: _Style.number(12, color: _Z.blue),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // RESULTS HEADER
  // ═══════════════════════════════════════════════════════════════

  Widget _buildResultsHeader(int count) {
    final filtered = _rawQuery.isNotEmpty || _category != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(19, 0, 19, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _segment == 0 ? 'FOOD DATABASE' : 'YOUR RECIPE BOOK',
                  style: _Style.label(8),
                ),
                const SizedBox(height: 5),
                Text(
                  _segment == 0 ? 'Каталог' : 'Коллекция блюд',
                  style: _Style.heading(23),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: _Z.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: _Z.line),
            ),
            child: Text(
              '$count поз.',
              style: _Style.number(10, color: _Z.muted),
            ),
          ),
          if (filtered) ...[
            const SizedBox(width: 10),
            _Press(
              onTap: _clearFilters,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'Сбросить',
                  style: GoogleFonts.inter(
                    color: _Z.peach,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // PRODUCT GRID CARD — 3 COLUMNS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildProductCard(
      FoodProduct product,
      Map<String, double> added,
      WellnessProvider wellness,
      ) {
    final selected = _selectedProduct?.id == product.id;
    final addedAmount = added[product.id] ?? 0;
    final seasonal = wellness.isInSeason(product);

    return _Press(
      onTap: () {
        if (selected) {
          setState(() => _selectedProduct = null);
        } else {
          _selectProduct(product);
        }
      },
      onLongPress: () async {
        await widget.nutritionProvider.toggleFavorite(product.id);
        if (mounted) setState(() {});
      },
      child: AnimatedContainer(
        duration: _duration(180),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? _Z.peachBg : _Z.surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: selected
                ? _Z.peach.withOpacity(0.75)
                : _Z.line,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: _Z.peach.withOpacity(0.09),
              blurRadius: 16,
              spreadRadius: 1,
            ),
          ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  if (seasonal)
                    const Icon(
                      Icons.eco_rounded,
                      color: _Z.green,
                      size: 13,
                    )
                  else
                    const SizedBox(width: 13),
                  const Spacer(),
                  if (addedAmount > 0)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: _Z.green,
                      size: 14,
                    )
                  else
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      color: selected ? _Z.peach : _Z.faint,
                      size: 17,
                    ),
                ],
              ),
              const Spacer(),
              Container(
                width: 53,
                height: 53,
                decoration: BoxDecoration(
                  color: selected ? _Z.peach.withOpacity(0.13) : _Z.surface3,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? _Z.peach.withOpacity(0.25)
                        : _Z.line.withOpacity(0.8),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  product.categoryEmoji,
                  style: const TextStyle(fontSize: 27),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: _Z.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${product.calories.round()}',
                style: _Style.number(
                  19,
                  color: selected ? _Z.peach : _Z.white,
                ),
              ),
              Text(
                'ККАЛ / 100 Г',
                style: _Style.label(6.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _macroDot(_Z.green, product.protein),
                  const SizedBox(width: 4),
                  _macroDot(_Z.yellow, product.fat),
                  const SizedBox(width: 4),
                  _macroDot(_Z.rose, product.carbs),
                ],
              ),
              if (addedAmount > 0) ...[
                const SizedBox(height: 5),
                Text(
                  '${addedAmount.round()} г',
                  style: _Style.number(8, color: _Z.green),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _macroDot(Color color, double value) {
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
        const SizedBox(width: 2),
        Text(
          value.round().toString(),
          style: _Style.number(8, color: _Z.muted),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // PRODUCT EDITOR — SEPARATE FROM GRID
  // ═══════════════════════════════════════════════════════════════

  Widget _buildProductEditor(
      FoodProduct product,
      double addedAmount,
      WellnessProvider wellness,
      ) {
    final grams = double.tryParse(_gramsCtrl.text) ?? 0;
    final valid = grams > 0;
    final macros = product.forGrams(valid ? grams : 0);
    final knowledge = wellness.knowledgeFor(product);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
      decoration: BoxDecoration(
        color: _Z.surface2,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _Z.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _Z.peachBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  product.categoryEmoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: _Style.heading(16),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'НАСТРОЙКА ПОРЦИИ',
                      style: _Style.label(8),
                    ),
                  ],
                ),
              ),
              _Press(
                onTap: () => setState(() => _selectedProduct = null),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _Z.surface3,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: _Z.muted,
                    size: 17,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PORTION SIZE', style: _Style.label(8)),
                    const SizedBox(height: 4),
                    Text(
                      'Количество продукта',
                      style: _Style.body(11),
                    ),
                  ],
                ),
              ),
              Container(
                width: 116,
                height: 47,
                decoration: BoxDecoration(
                  color: _Z.surface,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: _Z.line),
                ),
                child: TextField(
                  controller: _gramsCtrl,
                  focusNode: _gramsFocus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  onChanged: (_) => setState(() {}),
                  cursorColor: _Z.lime,
                  style: _Style.number(19),
                  decoration: InputDecoration(
                    suffixText: 'г',
                    suffixStyle: _Style.body(12),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final value in const [50, 100, 150, 200, 250])
                _weightChip(
                  '$value г',
                  grams.round() == value,
                      () {
                    HapticFeedback.selectionClick();
                    setState(() => _gramsCtrl.text = '$value');
                  },
                ),
              _weightChip(
                'Свой вес',
                !const [50, 100, 150, 200, 250]
                    .contains(grams.round()),
                    () => _gramsFocus.requestFocus(),
              ),
            ],
          ),
          const SizedBox(height: 17),
          _macroPanel(
            macros.calories.round().toString(),
            macros.protein.toStringAsFixed(1),
            macros.fat.toStringAsFixed(1),
            macros.carbs.toStringAsFixed(1),
          ),
          if (addedAmount > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: _Z.green,
                ),
                const SizedBox(width: 6),
                Text(
                  'Уже добавлено: ${addedAmount.round()} г',
                  style: _Style.body(10).copyWith(
                    color: _Z.green,
                  ),
                ),
              ],
            ),
          ],
          if (knowledge != null) ...[
            const SizedBox(height: 13),
            _Press(
              onTap: () => showProductKnowledgeSheet(
                context,
                product: product,
                knowledge: knowledge,
                nutrition: widget.nutritionProvider,
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _Z.greenBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _Z.green.withOpacity(0.23),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.spa_rounded,
                      color: _Z.green,
                      size: 20,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Знания о продукте',
                            style: GoogleFonts.inter(
                              color: _Z.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Состав · польза · противопоказания',
                            style: _Style.body(9),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: _Z.green,
                      size: 13,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weightChip(
      String label,
      bool selected,
      VoidCallback onTap,
      ) {
    return _Press(
      onTap: onTap,
      child: AnimatedContainer(
        duration: _duration(150),
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? _Z.lime : _Z.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? _Z.lime : _Z.line,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: selected ? _Z.bg : _Z.muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // MACRO PANEL
  // ═══════════════════════════════════════════════════════════════

  Widget _macroPanel(
      String kcal,
      String protein,
      String fat,
      String carbs,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: _Z.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _Z.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: _macroValue('ККАЛ', kcal, _Z.peach)),
            _verticalDivider(),
            Expanded(child: _macroValue('БЕЛКИ', protein, _Z.green)),
            _verticalDivider(),
            Expanded(child: _macroValue('ЖИРЫ', fat, _Z.yellow)),
            _verticalDivider(),
            Expanded(child: _macroValue('УГЛЕВ.', carbs, _Z.rose)),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // RECIPE GRID CARD — 2 COLUMNS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildRecipeCard(MealTemplate recipe) {
    final selected = _selectedRecipe?.id == recipe.id;
    final macros = _recipeMacros(recipe);

    return _Press(
      onTap: () {
        if (selected) {
          setState(() => _selectedRecipe = null);
        } else {
          _selectRecipe(recipe);
        }
      },
      child: AnimatedContainer(
        duration: _duration(180),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? _Z.blueBg : _Z.surface,
          borderRadius: BorderRadius.circular(27),
          border: Border.all(
            color: selected
                ? _Z.blue.withOpacity(0.75)
                : _Z.line,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: _Z.blue.withOpacity(0.08),
              blurRadius: 17,
            ),
          ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: _Z.blueBg,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: _Z.blue.withOpacity(0.2),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '🍱',
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _Z.blue.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      '${recipe.items.length} инг.',
                      style: _Style.number(9, color: _Z.blue),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                recipe.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: _Z.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${recipe.calories.round()}',
                          style: _Style.number(
                            23,
                            color: selected ? _Z.blue : _Z.white,
                          ),
                        ),
                        Text('ККАЛ', style: _Style.label(7)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _miniMacro('Б', macros.protein, _Z.green),
                      _miniMacro('Ж', macros.fat, _Z.yellow),
                      _miniMacro('У', macros.carbs, _Z.rose),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 3,
                decoration: BoxDecoration(
                  color: _Z.blue.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: selected ? 1 : 0.45,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _Z.blue.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(5),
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

  Widget _miniMacro(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        '$label ${value.round()}',
        style: _Style.number(9, color: color),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // RECIPE EDITOR — SEPARATE FROM GRID
  // ═══════════════════════════════════════════════════════════════

  Widget _buildRecipeEditor(
      MealTemplate recipe,
      ({double kcal, double protein, double fat, double carbs}) macros,
      ) {
    final provider = widget.nutritionProvider;
    final allChecked =
        _checkedIngredients.length == recipe.items.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
      decoration: BoxDecoration(
        color: _Z.surface2,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _Z.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _Z.blueBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '🍱',
                  style: TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.name, style: _Style.heading(16)),
                    const SizedBox(height: 3),
                    Text('НАСТРОЙКА БЛЮДА', style: _Style.label(8)),
                  ],
                ),
              ),
              _Press(
                onTap: () => setState(() => _selectedRecipe = null),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: _Z.surface3,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: _Z.muted,
                    size: 17,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PORTION SIZE', style: _Style.label(8)),
                    const SizedBox(height: 4),
                    Text('Размер порции', style: _Style.body(11)),
                  ],
                ),
              ),
              _Press(
                onTap: () => setState(() {
                  _portion =
                      (_portion - 0.5).clamp(0.5, 5.0).toDouble();
                }),
                child: _portionButton(Icons.remove_rounded),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: Text(
                  '${_portion.toStringAsFixed(
                    _portion == _portion.roundToDouble() ? 0 : 1,
                  )}×',
                  style: _Style.number(18, color: _Z.blue),
                ),
              ),
              _Press(
                onTap: () => setState(() {
                  _portion =
                      (_portion + 0.5).clamp(0.5, 5.0).toDouble();
                }),
                child: _portionButton(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Text('ИНГРЕДИЕНТЫ', style: _Style.label(8)),
              const SizedBox(width: 8),
              Text(
                '${_checkedIngredients.length}/${recipe.items.length}',
                style: _Style.number(10, color: _Z.blue),
              ),
              const Spacer(),
              _Press(
                onTap: () => setState(() {
                  if (allChecked) {
                    _checkedIngredients.clear();
                  } else {
                    _checkedIngredients
                      ..clear()
                      ..addAll(
                        List.generate(recipe.items.length, (i) => i),
                      );
                  }
                }),
                child: Text(
                  allChecked ? 'Снять все' : 'Выбрать все',
                  style: GoogleFonts.inter(
                    color: _Z.blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: _Z.surface,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: _Z.line),
            ),
            child: Column(
              children: recipe.items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final checked = _checkedIngredients.contains(index);

                FoodProduct? product;

                if (item.productId.isNotEmpty) {
                  try {
                    product = provider.products.firstWhere(
                          (p) => p.id == item.productId,
                    );
                  } catch (_) {}
                }

                final grams = item.grams * _portion;
                final kcal =
                    product?.forGrams(grams).calories.round() ?? 0;

                return _Press(
                  onTap: () => setState(() {
                    if (checked) {
                      _checkedIngredients.remove(index);
                    } else {
                      _checkedIngredients.add(index);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: index == recipe.items.length - 1
                          ? null
                          : Border(
                        bottom: BorderSide(
                          color: _Z.line.withOpacity(0.7),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: _duration(140),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: checked ? _Z.blue : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: checked ? _Z.blue : _Z.faint,
                            ),
                          ),
                          child: checked
                              ? const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: _Z.bg,
                          )
                              : null,
                        ),
                        const SizedBox(width: 11),
                        Text(
                          product?.categoryEmoji ?? '🍽️',
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color:
                                  checked ? _Z.white : _Z.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  decoration: checked
                                      ? null
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${grams.round()} г · $kcal ккал',
                                style: _Style.number(10, color: _Z.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _macroPanel(
            macros.kcal.round().toString(),
            macros.protein.toStringAsFixed(1),
            macros.fat.toStringAsFixed(1),
            macros.carbs.toStringAsFixed(1),
          ),
          const SizedBox(height: 15),
          _Press(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: widget.nutritionProvider,
                    child: RecipeEditorScreen(existing: recipe),
                  ),
                ),
              );
            },
            child: Center(
              child: Text(
                '✎   Редактировать рецепт',
                style: _Style.body(11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _portionButton(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: _Z.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _Z.line),
      ),
      child: Icon(icon, size: 16, color: _Z.blue),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // MACRO CELLS
  // ═══════════════════════════════════════════════════════════════

  Widget _macroValue(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 12,
      ),
      child: Column(
        children: [
          Text(value, style: _Style.number(14, color: color)),
          const SizedBox(height: 4),
          Text(label, style: _Style.label(7)),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, color: _Z.line);
  }

  // ═══════════════════════════════════════════════════════════════
  // BOTTOM ACTIONS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildProductBottom(FoodProduct product) {
    final grams = double.tryParse(_gramsCtrl.text) ?? 0;
    final kcal =
    product.forGrams(grams > 0 ? grams : 0).calories.round();
    final enabled = grams > 0;

    return _BottomPanel(
      accent: _Z.peach,
      icon: Text(
        product.categoryEmoji,
        style: const TextStyle(fontSize: 21),
      ),
      title: product.name,
      subtitle: '${grams.round()} г · $kcal ккал',
      onAdd: enabled
          ? () => _addProduct(product, grams, close: false)
          : null,
      onDone: enabled
          ? () => _addProduct(product, grams, close: true)
          : null,
    );
  }

  Widget _buildRecipeBottom(MealTemplate recipe) {
    final macros = _recipeMacros(recipe);
    final count = _checkedIngredients.length;
    final enabled = count > 0;

    return _BottomPanel(
      accent: _Z.blue,
      icon: const Text('🍱', style: TextStyle(fontSize: 21)),
      title: recipe.name,
      subtitle: '$count инг. · ${macros.kcal.round()} ккал',
      onAdd: enabled
          ? () => _addRecipe(recipe, close: false)
          : null,
      onDone: enabled
          ? () => _addRecipe(recipe, close: true)
          : null,
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════════════════

  Widget _buildEmpty() {
    final recipeMode = _segment == 1;
    final filterActive =
        _rawQuery.isNotEmpty || _category != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 45, 24, 30),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: recipeMode ? _Z.blueBg : _Z.surface2,
              borderRadius: BorderRadius.circular(29),
              border: Border.all(color: _Z.line),
            ),
            child: Icon(
              recipeMode
                  ? Icons.restaurant_menu_rounded
                  : Icons.search_off_rounded,
              color: recipeMode ? _Z.blue : _Z.peach,
              size: 30,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            recipeMode ? 'Пока нет блюд' : 'Ничего не найдено',
            style: _Style.heading(19),
          ),
          const SizedBox(height: 7),
          Text(
            recipeMode
                ? 'Создай собственный рецепт и сохрани его здесь.'
                : 'Попробуй изменить запрос или фильтры.',
            textAlign: TextAlign.center,
            style: _Style.body(12),
          ),
          if (recipeMode) ...[
            const SizedBox(height: 18),
            _Press(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: widget.nutritionProvider,
                      child: const RecipeEditorScreen(),
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _Z.blue,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  '＋ Создать блюдо',
                  style: GoogleFonts.inter(
                    color: _Z.bg,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ] else if (filterActive) ...[
            const SizedBox(height: 18),
            _Press(
              onTap: _clearFilters,
              child: Text(
                'Сбросить фильтры',
                style: GoogleFonts.inter(
                  color: _Z.peach,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// REUSABLE COMPONENTS
// ═══════════════════════════════════════════════════════════════════

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Press(
      onTap: onTap,
      child: Container(
        width: 41,
        height: 41,
        decoration: BoxDecoration(
          color: _Z.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: _Z.line),
        ),
        child: Icon(
          icon,
          color: _Z.white,
          size: 19,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// BOTTOM PANEL
// ═══════════════════════════════════════════════════════════════════

class _BottomPanel extends StatelessWidget {
  final Color accent;
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback? onAdd;
  final VoidCallback? onDone;

  const _BottomPanel({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onAdd,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onDone != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: _Z.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(25),
        ),
        border: Border(
          top: BorderSide(
            color: _Z.line.withOpacity(0.9),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, -7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: accent.withOpacity(0.25),
              ),
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: _Z.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    color: _Z.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Press(
            onTap: onAdd,
            child: Opacity(
              opacity: enabled ? 1 : 0.4,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: accent.withOpacity(0.35),
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: accent,
                  size: 23,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _Press(
            onTap: onDone,
            child: Opacity(
              opacity: enabled ? 1 : 0.4,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: _Z.lime,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Text(
                  'Готово',
                  style: GoogleFonts.inter(
                    color: _Z.bg,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MEAL PICKER
// ═══════════════════════════════════════════════════════════════════

class _MealPickerSheet extends StatelessWidget {
  final MealType selected;
  final Map<MealType, double> totals;

  const _MealPickerSheet({
    required this.selected,
    required this.totals,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _Z.bg,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
        border: Border(
          top: BorderSide(color: _Z.line),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 12, 19, 19),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 37,
                height: 4,
                decoration: BoxDecoration(
                  color: _Z.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 23),
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('FOOD JOURNAL', style: _Style.label(8)),
                    const SizedBox(height: 6),
                    Text('Выбери приём', style: _Style.heading(24)),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              ...MealType.values.map((meal) {
                final isSelected = meal == selected;
                final kcal = totals[meal] ?? 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _Press(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, meal);
                    },
                    child: Container(
                      height: 68,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? _Z.peachBg : _Z.surface,
                        borderRadius: BorderRadius.circular(21),
                        border: Border.all(
                          color: isSelected
                              ? _Z.peach.withOpacity(0.5)
                              : _Z.line,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            meal.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  meal.displayName,
                                  style: _Style.heading(14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  kcal > 0
                                      ? '${kcal.round()} ккал'
                                      : 'Пока пусто',
                                  style: _Style.body(10),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: _Z.peach,
                              size: 21,
                            )
                          else
                            const Icon(
                              Icons.circle_outlined,
                              color: _Z.faint,
                              size: 21,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRESS INTERACTION
// ═══════════════════════════════════════════════════════════════════

class _Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _Press({
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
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

    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive ? (_) => _setPressed(true) : null,
      onTapUp: interactive ? (_) => _setPressed(false) : null,
      onTapCancel: interactive ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: widget.child,
    );

    if (!interactive || reduceMotion) return content;

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: content,
    );
  }
}

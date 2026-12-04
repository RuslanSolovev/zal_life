// features/nutrition/ui/screens/recipe_editor_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки.
// ═══════════════════════════════════════════════════════════════════
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';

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

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      color: _Zal.ink);
  static TextStyle title2 = GoogleFonts.manrope(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: _Zal.ink);
  static TextStyle headline = GoogleFonts.manrope(
      fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink);
  static TextStyle body = GoogleFonts.inter(
      fontSize: 14, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle caption = GoogleFonts.inter(
      fontSize: 12, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle overline = GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
      color: _Zal.muted);
  // ИСПРАВЛЕНО: добавлены скобки () к tabularFigures
  static TextStyle number = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [ui.FontFeature.tabularFigures()]);
}

const double _padH = 16;

// ═══════════════════════════════════════════════════════════════════
//  HERO THEMES + ФОТО ПРИРОДЫ
// ═══════════════════════════════════════════════════════════════════
class _HeroTheme {
  final String id;
  final String label;
  final String emoji;
  final Color top;
  final Color bottom;
  final Color accent;
  const _HeroTheme({
    required this.id,
    required this.label,
    required this.emoji,
    required this.top,
    required this.bottom,
    required this.accent,
  });
}

const List<_HeroTheme> _heroThemes = [
  _HeroTheme(
      id: 'recipe',
      label: 'Кулинарный',
      emoji: '🍳',
      top: Color(0xFF4A2D1B),
      bottom: Color(0xFF2A1B0F),
      accent: _Zal.peach),
  _HeroTheme(
      id: 'tuscany',
      label: 'Тоскана',
      emoji: '🍅',
      top: Color(0xFF4A2D1B),
      bottom: Color(0xFF2A1B0F),
      accent: _Zal.peach),
  _HeroTheme(
      id: 'forest',
      label: 'Лес',
      emoji: '🌲',
      top: Color(0xFF1E3530),
      bottom: Color(0xFF0E1F1B),
      accent: _Zal.sage),
  _HeroTheme(
      id: 'spices',
      label: 'Пряности',
      emoji: '🌶️',
      top: Color(0xFF4A3520),
      bottom: Color(0xFF2A1F10),
      accent: _Zal.yellow),
  _HeroTheme(
      id: 'wine',
      label: 'Вино',
      emoji: '🍷',
      top: Color(0xFF3A1F28),
      bottom: Color(0xFF1F0F18),
      accent: _Zal.rose),
  _HeroTheme(
      id: 'nordic',
      label: 'Скандинавия',
      emoji: '❄️',
      top: Color(0xFF3A3A3F),
      bottom: Color(0xFF1F1F24),
      accent: _Zal.blue),
  _HeroTheme(
      id: 'current',
      label: 'Тёмный',
      emoji: '✨',
      top: Color(0xFF1B2027),
      bottom: Color(0xFF161719),
      accent: _Zal.peach),
];

const List<String> _heroBackgrounds = [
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

const Map<String, String> _heroBgLabels = {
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

_HeroTheme _findTheme(String id) =>
    _heroThemes.firstWhere((t) => t.id == id, orElse: () => _heroThemes.first);
bool _isImagePath(String value) => value.startsWith('assets/');

// ═══════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════
class RecipeEditorScreen extends StatefulWidget {
  final MealTemplate? existing;
  const RecipeEditorScreen({super.key, this.existing});
  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

String _difficultyDescription(RecipeDifficulty d) {
  switch (d) {
    case RecipeDifficulty.easy:
      return 'Быстро и просто, до 30 минут';
    case RecipeDifficulty.medium:
      return 'Потребует внимания, 30-60 минут';
    case RecipeDifficulty.hard:
      return 'Для особых случаев, 60+ минут';
    default:
      return '';
  }
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  final _uuid = const Uuid();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _portionsCtrl = TextEditingController(text: '1');
  final _cookedWeightCtrl = TextEditingController();
  final _prepTimeCtrl = TextEditingController();
  final _cookTimeCtrl = TextEditingController();

  List<_IngredientRow> _ingredients = [];
  List<RecipeStep> _steps = [];
  RecipeDifficulty _difficulty = RecipeDifficulty.easy;
  final Set<String> _tags = {};
  double _targetCalories = 500;
  double _targetProtein = 30;
  bool _reduceMotion = false;
  String _heroBg = 'recipe';

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _loadExisting(widget.existing!);
    }
    _loadBg();
  }

  Future<void> _loadBg() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('recipe_hero_bg') ?? 'recipe';
    if (mounted) setState(() => _heroBg = value);
  }

  Future<void> _saveBg(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recipe_hero_bg', value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _portionsCtrl.dispose();
    _cookedWeightCtrl.dispose();
    _prepTimeCtrl.dispose();
    _cookTimeCtrl.dispose();
    super.dispose();
  }

  void _loadExisting(MealTemplate t) {
    _nameCtrl.text = t.name;
    _descCtrl.text = t.description ?? '';
    _portionsCtrl.text = t.portions.toString();
    _cookedWeightCtrl.text = t.cookedWeight?.toStringAsFixed(0) ?? '';
    _prepTimeCtrl.text = t.prepTimeMin?.toString() ?? '';
    _cookTimeCtrl.text = t.cookTimeMin?.toString() ?? '';
    _difficulty = t.difficulty;
    _tags.addAll(t.tags);
    _ingredients = t.items
        .map((i) => _IngredientRow(
      id: _uuid.v4(),
      productId: i.productId,
      name: i.name,
      grams: i.grams,
    ))
        .toList();
    _steps = List<RecipeStep>.from(t.steps);
  }

  ({double cal, double pro, double fat, double carb, double grams})
  _calcTotals(NutritionProvider provider) {
    double cal = 0, pro = 0, fat = 0, carb = 0, grams = 0;
    for (final row in _ingredients) {
      final p = provider.products
          .where((x) => x.id == row.productId)
          .firstOrNull;
      if (p == null) continue;
      final m = p.forGrams(row.grams);
      cal += m.calories;
      pro += m.protein;
      fat += m.fat;
      carb += m.carbs;
      grams += row.grams;
    }
    return (cal: cal, pro: pro, fat: fat, carb: carb, grams: grams);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NutritionProvider>();
    final totals = _calcTotals(provider);
    final portions = int.tryParse(_portionsCtrl.text) ?? 1;
    final perPortion = portions > 0 ? totals.cal / portions : totals.cal;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(child: _buildHero(totals, perPortion)),
          SliverToBoxAdapter(child: const SizedBox(height: 20)),
          _sectionLabel('ОСНОВА', Icons.info_outline_rounded),
          SliverToBoxAdapter(child: _buildBasicsCard()),
          _sectionLabel('ИНГРЕДИЕНТЫ', Icons.restaurant_menu_rounded),
          SliverToBoxAdapter(child: _buildIngredientsCard(provider)),
          _sectionLabel('ПРИГОТОВЛЕНИЕ', Icons.format_list_numbered_rounded),
          SliverToBoxAdapter(child: _buildStepsCard()),
          _sectionLabel('ЛАБОРАТОРИЯ', Icons.science_rounded),
          SliverToBoxAdapter(child: _buildLabCard(totals, provider)),
          _sectionLabel('ДЕТАЛИ', Icons.tune_rounded),
          SliverToBoxAdapter(child: _buildDetailsCard()),
          _sectionLabel('ТЕГИ', Icons.label_outline_rounded),
          SliverToBoxAdapter(child: _buildTagsCard()),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(provider),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  HERO
  // ═══════════════════════════════════════════════════════════════
  Widget _buildHero(
      ({double cal, double pro, double fat, double carb, double grams})
      totals,
      double perPortion) {
    final isImage = _isImagePath(_heroBg);
    final theme = isImage ? _heroThemes.first : _findTheme(_heroBg);
    final accent = theme.accent;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(32),
        bottomRight: Radius.circular(32),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: isImage
                ? Stack(fit: StackFit.expand, children: [
              Image.asset(
                _heroBg,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_Zal.forest, _Zal.canvas],
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.black.withOpacity(0.1),
                      Colors.black.withOpacity(0.6),
                    ],
                    stops: const [0.0, 0.35, 1.0],
                  ),
                ),
              ),
            ])
                : DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [theme.top, theme.bottom],
                ),
              ),
            ),
          ),
          if (!isImage)
            Positioned(
              top: 40,
              right: -60,
              child: IgnorePointer(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withOpacity(0.25),
                        accent.withOpacity(0)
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
            height: 150,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _Zal.canvas.withOpacity(0.0),
                      _Zal.canvas.withOpacity(0.4),
                      _Zal.canvas.withOpacity(0.8),
                      _Zal.canvas,
                    ],
                    stops: const [0.0, 0.3, 0.6, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _iconPill(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.pop(context)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? 'НОВЫЙ РЕЦЕПТ'
                              : 'РЕДАКТИРОВАНИЕ',
                          style: _T.overline.copyWith(
                            color: _Zal.muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      _iconPill(
                          icon: Icons.wallpaper_rounded,
                          onTap: _openBackgroundPicker),
                      const SizedBox(width: 8),
                      _difficultyPill(),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameCtrl,
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Название блюда',
                      hintStyle: GoogleFonts.manrope(
                          color: _Zal.muted,
                          fontSize: 24,
                          fontWeight: FontWeight.w800),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _Zal.paper.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Row(
                      children: [
                        _heroMacro('🔥', '${totals.cal.round()}', 'ккал',
                            _Zal.peach),
                        _divider(),
                        _heroMacro('💪', totals.pro.toStringAsFixed(0), 'Б',
                            _Zal.sage),
                        _divider(),
                        _heroMacro('🧈', totals.fat.toStringAsFixed(0), 'Ж',
                            _Zal.yellow),
                        _divider(),
                        _heroMacro('🌾', totals.carb.toStringAsFixed(0), 'У',
                            _Zal.blue),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _Zal.paper.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.person_outline_rounded,
                                  size: 11, color: _Zal.ink),
                              const SizedBox(width: 5),
                              Text('${perPortion.round()} ккал/порц',
                                  style: GoogleFonts.inter(
                                      color: _Zal.ink,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700)),
                            ]),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _Zal.paper.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Text('${totals.grams.round()} г всего',
                            style: _T.number.copyWith(
                                color: _Zal.ink, fontSize: 10)),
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

  Widget _heroMacro(String emoji, String value, String unit, Color color) {
    return Expanded(
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 6),
        Text(value,
            style: _T.number.copyWith(
                color: color, fontSize: 17, letterSpacing: -0.4)),
        const SizedBox(height: 2),
        Text(unit,
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4)),
      ]),
    );
  }

  Widget _divider() => Container(width: 1, height: 32, color: _Zal.line);

  Widget _iconPill({required IconData icon, required VoidCallback onTap}) {
    return _Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _Zal.paper.withOpacity(0.7),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: _Zal.line),
        ),
        child: Icon(icon, color: _Zal.ink, size: 14),
      ),
    );
  }

  Widget _difficultyPill() {
    return _Press(
      onTap: _showDifficultyPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _Zal.paper.withOpacity(0.7),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_difficulty.emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 5),
          Text(_difficulty.displayName.toUpperCase(),
              style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8)),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  THEME PICKER (ИСПРАВЛЕНО: скобки и вложенность Stack)
  // ═══════════════════════════════════════════════════════════════
  Future<void> _openBackgroundPicker() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 38,
                      height: 5,
                      decoration: BoxDecoration(
                          color: _Zal.line,
                          borderRadius: BorderRadius.circular(3)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                        color: _Zal.peachSoft,
                        borderRadius: BorderRadius.circular(11)),
                    alignment: Alignment.center,
                    child: const Icon(Icons.wallpaper_rounded,
                        color: _Zal.peach, size: 19)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Фон рецепта', style: _T.title2),
                          const SizedBox(height: 2),
                          Text('Цветовые темы и фотографии природы',
                              style: _T.caption),
                        ])),
              ]),
              const SizedBox(height: 18),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.palette_outlined,
                            size: 13, color: _Zal.muted),
                        const SizedBox(width: 6),
                        Text('ЦВЕТОВЫЕ ТЕМЫ', style: _T.overline),
                      ]),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.9,
                        children: _heroThemes.map((theme) {
                          final isSelected =
                              !_isImagePath(_heroBg) && theme.id == _heroBg;
                          return _Press(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(ctx, theme.id);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: isSelected ? _Zal.lime : _Zal.line,
                                    width: isSelected ? 3 : 1),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [theme.top, theme.bottom],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            theme.accent.withOpacity(0.7),
                                            theme.accent.withOpacity(0)
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withOpacity(0.0),
                                            Colors.black.withOpacity(0.55),
                                          ],
                                          stops: const [0.4, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 6,
                                    top: 6,
                                    child: Text(
                                      theme.emoji,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                  Positioned(
                                    left: 6,
                                    right: 6,
                                    bottom: 6,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            theme.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              color: Colors.white,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          Container(
                                            width: 14,
                                            height: 14,
                                            decoration: const BoxDecoration(
                                              color: _Zal.lime,
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              Icons.check_rounded,
                                              color: _Zal.forest,
                                              size: 9,
                                            ),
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
                      const SizedBox(height: 20),
                      Row(children: [
                        const Icon(Icons.landscape_rounded,
                            size: 13, color: _Zal.muted),
                        const SizedBox(width: 6),
                        Text('ФОТО ПРИРОДЫ', style: _T.overline),
                        const Spacer(),
                        Text('${_heroBackgrounds.length}',
                            style: _T.number.copyWith(
                                color: _Zal.muted, fontSize: 10)),
                      ]),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.82,
                        children: _heroBackgrounds.map((path) {
                          final isSelected =
                              _isImagePath(_heroBg) && _heroBg == path;
                          final label = _heroBgLabels[path] ?? '';
                          return _Press(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(ctx, path);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: isSelected ? _Zal.lime : _Zal.line,
                                    width: isSelected ? 3 : 1),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    path,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [_Zal.forest, _Zal.canvas],
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.image_not_supported_rounded,
                                        color: _Zal.muted,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withOpacity(0.0),
                                            Colors.black.withOpacity(0.55),
                                          ],
                                          stops: const [0.4, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 8,
                                    right: 8,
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
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          Container(
                                            width: 18,
                                            height: 18,
                                            decoration: const BoxDecoration(
                                              color: _Zal.lime,
                                              shape: BoxShape.circle,
                                            ),
                                            alignment: Alignment.center,
                                            child: const Icon(
                                              Icons.check_rounded,
                                              color: _Zal.forest,
                                              size: 12,
                                            ),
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null && result != _heroBg) {
      await _saveBg(result);
      if (mounted) {
        setState(() => _heroBg = result);
        HapticFeedback.lightImpact();
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════
  //  BASICS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildBasicsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              minLines: 1,
              style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Описание (необязательно)',
                hintStyle:
                GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: _numField(
                      label: 'Порций',
                      ctrl: _portionsCtrl,
                      icon: Icons.people_outline_rounded,
                      color: _Zal.blue,
                      softColor: _Zal.forest2)),
              const SizedBox(width: 8),
              Expanded(
                  child: _numField(
                      label: 'Подготовка',
                      ctrl: _prepTimeCtrl,
                      icon: Icons.timer_outlined,
                      color: _Zal.sage,
                      softColor: _Zal.forest2)),
              const SizedBox(width: 8),
              Expanded(
                  child: _numField(
                      label: 'Готовка',
                      ctrl: _cookTimeCtrl,
                      icon: Icons.local_fire_department_outlined,
                      color: _Zal.peach,
                      softColor: _Zal.forest2)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _numField({
    required String label,
    required TextEditingController ctrl,
    required IconData icon,
    required Color color,
    required Color softColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.line, width: 1),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Text(label.toUpperCase(),
                  style: _T.overline.copyWith(color: color, fontSize: 9)),
            ]),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: _T.number.copyWith(color: _Zal.ink, fontSize: 17),
              decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero),
            ),
          ]),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  INGREDIENTS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildIngredientsCard(NutritionProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          ..._ingredients.asMap().entries.map((e) => _ingredientTile(
            provider: provider,
            row: e.value,
            index: e.key,
          )),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _Press(
              onTap: () => _showAddIngredientSheet(provider),
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: _Zal.lime,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_rounded,
                          size: 18, color: _Zal.forest),
                      const SizedBox(width: 8),
                      Text('ДОБАВИТЬ ИНГРЕДИЕНТ',
                          style: GoogleFonts.inter(
                              color: _Zal.forest,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8)),
                    ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _ingredientTile({
    required NutritionProvider provider,
    required _IngredientRow row,
    required int index,
  }) {
    final product =
        provider.products.where((p) => p.id == row.productId).firstOrNull;
    final macros = product?.forGrams(row.grams);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _Zal.line),
              ),
              alignment: Alignment.center,
              child: Text(product?.categoryEmoji ?? '🍽️',
                  style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: _Zal.peachSoft,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: _Zal.peach.withOpacity(0.3))),
                          child: Text('${macros?.calories.round() ?? 0} ккал',
                              style: _T.number.copyWith(
                                  color: _Zal.peach, fontSize: 10)),
                        ),
                        const SizedBox(width: 6),
                        Text(
                            'Б${macros?.protein.toStringAsFixed(0) ?? 0} Ж${macros?.fat.toStringAsFixed(0) ?? 0} У${macros?.carbs.toStringAsFixed(0) ?? 0}',
                            style: _T.number.copyWith(
                                color: _Zal.muted, fontSize: 9)),
                      ]),
                    ])),
            _Press(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _ingredients.removeAt(index));
              },
              child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                      color: _Zal.roseSoft,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: _Zal.rose.withOpacity(0.3))),
                  child: const Icon(Icons.close_rounded,
                      size: 14, color: _Zal.rose)),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _Zal.line)),
              child: Text('${row.grams.round()} г',
                  style: _T.number.copyWith(
                      color: _Zal.ink, fontSize: 12)),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 8),
                  activeTrackColor: _Zal.peach,
                  inactiveTrackColor: _Zal.line,
                  thumbColor: _Zal.peach,
                  overlayColor: _Zal.peach.withOpacity(0.15),
                ),
                child: Slider(
                  value: row.grams.clamp(1.0, 1000.0),
                  min: 1,
                  max: 1000,
                  onChanged: (v) {
                    setState(() {
                      _ingredients[index] = row.copyWith(grams: v);
                    });
                  },
                ),
              ),
            ),
            SizedBox(
              width: 64,
              child: TextField(
                controller: TextEditingController(
                    text: row.grams.toStringAsFixed(0)),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                onChanged: (v) {
                  final n = double.tryParse(v);
                  if (n != null && n > 0) {
                    setState(() {
                      _ingredients[index] = row.copyWith(grams: n);
                    });
                  }
                },
                style: _T.number.copyWith(
                    color: _Zal.ink, fontSize: 12),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 6),
                  filled: true,
                  fillColor: _Zal.paper,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  STEPS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildStepsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: _Zal.peach.withOpacity(0.3)),
                  ),
                  child: Text('${_steps.length}',
                      style: _T.number.copyWith(
                          color: _Zal.peach, fontSize: 12)),
                ),
                const SizedBox(width: 8),
                Text(_stepsWord(_steps.length),
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500)),
                const Spacer(),
                if (_steps.isNotEmpty)
                  _Press(
                    onTap: _clearAllSteps,
                    child: Text('Очистить',
                        style: GoogleFonts.inter(
                            color: _Zal.rose,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
            if (_steps.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _Zal.peachSoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _Zal.peach.withOpacity(0.2)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.restaurant_menu_rounded,
                        color: _Zal.peach, size: 28),
                  ),
                  const SizedBox(height: 12),
                  Text('Добавь шаги приготовления',
                      style: _T.headline.copyWith(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Опиши процесс по порядку — так удобнее готовить',
                      textAlign: TextAlign.center,
                      style: _T.caption),
                ]),
              )
            else
              ..._steps.asMap().entries.map((e) => _stepTile(e.key, e.value)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _Press(
                onTap: _addStep,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _Zal.sage,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_rounded,
                            size: 18, color: _Zal.forest),
                        const SizedBox(width: 8),
                        Text(
                            _steps.isEmpty
                                ? 'ДОБАВИТЬ ПЕРВЫЙ ШАГ'
                                : 'ДОБАВИТЬ ШАГ',
                            style: GoogleFonts.inter(
                                color: _Zal.forest,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8)),
                      ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepTile(int index, RecipeStep step) {
    final ctrl = TextEditingController(text: step.text);
    final timerCtrl = TextEditingController(
        text: step.timerSec != null && step.timerSec! > 0
            ? _formatTimer(step.timerSec!)
            : '');
    final isLast = index == _steps.length - 1;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, isLast ? 8 : 4),
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 0),
              child: Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _Zal.peach,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text('${index + 1}',
                      style: _T.number.copyWith(
                          color: _Zal.forest, fontSize: 13)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Шаг ${index + 1}',
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
                if (index > 0)
                  _Press(
                    onTap: () => _moveStep(index, index - 1),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: const Icon(Icons.arrow_upward_rounded,
                          size: 14, color: _Zal.muted),
                    ),
                  ),
                if (index > 0) const SizedBox(width: 4),
                if (!isLast)
                  _Press(
                    onTap: () => _moveStep(index, index + 1),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: const Icon(Icons.arrow_downward_rounded,
                          size: 14, color: _Zal.muted),
                    ),
                  ),
                if (!isLast) const SizedBox(width: 4),
                _Press(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _steps.removeAt(index));
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _Zal.roseSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: _Zal.rose.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.close_rounded,
                        size: 14, color: _Zal.rose),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: TextField(
                controller: ctrl,
                maxLines: null,
                minLines: 2,
                onChanged: (v) {
                  setState(() {
                    _steps[index] = RecipeStep(
                      order: step.order,
                      text: v,
                      timerSec: step.timerSec,
                    );
                  });
                },
                style: GoogleFonts.inter(
                    color: _Zal.ink, fontSize: 13, height: 1.4),
                decoration: InputDecoration(
                  hintText: 'Опиши, что нужно сделать…',
                  hintStyle:
                  GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
                  filled: true,
                  fillColor: _Zal.paper,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _Zal.blue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: _Zal.blue.withOpacity(0.3)),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.timer_outlined,
                      size: 14, color: _Zal.blue),
                ),
                const SizedBox(width: 8),
                Text('Таймер:',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500)),
                const SizedBox(width: 6),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: timerCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    onChanged: (v) {
                      final secs = _parseTimer(v);
                      setState(() {
                        _steps[index] = RecipeStep(
                          order: step.order,
                          text: step.text,
                          timerSec: secs,
                        );
                      });
                    },
                    style: _T.number.copyWith(
                        color: _Zal.blue, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'мм:сс',
                      hintStyle: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 12),
                      filled: true,
                      fillColor: _Zal.paper,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text('(необязательно)',
                    style: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 10)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  void _addStep() {
    setState(() {
      _steps.add(RecipeStep(
        order: _steps.length + 1,
        text: '',
        timerSec: null,
      ));
    });
    HapticFeedback.selectionClick();
  }

  void _moveStep(int from, int to) {
    setState(() {
      final item = _steps.removeAt(from);
      _steps.insert(to, item);
      _renumberSteps();
    });
    HapticFeedback.selectionClick();
  }

  void _clearAllSteps() {
    if (_steps.isEmpty) return;
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Удалить все шаги?', style: _T.headline),
        content: Text('Это действие нельзя отменить', style: _T.body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Отмена', style: _T.body)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
            TextButton.styleFrom(foregroundColor: _Zal.rose),
            child: const Text('Удалить',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ).then((ok) {
      if (ok == true) setState(() => _steps.clear());
    });
  }

  void _renumberSteps() {
    for (int i = 0; i < _steps.length; i++) {
      _steps[i] = RecipeStep(
        order: i + 1,
        text: _steps[i].text,
        timerSec: _steps[i].timerSec,
      );
    }
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int? _parseTimer(String v) {
    if (v.trim().isEmpty) return null;
    if (v.contains(':')) {
      final parts = v.split(':');
      if (parts.length == 2) {
        final m = int.tryParse(parts[0]) ?? 0;
        final s = int.tryParse(parts[1]) ?? 0;
        final total = m * 60 + s;
        return total > 0 ? total : null;
      }
    }
    final min = int.tryParse(v);
    return min != null && min > 0 ? min * 60 : null;
  }

  String _stepsWord(int n) {
    if (n == 1) return 'шаг';
    if (n >= 2 && n <= 4) return 'шага';
    return 'шагов';
  }

  // ═══════════════════════════════════════════════════════════════
  //  LAB
  // ═══════════════════════════════════════════════════════════════
  Widget _buildLabCard(
      ({double cal, double pro, double fat, double carb, double grams})
      totals,
      NutritionProvider provider) {
    final calPct = _targetCalories > 0
        ? (totals.cal / _targetCalories).clamp(0.0, 1.5)
        : 0.0;
    final proPct = _targetProtein > 0
        ? (totals.pro / _targetProtein).clamp(0.0, 1.5)
        : 0.0;
    final calHit = calPct >= 0.85 && calPct <= 1.15;
    final proHit = proPct >= 0.85 && proPct <= 1.15;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.canvas]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: _Zal.forest2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _Zal.line)),
                    alignment: Alignment.center,
                    child: const Text('🧪',
                        style: TextStyle(fontSize: 18))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ЛАБОРАТОРИЯ',
                              style: _T.overline.copyWith(
                                  color: _Zal.peach)),
                          const SizedBox(height: 2),
                          Text('Попадание в цель',
                              style: _T.headline.copyWith(
                                  color: _Zal.ink, fontSize: 15)),
                        ])),
                if (calHit && proHit)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: _Zal.lime.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _Zal.lime.withOpacity(0.4))),
                    child: Text('✓ ИДЕАЛЬНО',
                        style: GoogleFonts.inter(
                            color: _Zal.limeDark,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6)),
                  ),
              ]),
              const SizedBox(height: 18),
              _labSlider(
                  label: 'Калории',
                  value: totals.cal,
                  target: _targetCalories,
                  unit: 'ккал',
                  color: _Zal.peach,
                  pct: calPct,
                  hit: calHit,
                  onChanged: (v) =>
                      setState(() => _targetCalories = v)),
              const SizedBox(height: 16),
              _labSlider(
                  label: 'Белок',
                  value: totals.pro,
                  target: _targetProtein,
                  unit: 'г',
                  color: _Zal.sage,
                  pct: proPct,
                  hit: proHit,
                  onChanged: (v) =>
                      setState(() => _targetProtein = v)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: _Zal.forest2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _Zal.line)),
                child: Row(children: [
                  const Text('💡', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          'Двигай граммы ингредиентов — КБЖУ пересчитается вживую',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic))),
                ]),
              ),
            ]),
      ),
    );
  }

  Widget _labSlider({
    required String label,
    required double value,
    required double target,
    required String unit,
    required Color color,
    required double pct,
    required bool hit,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(label,
                style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: hit
                      ? _Zal.lime.withOpacity(0.15)
                      : _Zal.forest2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: hit
                          ? _Zal.lime.withOpacity(0.4)
                          : _Zal.line)),
              child: Text('${value.round()} / ${target.round()} $unit',
                  style: _T.number.copyWith(
                      color: hit ? _Zal.limeDark : _Zal.ink,
                      fontSize: 11)),
            ),
          ]),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape:
              const RoundSliderThumbShape(enabledThumbRadius: 8),
              activeTrackColor: color,
              inactiveTrackColor: _Zal.line,
              thumbColor: Colors.white,
              overlayColor: color.withOpacity(0.2),
            ),
            child: Slider(
                value: target.clamp(50.0, 2000.0),
                min: 50,
                max: 2000,
                onChanged: onChanged),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: _Zal.line,
              valueColor:
              AlwaysStoppedAnimation(hit ? _Zal.limeDark : color),
            ),
          ),
        ]);
  }

  // ═══════════════════════════════════════════════════════════════
  //  DETAILS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildDetailsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: _Zal.yellow.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                            color: _Zal.yellow.withOpacity(0.3))),
                    alignment: Alignment.center,
                    child: const Text('⚖️',
                        style: TextStyle(fontSize: 16))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ужарка / уварка',
                              style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                          Text('Вес готового блюда (необязательно)',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 10)),
                        ])),
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _cookedWeightCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    style: _T.number.copyWith(
                        color: _Zal.ink, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'г',
                      hintStyle: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 12),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      filled: true,
                      fillColor: _Zal.forest2,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ]),
            ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  TAGS
  // ═══════════════════════════════════════════════════════════════
  Widget _buildTagsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: RecipeTags.all.map((tag) {
            final selected = _tags.contains(tag);
            return _Press(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  selected ? _tags.remove(tag) : _tags.add(tag);
                });
              },
              child: AnimatedContainer(
                duration: _reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? _Zal.peach : _Zal.forest2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: selected ? _Zal.peach : _Zal.line,
                      width: selected ? 1.5 : 1),
                ),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(RecipeTags.emoji(tag),
                          style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 5),
                      Text(RecipeTags.label(tag),
                          style: GoogleFonts.inter(
                              color: selected
                                  ? _Zal.forest
                                  : _Zal.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  BOTTOM BAR
  // ═══════════════════════════════════════════════════════════════
  Widget _buildBottomBar(NutritionProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        border: Border(top: BorderSide(color: _Zal.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () => _save(provider),
            style: ElevatedButton.styleFrom(
              backgroundColor: _Zal.lime,
              foregroundColor: _Zal.forest,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
              widget.existing == null
                  ? 'СОХРАНИТЬ РЕЦЕПТ'
                  : 'ОБНОВИТЬ',
              style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  ACTIONS
  // ═══════════════════════════════════════════════════════════════
  Future<void> _showAddIngredientSheet(
      NutritionProvider provider) async {
    final selected = await showModalBottomSheet<FoodProduct>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _IngredientPickerSheet(provider: provider),
    );
    if (selected != null) {
      setState(() {
        _ingredients.add(_IngredientRow(
          id: _uuid.v4(),
          productId: selected.id,
          name: selected.name,
          grams: 100,
        ));
      });
    }
  }

  Future<void> _showDifficultyPicker() async {
    await showModalBottomSheet<RecipeDifficulty>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Center(
                child: Container(
                    width: 38,
                    height: 5,
                    decoration: BoxDecoration(
                        color: _Zal.line,
                        borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Text('Сложность', style: _T.title2),
                const Spacer(),
                _Press(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                            color: _Zal.forest2,
                            shape: BoxShape.circle,
                            border: Border.all(color: _Zal.line)),
                        child: const Icon(Icons.close_rounded,
                            size: 14, color: _Zal.muted))),
              ]),
            ),
            const SizedBox(height: 12),
            ...RecipeDifficulty.values.map((d) {
              final selected = d == _difficulty;
              return _Press(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _difficulty = d);
                  Navigator.pop(ctx);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: selected ? _Zal.peachSoft : _Zal.forest2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected ? _Zal.peach : _Zal.line,
                        width: selected ? 1.5 : 1),
                  ),
                  child: Row(children: [
                    Text(d.emoji,
                        style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(d.displayName,
                                  style: GoogleFonts.inter(
                                      color: _Zal.ink,
                                      fontSize: 14,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w500)),
                              const SizedBox(height: 2),
                              Text(_difficultyDescription(d),
                                  style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: 11)),
                            ])),
                    if (selected)
                      const Icon(Icons.check_circle_rounded,
                          size: 20, color: _Zal.peach),
                  ]),
                ),
              );
            }),
          ]),
        ),
      ),
    );
  }

  Future<void> _save(NutritionProvider provider) async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Введи название рецепта',
            style: GoogleFonts.inter(
                color: _Zal.ink, fontWeight: FontWeight.w600)),
        backgroundColor: _Zal.rose,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
      ));
      return;
    }
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Добавь хотя бы один ингредиент',
            style: GoogleFonts.inter(
                color: _Zal.ink, fontWeight: FontWeight.w600)),
        backgroundColor: _Zal.rose,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
      ));
      return;
    }

    _renumberSteps();
    final cleanSteps =
    _steps.where((s) => s.text.trim().isNotEmpty).toList();
    for (int i = 0; i < cleanSteps.length; i++) {
      cleanSteps[i] = RecipeStep(
        order: i + 1,
        text: cleanSteps[i].text.trim(),
        timerSec: cleanSteps[i].timerSec,
      );
    }

    final template = MealTemplate(
      id: widget.existing?.id ?? _uuid.v4(),
      name: name,
      description:
      _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      items: _ingredients
          .map((r) => MealTemplateItem(
        productId: r.productId,
        grams: r.grams,
        name: r.name,
      ))
          .toList(),
      steps: cleanSteps,
      portions: int.tryParse(_portionsCtrl.text) ?? 1,
      cookedWeight: double.tryParse(_cookedWeightCtrl.text),
      prepTimeMin: int.tryParse(_prepTimeCtrl.text),
      cookTimeMin: int.tryParse(_cookTimeCtrl.text),
      difficulty: _difficulty,
      tags: _tags.toList(),
    );

    await provider.saveTemplate(template);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          widget.existing == null
              ? '✅ Рецепт сохранён'
              : '✅ Рецепт обновлён',
          style: GoogleFonts.inter(
              color: _Zal.ink, fontWeight: FontWeight.w600)),
      backgroundColor: _Zal.forest2,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
    ));
    Navigator.pop(context);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  INGREDIENT ROW MODEL
// ═══════════════════════════════════════════════════════════════════
class _IngredientRow {
  final String id;
  final String productId;
  final String name;
  final double grams;
  _IngredientRow(
      {required this.id,
        required this.productId,
        required this.name,
        required this.grams});
  _IngredientRow copyWith({double? grams}) => _IngredientRow(
      id: id,
      productId: productId,
      name: name,
      grams: grams ?? this.grams);
}

// ═══════════════════════════════════════════════════════════════════
//  INGREDIENT PICKER SHEET
// ═══════════════════════════════════════════════════════════════════
class _IngredientPickerSheet extends StatefulWidget {
  final NutritionProvider provider;
  const _IngredientPickerSheet({required this.provider});
  @override
  State<_IngredientPickerSheet> createState() =>
      _IngredientPickerSheetState();
}

class _IngredientPickerSheetState
    extends State<_IngredientPickerSheet> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final products = _query.isEmpty
        ? widget.provider.products.take(50).toList()
        : widget.provider.searchProducts(_query).take(50).toList();
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius:
        const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: _Zal.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
              width: 38,
              height: 5,
              decoration: BoxDecoration(
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: _Zal.peachSoft,
                      borderRadius: BorderRadius.circular(11)),
                  alignment: Alignment.center,
                  child: const Icon(Icons.restaurant_menu_rounded,
                      color: _Zal.peach, size: 19)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Выбери продукт',
                            style: _T.title2.copyWith(fontSize: 17)),
                        Text('${products.length} в базе',
                            style: _T.caption),
                      ])),
              _Press(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                          color: _Zal.forest2,
                          shape: BoxShape.circle,
                          border: Border.all(color: _Zal.line)),
                      child: const Icon(Icons.close_rounded,
                          size: 16, color: _Zal.muted))),
            ]),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Поиск продукта...',
                hintStyle:
                GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: _Zal.muted, size: 18),
                filled: true,
                fillColor: _Zal.forest2,
                contentPadding:
                const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: products.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final p = products[i];
                return _Press(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(context, p);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _Zal.forest2,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Row(children: [
                      Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: _Zal.paper,
                              borderRadius:
                              BorderRadius.circular(12),
                              border:
                              Border.all(color: _Zal.line)),
                          alignment: Alignment.center,
                          child: Text(p.categoryEmoji,
                              style:
                              const TextStyle(fontSize: 18))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: _Zal.peachSoft,
                                      borderRadius:
                                      BorderRadius.circular(6),
                                      border: Border.all(
                                          color: _Zal.peach
                                              .withOpacity(0.3))),
                                  child: Text(
                                      '${p.calories.round()} ккал / 100г',
                                      style: _T.number.copyWith(
                                          color: _Zal.peach,
                                          fontSize: 10)),
                                ),
                              ])),
                      Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                              color: _Zal.peach.withOpacity(0.12),
                              borderRadius:
                              BorderRadius.circular(9),
                              border: Border.all(
                                  color: _Zal.peach
                                      .withOpacity(0.3))),
                          child: const Icon(Icons.add_rounded,
                              size: 16, color: _Zal.peach)),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  HELPERS
// ═══════════════════════════════════════════════════════════════════
Widget _sectionLabel(String text, IconData icon) {
  return SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(_padH, 24, _padH, 10),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: _Zal.forest2,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _Zal.line)),
          child: Icon(icon, size: 12, color: _Zal.muted),
        ),
        const SizedBox(width: 8),
        Text(text.toUpperCase(),
            style: _T.overline.copyWith(color: _Zal.muted, fontSize: 11)),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: _Zal.line)),
      ]),
    ),
  );
}

class _Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Press({required this.child, this.onTap});
  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive ? (_) => _set(true) : null,
      onTapUp: interactive ? (_) => _set(false) : null,
      onTapCancel: interactive ? () => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: widget.child,
    );
    if (!interactive) return child;
    return AnimatedScale(
      scale: _down ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutBack,
      child: child,
    );
  }
}
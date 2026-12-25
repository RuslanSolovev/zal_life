import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:zal_life/theme/zal_theme.dart';
import 'package:zal_life/theme/zal_theme_switch.dart';
import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';
import '../../providers/wellness_provider.dart';
import '../widgets/product_knowledge_sheet.dart';
import 'recipe_editor_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE — FOOD LIBRARY (PRODUCTS × RECIPES)
// Одна тема, одна шапка, один визуальный язык для обеих вкладок.
// Блюдо попадает в дневник ЦЕЛИКОМ: одна группа templateId,
// которая раскрывается в список ингредиентов.
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paper2 => Zal.paperAlt;
  static Color get paperSoft => Zal.paperSoft;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get faint => Zal.muted.withOpacity(0.62);
  static Color get line => Zal.line;
  static Color get lime => Zal.lime;
  static Color get limeSoft => Zal.sageSoft;
  static Color get orange => Zal.peach;
  static Color get orangeSoft => Zal.peachSoft;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get rose => Zal.rose;
  static Color get roseSoft => Color.lerp(Zal.paper, Zal.rose, 0.14)!;
  static Color get yellow => Zal.yellow;
  static Color get blue => Zal.blue;
}

class _Type {
  static TextStyle display(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    height: 1.05,
    color: _Zal.ink,
  );

  static TextStyle title(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.55,
    height: 1.1,
    color: _Zal.ink,
  );

  static TextStyle heading(double size) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    color: _Zal.ink,
  );

  static TextStyle body(double size) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: _Zal.ink,
  );

  static TextStyle muted(double size) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: _Zal.muted,
  );

  static TextStyle overline({
    Color? color,
    double size = 9,
    double spacing = 1.5,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: spacing,
        color: color ?? _Zal.muted,
      );

  static TextStyle number(double size, {Color? color, double spacing = -0.8}) =>
      GoogleFonts.manrope(
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: spacing,
        color: color ?? _Zal.ink,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      );
}

enum FoodSortMode { name, caloriesAsc, caloriesDesc, proteinDesc }
enum RecipeSortMode { name, caloriesDesc, caloriesAsc, proteinDesc, recent }

// ═══════════════════════════════════════════════════════════════════
// SHARED HELPERS
// ═══════════════════════════════════════════════════════════════════

typedef _Macros = ({double cal, double pro, double fat, double carb});

FoodProduct? _productById(NutritionProvider provider, String id) {
  for (final product in provider.products) {
    if (product.id == id) return product;
  }
  return null;
}

_Macros _templateMacros(NutritionProvider provider, MealTemplate template) {
  if (template.calories > 0 || template.protein > 0) {
    return (
    cal: template.calories,
    pro: template.protein,
    fat: template.fat,
    carb: template.carbs,
    );
  }
  double cal = 0, pro = 0, fat = 0, carb = 0;
  for (final item in template.items) {
    final product = _productById(provider, item.productId);
    if (product == null) continue;
    final macros = product.forGrams(item.grams);
    cal += macros.calories;
    pro += macros.protein;
    fat += macros.fat;
    carb += macros.carbs;
  }
  return (cal: cal, pro: pro, fat: fat, carb: carb);
}

double _templateTotalGrams(MealTemplate template) {
  if (template.totalGrams > 0) return template.totalGrams;
  return template.items.fold<double>(0, (sum, item) => sum + item.grams);
}

int _safePortions(MealTemplate template) =>
    template.portions > 0 ? template.portions : 1;

String _plural(int n, String one, String few, String many) {
  final mod100 = n % 100;
  final mod10 = n % 10;
  if (mod100 >= 11 && mod100 <= 14) return many;
  if (mod10 == 1) return one;
  if (mod10 >= 2 && mod10 <= 4) return few;
  return many;
}

String _dishesWord(int n) => _plural(n, 'блюдо', 'блюда', 'блюд');
String _productWord(int n) => _plural(n, 'продукт', 'продукта', 'продуктов');
String _ingredientsWord(int n) =>
    _plural(n, 'ингредиент', 'ингредиента', 'ингредиентов');
String _additionsWord(int n) =>
    _plural(n, 'добавление', 'добавления', 'добавлений');

String _fmtPortions(double value) {
  if (value == value.roundToDouble()) return '${value.round()}';
  return value.toStringAsFixed(1).replaceAll('.', ',');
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

Widget _sheetGrabber() => Container(
  width: 39,
  height: 5,
  decoration: BoxDecoration(
    color: _Zal.line,
    borderRadius: BorderRadius.circular(10),
  ),
);

void _zalSnack(
    ScaffoldMessengerState messenger, {
      required String message,
      String? actionLabel,
      VoidCallback? onAction,
      Color? actionColor,
    }) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: GoogleFonts.inter(
          color: _Zal.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: _Zal.paper2,
      duration: const Duration(seconds: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
        label: actionLabel,
        textColor: actionColor ?? _Zal.lime,
        onPressed: onAction,
      )
          : null,
    ),
  );
}

// ───────────────────────────────────────────────────────────────────
// DISH → DIARY
// ───────────────────────────────────────────────────────────────────

typedef _DiaryAddResult = ({
List<String> addedIds,
int resolved,
int total,
String groupId,
});

Future<_DiaryAddResult> _addTemplateToDiary({
  required NutritionProvider provider,
  required MealTemplate template,
  required double portions,
  required MealType meal,
  required DateTime date,
}) async {
  final factor = portions / _safePortions(template);
  final groupId = 'dish_${DateTime.now().microsecondsSinceEpoch}';
  final beforeIds =
  provider.getEntriesForDate(date).map((entry) => entry.id).toSet();
  var resolved = 0;
  for (final item in template.items) {
    final product = _productById(provider, item.productId);
    if (product == null) continue;
    resolved++;
    final grams = item.grams * factor;
    if (grams <= 0) continue;
    await provider.addEntry(
      product: product,
      grams: grams,
      mealType: meal,
      date: date,
      templateId: groupId,
      templateName: template.name,
    );
  }
  final after = provider.getEntriesForDate(date);
  final addedIds = after
      .where((entry) => !beforeIds.contains(entry.id))
      .map((entry) => entry.id)
      .toList();
  return (
  addedIds: addedIds,
  resolved: resolved,
  total: template.items.length,
  groupId: groupId,
  );
}

typedef _DishDiaryInfo = ({
double grams,
double portions,
double calories,
int additions,
});

_DishDiaryInfo _dishInDiary(
    NutritionProvider provider,
    MealTemplate template,
    DateTime date,
    ) {
  var grams = 0.0;
  var calories = 0.0;
  final groups = <String>{};
  for (final entry in provider.getEntriesForDate(date)) {
    final groupId = entry.templateId;
    if (entry.templateName != template.name) continue;
    if (groupId == null || groupId.isEmpty) continue;
    grams += entry.grams;
    calories += entry.calories;
    groups.add(groupId);
  }
  final totalGrams = _templateTotalGrams(template);
  final portions = totalGrams > 0
      ? grams / totalGrams * _safePortions(template)
      : 0.0;
  return (
  grams: grams,
  portions: portions,
  calories: calories,
  additions: groups.length,
  );
}

Map<String, double> _dishGramsByDate(
    NutritionProvider provider, DateTime date) {
  final map = <String, double>{};
  for (final entry in provider.getEntriesForDate(date)) {
    final name = entry.templateName;
    final groupId = entry.templateId;
    if (name == null || name.isEmpty) continue;
    if (groupId == null || groupId.isEmpty) continue;
    map[name] = (map[name] ?? 0) + entry.grams;
  }
  return map;
}

// ═══════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════

class _Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool haptic;

  const _Press({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.haptic = true,
  });

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null || widget.onLongPress != null;
    final content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive ? (_) => _setDown(true) : null,
      onTapUp: interactive ? (_) => _setDown(false) : null,
      onTapCancel: interactive ? () => _setDown(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
        if (widget.haptic) HapticFeedback.selectionClick();
        widget.onTap!();
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
        if (widget.haptic) HapticFeedback.mediumImpact();
        widget.onLongPress!();
      },
      child: widget.child,
    );

    if (!interactive ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
      return content;
    }

    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: content,
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  final String title;

  const _LibraryHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            if (canPop) ...[
              _Press(
                onTap: () => Navigator.maybePop(context),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 16,
                    color: _Zal.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ZAL LIFE  /  NUTRITION',
                    style: _Type.overline(size: 8, spacing: 1.15),
                  ),
                  const SizedBox(height: 1),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                    child: Text(
                      title,
                      key: ValueKey(title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 15,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const ZalThemeToggle(size: 34),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 55,
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: focused ? _Zal.lime.withOpacity(0.55) : _Zal.line,
            width: focused ? 1.3 : 1,
          ),
          boxShadow: focused
              ? [
            BoxShadow(
              color: _Zal.lime.withOpacity(0.055),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          ]
              : null,
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(
              Icons.search_rounded,
              size: 20,
              color: focused ? _Zal.lime : _Zal.muted,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                onChanged: widget.onChanged,
                textInputAction: TextInputAction.search,
                cursorColor: _Zal.lime,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: GoogleFonts.inter(
                    color: _Zal.faint,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (widget.controller.text.isNotEmpty)
              _Press(
                onTap: widget.onClear,
                child: SizedBox(
                  width: 45,
                  height: 48,
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: _Zal.muted,
                  ),
                ),
              )
            else
              const SizedBox(width: 14),
          ],
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? _Zal.lime.withOpacity(0.08) : _Zal.paper,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: active ? _Zal.lime.withOpacity(0.45) : _Zal.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, color: _Zal.lime, size: 15),
            const SizedBox(width: 7),
            Text(
              label,
              style: GoogleFonts.inter(
                color: active ? _Zal.lime : _Zal.ink,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionHeading extends StatelessWidget {
  final String overline;
  final String title;
  final String subtitle;
  final String sortLabel;
  final bool sortActive;
  final VoidCallback onSort;
  final VoidCallback? onReset;

  const _CollectionHeading({
    required this.overline,
    required this.title,
    required this.subtitle,
    required this.sortLabel,
    required this.sortActive,
    required this.onSort,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 18, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(overline, style: _Type.overline(color: _Zal.lime)),
                const SizedBox(height: 5),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _Type.title(23),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _Type.muted(10),
                ),
              ],
            ),
          ),
          if (onReset != null) ...[
            _Press(
              onTap: onReset,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Text(
                  'СБРОС',
                  style: _Type.overline(color: _Zal.lime, size: 9),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          _SortChip(label: sortLabel, active: sortActive, onTap: onSort),
        ],
      ),
    );
  }
}

class _SortOption<T> {
  final T value;
  final String title;
  final String subtitle;
  final IconData icon;

  const _SortOption(this.value, this.title, this.subtitle, this.icon);
}

void _showSortSheet<T>(
    BuildContext context, {
      required T current,
      required List<_SortOption<T>> options,
      required ValueChanged<T> onSelected,
    }) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _sheetGrabber()),
                const SizedBox(height: 19),
                Text('Сортировка', style: _Type.title(23)),
                const SizedBox(height: 4),
                Text('Как упорядочить список', style: _Type.muted(12)),
                const SizedBox(height: 15),
                ...options.map((option) {
                  final selected = option.value == current;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _Press(
                      onTap: () {
                        Navigator.pop(sheetContext);
                        onSelected(option.value);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? _Zal.lime.withOpacity(0.08)
                              : _Zal.paper,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: selected
                                ? _Zal.lime.withOpacity(0.4)
                                : _Zal.line,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              option.icon,
                              size: 19,
                              color: selected ? _Zal.lime : _Zal.muted,
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.title,
                                    style: GoogleFonts.inter(
                                      color: _Zal.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    option.subtitle,
                                    style: _Type.muted(10),
                                  ),
                                ],
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: _Zal.lime,
                                size: 19,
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
    },
  );
}

class _MealRail extends StatelessWidget {
  final MealType selected;
  final ValueChanged<MealType> onSelect;

  const _MealRail({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 49,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: MealType.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final meal = MealType.values[index];
          final isSelected = meal == selected;
          return _Press(
            onTap: () => onSelect(meal),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected ? _Zal.lime.withOpacity(0.11) : _Zal.paper,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color:
                  isSelected ? _Zal.lime.withOpacity(0.45) : _Zal.line,
                ),
              ),
              child: Center(
                child: Text(
                  '${meal.emoji} ${meal.displayName}',
                  style: GoogleFonts.inter(
                    color: isSelected ? _Zal.lime : _Zal.muted,
                    fontSize: 12,
                    fontWeight:
                    isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiveMacros extends StatelessWidget {
  final String title;
  final double cal;
  final double pro;
  final double fat;
  final double carb;

  const _LiveMacros({
    required this.title,
    required this.cal,
    required this.pro,
    required this.fat,
    required this.carb,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _Type.overline(color: _Zal.lime)),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat('ККАЛ', cal.round().toString(), _Zal.lime),
              _stat('БЕЛКИ', pro.toStringAsFixed(1), _Zal.sage),
              _stat('ЖИРЫ', fat.toStringAsFixed(1), _Zal.yellow),
              _stat('УГЛЕВ.', carb.toStringAsFixed(1), _Zal.rose),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              value,
              key: ValueKey(value),
              style: _Type.number(16, color: color),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: _Type.overline(size: 8)),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Press(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? _Zal.lime.withOpacity(0.12) : _Zal.paper,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? _Zal.lime.withOpacity(0.4) : _Zal.line,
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
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final String index;

  const _SectionLabel({required this.title, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: _Type.overline(color: _Zal.ink)),
        const Spacer(),
        Text(index, style: _Type.overline()),
      ],
    );
  }
}

class _PortionStepper extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const _PortionStepper({required this.value, required this.onChanged});

  static const double minValue = 0.5;
  static const double maxValue = 12;
  static const double step = 0.5;

  @override
  Widget build(BuildContext context) {
    final canMinus = value > minValue;
    final canPlus = value < maxValue;

    return Container(
      width: 112,
      height: 49,
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _Zal.lime.withOpacity(0.42)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Press(
              onTap: canMinus ? () => onChanged(value - step) : null,
              child: SizedBox(
                height: 49,
                child: Icon(
                  Icons.remove_rounded,
                  size: 18,
                  color: canMinus ? _Zal.lime : _Zal.faint,
                ),
              ),
            ),
          ),
          Container(width: 1, height: 24, color: _Zal.line),
          Expanded(
            child: _Press(
              onTap: canPlus ? () => onChanged(value + step) : null,
              child: SizedBox(
                height: 49,
                child: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: canPlus ? _Zal.lime : _Zal.faint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateBar extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CreateBar({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          decoration: BoxDecoration(
            color: _Zal.canvas.withOpacity(0.94),
            border: Border(top: BorderSide(color: _Zal.line)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 56,
              child: _Press(
                haptic: false,
                onTap: onTap,
                child: Container(
                  decoration: BoxDecoration(
                    color: _Zal.lime,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_rounded, color: _Zal.canvas, size: 21),
                      const SizedBox(width: 9),
                      Text(
                        label,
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
}

class _PrimaryPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PrimaryPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        decoration: BoxDecoration(
          color: _Zal.lime,
          borderRadius: BorderRadius.circular(30),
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
}

class _SecondaryPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SecondaryPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _Press(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(30),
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
}

class _ShimmerBox extends StatefulWidget {
  final double height;

  const _ShimmerBox({this.height = 85});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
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
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment(x - 0.6, 0),
                end: Alignment(x + 0.6, 0),
                colors: [_Zal.paper, _Zal.paper2, _Zal.paper],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MAIN SCREEN — ОБЩАЯ ШАПКА + ВКЛАДКИ
// ═══════════════════════════════════════════════════════════════════

class FoodLibraryScreen extends StatefulWidget {
  final int initialTab;
  final bool isDark;
  final DateTime? date;
  final MealType? initialMeal;
  final FoodProduct? preselectedProduct;

  const FoodLibraryScreen({
    super.key,
    this.initialTab = 0,
    this.isDark = true,
    this.date,
    this.initialMeal,
    this.preselectedProduct,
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
      initialIndex: widget.initialTab.clamp(0, 1).toInt(),
    );
    _tab.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tab.indexIsChanging && mounted) setState(() {});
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
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _LibraryHeader(
              title: _tab.index == 0 ? 'Продукты' : 'Мои блюда',
            ),
            _tabs(),
            Expanded(
              child: TabBarView(
                controller: _tab,
                physics: const BouncingScrollPhysics(),
                children: [
                  FoodSearchContent(
                    date: widget.date,
                    initialMeal: widget.initialMeal,
                    preselectedProduct: widget.preselectedProduct,
                  ),
                  _RecipeLibraryTab(
                    date: widget.date,
                    initialMeal: widget.initialMeal,
                  ),
                ],
              ),
            ),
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
          color: _Zal.paper,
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
                      color: _Zal.paperSoft,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _Zal.line),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _tabButton('Продукты', '01', 0, Icons.eco_outlined),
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

  Widget _tabButton(String title, String index, int tabIndex, IconData icon) {
    final selected = _tab.index == tabIndex;
    return Expanded(
      child: _Press(
        onTap: () => _tab.animateTo(tabIndex),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? _Zal.lime : _Zal.faint,
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: selected ? _Zal.ink : _Zal.muted,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  index,
                  style: _Type.number(
                    9,
                    color: selected ? _Zal.lime : _Zal.faint,
                    spacing: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Отдельный экран каталога (для старых маршрутов) — та же общая шапка.
class FoodSearchScreen extends StatelessWidget {
  final bool isDark;

  const FoodSearchScreen({super.key, this.isDark = true});

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: const [
            _LibraryHeader(title: 'Продукты'),
            Expanded(child: FoodSearchContent()),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRODUCTS TAB — без собственной шапки
// ═══════════════════════════════════════════════════════════════════

class FoodSearchContent extends StatefulWidget {
  final DateTime? date;
  final MealType? initialMeal;
  final FoodProduct? preselectedProduct;

  const FoodSearchContent({
    super.key,
    this.date,
    this.initialMeal,
    this.preselectedProduct,
  });

  @override
  State<FoodSearchContent> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchContent> {
  final _searchCtrl = TextEditingController();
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

  DateTime get _date => widget.date ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _initialLoad = false);
    });
    final preselected = widget.preselectedProduct;
    if (preselected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showProductSheet(preselected);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchCtrl.dispose();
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

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final wellness = context.read<WellnessProvider>();
    final products = _filtered(provider);
    final categories = _categories(provider.products);
    final hasFavorites = provider.products.any((p) => p.isFavorite);
    final hasSeasonal = provider.products.any((p) => wellness.isInSeason(p));
    final nowEntries = provider.getEntriesForDate(_date);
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
            SliverToBoxAdapter(
              child: _buildFilteredIntro(products.length, filterActive),
            ),
            SliverToBoxAdapter(
              child: _SearchField(
                controller: _searchCtrl,
                hint: 'Продукт, ингредиент, название…',
                onChanged: _onSearchChanged,
                onClear: _clearSearch,
              ),
            ),
            SliverToBoxAdapter(
              child: _buildCategoryRail(
                categories,
                hasFavorites: hasFavorites,
                hasSeasonal: hasSeasonal,
              ),
            ),
            SliverToBoxAdapter(
              child: _CollectionHeading(
                overline:
                filterActive ? 'ВЫБРАННАЯ КОЛЛЕКЦИЯ' : 'КРУГОВОЙ КАТАЛОГ',
                title: filterActive ? 'Найдено' : 'Выбирай продукты',
                subtitle: filterActive
                    ? '${products.length} ${_productWord(products.length)} найдено'
                    : '${products.length} ${_productWord(products.length)} в каталоге',
                sortLabel: _sortLabel(_sortMode),
                sortActive: _sortMode != FoodSortMode.name,
                onSort: _showSort,
                onReset: filterActive ? _clearAllFilters : null,
              ),
            ),
            if (showShimmer)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                sliver: SliverGrid(
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 17,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 174,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (_, __) => const _ShimmerBox(height: 130),
                    childCount: 9,
                  ),
                ),
              )
            else if (products.isEmpty)
              SliverToBoxAdapter(child: _buildEmpty())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(17, 0, 17, 0),
                sliver: SliverGrid(
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 17,
                    mainAxisExtent: 174,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final product = products[index];
                      return KeyedSubtree(
                        key: ValueKey('product_${product.id}'),
                        child: _staggered(
                          index,
                          _buildRoundProduct(product, inDiary, wellness, index),
                        ),
                      );
                    },
                    childCount: products.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 130)),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: RepaintBoundary(
            child: _CreateBar(
              label: 'СВОЙ ПРОДУКТ',
              onTap: () {
                HapticFeedback.mediumImpact();
                _showCustomProductSheet();
              },
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // INTRO — минимальное
  // ─────────────────────────────────────────────────────────────────

  Widget _buildFilteredIntro(int count, bool filterActive) {
    final title = _query.isNotEmpty
        ? 'Результаты поиска'
        : _favoritesOnly
        ? 'Твоя коллекция'
        : _seasonalOnly
        ? 'Сейчас в сезоне'
        : _selectedCategory != null
        ? _catName(_selectedCategory!)
        : 'Каталог продуктов';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOOD ATLAS  /  КАТАЛОГ',
            style: _Type.overline(color: _Zal.lime),
          ),
          const SizedBox(height: 8),
          Text(title, style: _Type.display(29)),
          const SizedBox(height: 5),
          Text(
            '$count ${_productWord(count)} найдено',
            style: _Type.muted(12),
          ),
        ],
      ),
    );
  }

  String _formatCount(int value) =>
      value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}K' : '$value';

  // ─────────────────────────────────────────────────────────────────
  // CATEGORY RAIL
  // ─────────────────────────────────────────────────────────────────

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
                Text('РАЗДЕЛЫ', style: _Type.overline()),
                const Spacer(),
                Text('ПРОЛИСТАЙ →', style: _Type.overline()),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 119,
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
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _favoritesOnly = false;
                    _seasonalOnly = false;
                  }),
                ),
                if (hasFavorites)
                  _categoryTile(
                    title: 'Избранное',
                    subtitle: 'Твоя подборка',
                    emoji: '♡',
                    selected: _favoritesOnly,
                    accent: _Zal.rose,
                    onTap: () => setState(() {
                      _favoritesOnly = !_favoritesOnly;
                      if (_favoritesOnly) {
                        _selectedCategory = null;
                        _seasonalOnly = false;
                      }
                    }),
                  ),
                if (hasSeasonal)
                  _categoryTile(
                    title: 'Сезон',
                    subtitle: 'Время урожая',
                    emoji: '✿',
                    selected: _seasonalOnly,
                    accent: _Zal.sage,
                    onTap: () => setState(() {
                      _seasonalOnly = !_seasonalOnly;
                      if (_seasonalOnly) {
                        _favoritesOnly = false;
                        _selectedCategory = null;
                      }
                    }),
                  ),
                ...categories.map((category) {
                  final selected = _selectedCategory == category;
                  return _categoryTile(
                    title: _catName(category),
                    subtitle: 'Открыть раздел',
                    emoji: _categoryEmoji(category),
                    selected: selected,
                    accent: _categoryAccent(category),
                    onTap: () => setState(() {
                      _selectedCategory = selected ? null : category;
                      _favoritesOnly = false;
                      _seasonalOnly = false;
                    }),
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
      padding: const EdgeInsets.only(right: 10),
      child: _Press(
        onTap: onTap,
        child: AnimatedContainer(
          duration: _dur(180),
          width: 145,
          padding: const EdgeInsets.fromLTRB(14, 11, 13, 10),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(0.11) : _Zal.paper,
            borderRadius: BorderRadius.circular(27),
            border: Border.all(
              color: selected ? accent.withOpacity(0.48) : _Zal.line,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      emoji,
                      style: TextStyle(
                        color: accent,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.arrow_outward_rounded
                        : Icons.north_east_rounded,
                    size: 14,
                    color: selected ? accent : _Zal.muted,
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
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // ROUND PRODUCT GRID
  // ─────────────────────────────────────────────────────────────────

  Widget _buildRoundProduct(
      FoodProduct product,
      Map<String, double> inDiary,
      WellnessProvider wellness,
      int index,
      ) {
    final added = inDiary[product.id] ?? 0;
    final seasonal = wellness.isInSeason(product);
    final accent = _categoryAccent(product.category);

    return LayoutBuilder(
      builder: (context, constraints) {
        final circleSize = constraints.maxWidth;
        return _Press(
          onTap: () => _showProductSheet(product),
          onLongPress: () => _toggleFavorite(product),
          child: Column(
            children: [
              SizedBox(
                width: circleSize,
                height: circleSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: _dur(200),
                      width: circleSize,
                      height: circleSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.lerp(
                          _Zal.paper,
                          accent.withOpacity(0.13),
                          index % 4 == 0 ? 0.75 : 0.35,
                        ),
                        border: Border.all(
                          color: product.isFavorite
                              ? _Zal.rose.withOpacity(0.55)
                              : accent.withOpacity(0.24),
                          width: product.isFavorite ? 1.5 : 1,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: seasonal ? _Zal.sage : accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      left: 10,
                      child: Icon(
                        product.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.circle,
                        size: product.isFavorite ? 13 : 4,
                        color: product.isFavorite
                            ? _Zal.rose
                            : accent.withOpacity(0.45),
                      ),
                    ),
                    Text(
                      product.categoryEmoji.isNotEmpty
                          ? product.categoryEmoji
                          : _categoryEmoji(product.category),
                      style: TextStyle(fontSize: circleSize * 0.39, height: 1),
                    ),
                    Positioned(
                      bottom: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.canvas.withOpacity(0.76),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _Zal.line.withOpacity(0.8),
                          ),
                        ),
                        child: Text(
                          '${product.calories.round()} ккал',
                          style: GoogleFonts.manrope(
                            color: _Zal.lime,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (added > 0)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: _Zal.sage,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            color: _Zal.canvas,
                            size: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(
                product.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _tinyMacro('Б', product.protein, _Zal.sage),
                  const SizedBox(width: 6),
                  _tinyMacro('Ж', product.fat, _Zal.yellow),
                  const SizedBox(width: 6),
                  _tinyMacro('У', product.carbs, _Zal.rose),
                ],
              ),
              if (added > 0) ...[
                const SizedBox(height: 4),
                Text(
                  'В дневнике · ${added.round()} г',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tinyMacro(String label, double value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: color,
            fontSize: 8,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          value.toStringAsFixed(0),
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void _toggleFavorite(FoodProduct product) {
    final provider = context.read<NutritionProvider>();
    final wasFavorite = product.isFavorite;
    provider.toggleFavorite(product.id);
    _zalSnack(
      ScaffoldMessenger.of(context),
      message: wasFavorite ? 'Убрано из избранного' : 'Добавлено в избранное',
      actionLabel: 'Отменить',
      onAction: () {
        HapticFeedback.heavyImpact();
        provider.toggleFavorite(product.id);
      },
    );
  }

  Widget _staggered(int index, Widget child) {
    if (_reduceMotion || index >= 8) return child;
    final start = (index * 35).clamp(0, 280) / 400.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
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

  // ─────────────────────────────────────────────────────────────────
  // EMPTY STATE
  // ─────────────────────────────────────────────────────────────────

  Widget _buildEmpty() {
    final special = _favoritesOnly || _seasonalOnly;
    final IconData icon;
    final String title;
    final String subtitle;
    final Color accent;

    if (_favoritesOnly) {
      icon = Icons.bookmark_border_rounded;
      title = 'Здесь пока пусто';
      subtitle = 'Сохраняй продукты в избранное долгим нажатием';
      accent = _Zal.rose;
    } else if (_seasonalOnly) {
      icon = Icons.spa_outlined;
      title = 'Сезонная полка пуста';
      subtitle = 'В базе пока нет продуктов, подходящих под этот месяц';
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
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.09),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withOpacity(0.24)),
            ),
            child: Icon(icon, size: 36, color: accent),
          ),
          const SizedBox(height: 20),
          Text(title, style: _Type.title(21), textAlign: TextAlign.center),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: _Type.muted(13).copyWith(height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 23),
          if (active)
            _PrimaryPill(
              label: special ? 'ПОКАЗАТЬ ВСЁ' : 'СБРОСИТЬ ФИЛЬТРЫ',
              onTap: _clearAllFilters,
            ),
          if (!special) ...[
            const SizedBox(height: 10),
            _SecondaryPill(
              label: 'Создать продукт',
              onTap: _showCustomProductSheet,
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // SORT / SHEETS
  // ─────────────────────────────────────────────────────────────────

  String _sortLabel(FoodSortMode mode) {
    switch (mode) {
      case FoodSortMode.name:
        return 'А–Я';
      case FoodSortMode.caloriesAsc:
        return 'Ккал ↑';
      case FoodSortMode.caloriesDesc:
        return 'Ккал ↓';
      case FoodSortMode.proteinDesc:
        return 'Белок ↓';
    }
  }

  void _showSort() {
    _showSortSheet<FoodSortMode>(
      context,
      current: _sortMode,
      options: const [
        _SortOption(
          FoodSortMode.name,
          'По названию',
          'А → Я',
          Icons.sort_by_alpha_rounded,
        ),
        _SortOption(
          FoodSortMode.caloriesAsc,
          'Меньше калорий',
          'По возрастанию',
          Icons.south_rounded,
        ),
        _SortOption(
          FoodSortMode.caloriesDesc,
          'Больше калорий',
          'По убыванию',
          Icons.north_rounded,
        ),
        _SortOption(
          FoodSortMode.proteinDesc,
          'Больше белка',
          'Белковый приоритет',
          Icons.fitness_center_rounded,
        ),
      ],
      onSelected: (mode) => setState(() => _sortMode = mode),
    );
  }

  void _showProductSheet(FoodProduct product) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ProductDetailSheet(
        product: product,
        provider: context.read<NutritionProvider>(),
        wellness: context.read<WellnessProvider>(),
        date: _date,
        initialMeal: widget.initialMeal,
        reduceMotion: _reduceMotion,
      ),
    );
  }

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
    _zalSnack(
      ScaffoldMessenger.of(context),
      message: 'Продукт добавлен в базу',
      actionLabel: created != null ? 'Открыть' : null,
      onAction: created != null ? () => _showProductSheet(created!) : null,
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // FILTERING / SORTING
  // ─────────────────────────────────────────────────────────────────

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
        : List<FoodProduct>.from(provider.searchProducts(_query));

    if (_favoritesOnly) {
      result = result.where((p) => p.isFavorite).toList();
    }
    if (_seasonalOnly) {
      final wellness = context.read<WellnessProvider>();
      result = result.where((p) => wellness.isInSeason(p)).toList();
    }
    if (_selectedCategory != null) {
      result = result.where((p) => p.category == _selectedCategory).toList();
    }

    switch (_sortMode) {
      case FoodSortMode.name:
        result.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;
      case FoodSortMode.caloriesAsc:
        result.sort((a, b) => a.calories.compareTo(b.calories));
        break;
      case FoodSortMode.caloriesDesc:
        result.sort((a, b) => b.calories.compareTo(a.calories));
        break;
      case FoodSortMode.proteinDesc:
        result.sort((a, b) => b.protein.compareTo(a.protein));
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
    result.sort((a, b) => _catName(a).compareTo(_catName(b)));
    return result;
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRODUCT DETAIL SHEET
// ═══════════════════════════════════════════════════════════════════

class _ProductDetailSheet extends StatefulWidget {
  final FoodProduct product;
  final NutritionProvider provider;
  final WellnessProvider wellness;
  final DateTime date;
  final MealType? initialMeal;
  final bool reduceMotion;

  const _ProductDetailSheet({
    required this.product,
    required this.provider,
    required this.wellness,
    required this.date,
    this.initialMeal,
    required this.reduceMotion,
  });

  @override
  State<_ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<_ProductDetailSheet> {
  late final TextEditingController _gramsCtrl;
  final FocusNode _gramsFocus = FocusNode();
  late MealType _meal;

  @override
  void initState() {
    super.initState();
    _gramsCtrl = TextEditingController(text: '100');
    _meal = widget.initialMeal ?? MealType.suggestForNow();
  }

  @override
  void dispose() {
    _gramsCtrl.dispose();
    _gramsFocus.dispose();
    super.dispose();
  }

  FoodProduct get _current {
    for (final product in widget.provider.products) {
      if (product.id == widget.product.id) return product;
    }
    return widget.product;
  }

  Future<void> _add() async {
    final grams = double.tryParse(_gramsCtrl.text.replaceAll(',', '.')) ?? 0;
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
    final after = widget.provider.getEntriesForDate(widget.date);
    FoodDiaryEntry? newEntry;
    for (final entry in after) {
      if (!beforeIds.contains(entry.id)) {
        newEntry = entry;
        break;
      }
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final mealName = _meal.displayName.toLowerCase();
    navigator.pop();
    _zalSnack(
      messenger,
      message: 'Добавлено в $mealName · ${grams.round()} г',
      actionLabel: newEntry != null ? 'Отменить' : null,
      actionColor: _Zal.rose,
      onAction: newEntry != null
          ? () {
        HapticFeedback.heavyImpact();
        widget.provider.removeEntry(newEntry!.id);
      }
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final product = _current;
    final grams = double.tryParse(_gramsCtrl.text.replaceAll(',', '.')) ?? 0;
    final liveMacros = product.forGrams(grams > 0 ? grams : 0);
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
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(35)),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _sheetGrabber()),
                const SizedBox(height: 21),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FOOD PROFILE  /  100 GRAMS',
                            style: _Type.overline(color: _Zal.lime),
                          ),
                          const SizedBox(height: 9),
                          Text(product.name, style: _Type.display(27)),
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
                        _Press(
                          onTap: () {
                            widget.provider.toggleFavorite(product.id);
                            setState(() {});
                          },
                          child: Container(
                            width: 46,
                            height: 46,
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
                              color:
                              product.isFavorite ? _Zal.rose : _Zal.muted,
                              size: 19,
                            ),
                          ),
                        ),
                        if (widget.wellness.isInSeason(product)) ...[
                          const SizedBox(height: 9),
                          Icon(Icons.eco_rounded, color: _Zal.sage, size: 19),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(19, 17, 19, 18),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(29),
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
                            style: _Type.number(49, color: _Zal.lime)
                                .copyWith(height: 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 7, bottom: 7),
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
                            child: Text('НА 100 Г', style: _Type.overline()),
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
                          _macroStat('Б', product.protein, _Zal.sage),
                          _macroStat('Ж', product.fat, _Zal.yellow),
                          _macroStat('У', product.carbs, _Zal.rose),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _SectionLabel(
                  title: 'КОЛИЧЕСТВО',
                  index: '01 / PORTION',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                grams > 0 ? grams.round().toString() : '—',
                                style: _Type.number(38),
                              ),
                              const SizedBox(width: 5),
                              Text('грамм', style: _Type.muted(13)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text('Укажи вес порции', style: _Type.muted(11)),
                        ],
                      ),
                    ),
                    Container(
                      width: 112,
                      height: 49,
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: _Zal.lime.withOpacity(0.42),
                        ),
                      ),
                      child: TextField(
                        controller: _gramsCtrl,
                        focusNode: _gramsFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        textAlign: TextAlign.center,
                        cursorColor: _Zal.lime,
                        style: _Type.number(18),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: '100',
                          hintStyle: _Type.number(18, color: _Zal.muted),
                          suffixText: 'г',
                          suffixStyle: _Type.muted(12),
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
                    for (final value in const [50, 100, 150, 200, 250])
                      _PresetChip(
                        label: '$value',
                        selected: grams.round() == value,
                        onTap: () =>
                            setState(() => _gramsCtrl.text = '$value'),
                      ),
                    _PresetChip(
                      label: 'Своё',
                      selected: !const [50, 100, 150, 200, 250]
                          .contains(grams.round()),
                      onTap: () => _gramsFocus.requestFocus(),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                _LiveMacros(
                  title: 'ТВОЯ ПОРЦИЯ',
                  cal: liveMacros.calories,
                  pro: liveMacros.protein,
                  fat: liveMacros.fat,
                  carb: liveMacros.carbs,
                ),
                const SizedBox(height: 25),
                const _SectionLabel(title: 'ПРИЁМ ПИЩИ', index: '02 / MEAL'),
                const SizedBox(height: 12),
                _MealRail(
                  selected: _meal,
                  onSelect: (meal) => setState(() => _meal = meal),
                ),
                if (knowledge != null) ...[
                  const SizedBox(height: 17),
                  _Press(
                    onTap: () => showProductKnowledgeSheet(
                      context,
                      product: product,
                      knowledge: knowledge,
                      nutrition: widget.provider,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _Zal.sageSoft,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: _Zal.sage.withOpacity(0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.spa_outlined, color: _Zal.sage, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                  style: _Type.muted(10),
                                ),
                              ],
                            ),
                          ),
                          Icon(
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
                  height: 57,
                  child: _Press(
                    haptic: false,
                    onTap: canAdd ? _add : null,
                    child: Opacity(
                      opacity: canAdd ? 1 : 0.4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _Zal.lime,
                          borderRadius: BorderRadius.circular(30),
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
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 9,
        child: Row(
          children: [
            Expanded(
              flex: ((product.protein / safeTotal) * 1000)
                  .round()
                  .clamp(1, 1000),
              child: Container(color: _Zal.sage),
            ),
            Expanded(
              flex: ((product.fat / safeTotal) * 1000).round().clamp(1, 1000),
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
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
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
          Text('$label · Г', style: _Type.overline()),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// CUSTOM PRODUCT SHEET
// ═══════════════════════════════════════════════════════════════════

class _CustomProductSheet extends StatefulWidget {
  final NutritionProvider provider;
  final bool reduceMotion;

  const _CustomProductSheet({
    required this.provider,
    required this.reduceMotion,
  });

  @override
  State<_CustomProductSheet> createState() => _CustomProductSheetState();
}

class _CustomProductSheetState extends State<_CustomProductSheet> {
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

  Duration _dur(int ms) =>
      widget.reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  double _num(TextEditingController controller) {
    return double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final calories = _num(_calCtrl);
    final nameError = name.isEmpty ? 'Введите название продукта' : null;
    final caloriesError = calories <= 0 ? 'Укажите калорийность' : null;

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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final calories = _num(_calCtrl);
    final protein = _num(_proCtrl);
    final fat = _num(_fatCtrl);
    final carbs = _num(_carbCtrl);
    final canCreate = _nameCtrl.text.trim().isNotEmpty && calories > 0;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.94,
        ),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(35)),
          border: Border(top: BorderSide(color: _Zal.line)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _sheetGrabber()),
                const SizedBox(height: 23),
                Text(
                  'YOUR OWN PRODUCT',
                  style: _Type.overline(color: _Zal.lime),
                ),
                const SizedBox(height: 7),
                Text('Добавить в каталог.', style: _Type.display(28)),
                const SizedBox(height: 7),
                Text(
                  'Создай собственную запись с точными значениями.',
                  style: _Type.muted(12),
                ),
                const SizedBox(height: 25),
                _fieldLabel('НАЗВАНИЕ'),
                const SizedBox(height: 8),
                _textField(
                  controller: _nameCtrl,
                  hint: 'Например, домашняя гранола',
                  error: _nameError,
                  keyboard: TextInputType.text,
                  onChanged: (_) => setState(() => _nameError = null),
                ),
                if (_nameError != null) _errorText(_nameError!),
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
                    Text('НА 100 Г', style: _Type.overline(color: _Zal.lime)),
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
                      child: _macroInput('БЕЛКИ', 'г', _Zal.sage, _proCtrl),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _macroInput('ЖИРЫ', 'г', _Zal.yellow, _fatCtrl),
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
                if (_calError != null) _errorText(_calError!),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(27),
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
                      child: _Press(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          height: 53,
                          decoration: BoxDecoration(
                            color: _Zal.paper,
                            borderRadius: BorderRadius.circular(28),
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
                      child: _Press(
                        haptic: false,
                        onTap: canCreate && !_saving ? _save : null,
                        child: Opacity(
                          opacity: canCreate && !_saving ? 1 : 0.45,
                          child: Container(
                            height: 53,
                            decoration: BoxDecoration(
                              color: _Zal.lime,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            alignment: Alignment.center,
                            child: _saving
                                ? SizedBox(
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

  Widget _fieldLabel(String text) =>
      Text(text, style: _Type.overline(color: _Zal.muted));

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required TextInputType keyboard,
    String? error,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 17),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: error != null ? _Zal.rose : _Zal.line),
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
          hintStyle: _Type.muted(12),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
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
          height: 53,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: error != null ? _Zal.rose : _Zal.line),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  cursorColor: color,
                  style: _Type.number(15),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle: _Type.number(15, color: _Zal.muted),
                    isDense: true,
                  ),
                ),
              ),
              Text(unit, style: _Type.muted(10)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryChoice(String category) {
    final selected = _category == category;
    return _Press(
      onTap: () => setState(() => _category = category),
      child: AnimatedContainer(
        duration: _dur(150),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? _Zal.lime.withOpacity(0.1) : _Zal.paper,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? _Zal.lime.withOpacity(0.4) : _Zal.line,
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

  Widget _previewValue(String value, String label, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: _Type.number(17, color: color)),
          const SizedBox(height: 3),
          Text(label, style: _Type.overline(size: 8)),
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
}

// ═══════════════════════════════════════════════════════════════════
// RECIPES TAB
// ═══════════════════════════════════════════════════════════════════

class _RecipeLibraryTab extends StatefulWidget {
  final DateTime? date;
  final MealType? initialMeal;

  const _RecipeLibraryTab({this.date, this.initialMeal});

  @override
  State<_RecipeLibraryTab> createState() => _RecipeLibraryTabState();
}

class _RecipeLibraryTabState extends State<_RecipeLibraryTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  RecipeSortMode _sort = RecipeSortMode.recent;

  DateTime get _date => widget.date ?? DateTime.now();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MealTemplate> _filtered(NutritionProvider provider) {
    final query = _query.trim().toLowerCase();
    final entries = <({MealTemplate t, _Macros m})>[];
    for (final template in provider.templates) {
      if (query.isNotEmpty &&
          !template.name.toLowerCase().contains(query) &&
          !template.items
              .any((item) => item.name.toLowerCase().contains(query))) {
        continue;
      }
      entries.add((t: template, m: _templateMacros(provider, template)));
    }

    switch (_sort) {
      case RecipeSortMode.name:
        entries.sort(
              (a, b) => a.t.name.toLowerCase().compareTo(b.t.name.toLowerCase()),
        );
        break;
      case RecipeSortMode.caloriesDesc:
        entries.sort((a, b) => b.m.cal.compareTo(a.m.cal));
        break;
      case RecipeSortMode.caloriesAsc:
        entries.sort((a, b) => a.m.cal.compareTo(b.m.cal));
        break;
      case RecipeSortMode.proteinDesc:
        entries.sort((a, b) => b.m.pro.compareTo(a.m.pro));
        break;
      case RecipeSortMode.recent:
        entries.sort(
              (a, b) => (b.t.createdAt ?? DateTime(2000))
              .compareTo(a.t.createdAt ?? DateTime(2000)),
        );
        break;
    }

    return entries.map((entry) => entry.t).toList();
  }

  void _openEditor({MealTemplate? existing}) {
    final provider = context.read<NutritionProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: RecipeEditorScreen(existing: existing),
        ),
      ),
    );
  }

  Future<void> _quickAdd(MealTemplate template) async {
    final provider = context.read<NutritionProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final meal = widget.initialMeal ?? MealType.suggestForNow();
    final result = await _addTemplateToDiary(
      provider: provider,
      template: template,
      portions: 1,
      meal: meal,
      date: _date,
    );

    if (!mounted) return;

    if (result.addedIds.isEmpty) {
      _zalSnack(
        messenger,
        message: 'Не удалось добавить: ингредиенты не найдены в базе',
        actionLabel: 'Изменить',
        onAction: () => navigator.push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: RecipeEditorScreen(existing: template),
            ),
          ),
        ),
      );
      return;
    }

    _zalSnack(
      messenger,
      message: '${template.name} · 1 порция → '
          '${meal.displayName.toLowerCase()} · блюдом',
      actionLabel: 'Отменить',
      actionColor: _Zal.rose,
      onAction: () {
        HapticFeedback.heavyImpact();
        for (final id in result.addedIds) {
          provider.removeEntry(id);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final recipes = _filtered(provider);
    final diaryGrams = _dishGramsByDate(provider, _date);

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _journalIntro(provider.templates.length)),
            SliverToBoxAdapter(
              child: _SearchField(
                controller: _searchCtrl,
                hint: 'Рецепт или ингредиент',
                onChanged: (value) => setState(() => _query = value),
                onClear: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
              ),
            ),
            SliverToBoxAdapter(
              child: _CollectionHeading(
                overline: 'THE COLLECTION',
                title: 'Мои рецепты',
                subtitle:
                '${recipes.length} ${_dishesWord(recipes.length)} в коллекции',
                sortLabel: _sortLabel(_sort),
                sortActive: _sort != RecipeSortMode.recent,
                onSort: _showSort,
              ),
            ),
            if (recipes.isEmpty)
              SliverToBoxAdapter(child: _emptyState())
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
                        (context, index) => _recipeCard(
                      provider,
                      recipes[index],
                      index,
                      diaryGrams[recipes[index].name] ?? 0,
                    ),
                    childCount: recipes.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 116)),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _CreateBar(
            label: 'НОВЫЙ РЕЦЕПТ',
            onTap: () {
              HapticFeedback.mediumImpact();
              _openEditor();
            },
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // INTRO — минимальное
  // ─────────────────────────────────────────────────────────────────

  Widget _journalIntro(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR PERSONAL COOKBOOK',
            style: _Type.overline(color: _Zal.lime),
          ),
          const SizedBox(height: 8),
          Text('Мои блюда', style: _Type.display(29)),
          const SizedBox(height: 5),
          Text(
            '$count ${_dishesWord(count)} в коллекции',
            style: _Type.muted(12),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // RECIPE CARD
  // ─────────────────────────────────────────────────────────────────

  Widget _recipeCard(
      NutritionProvider provider,
      MealTemplate template,
      int index,
      double diaryGrams,
      ) {
    final macros = _templateMacros(provider, template);
    final perPortion = macros.cal / _safePortions(template);
    final totalGrams = _templateTotalGrams(template);
    final diaryPortions =
    totalGrams > 0 ? diaryGrams / totalGrams * _safePortions(template) : 0.0;
    final inDiary = diaryPortions > 0.01;
    final accents = [_Zal.lime, _Zal.orange, _Zal.sage, _Zal.blue];
    const symbols = ['🍲', '🥗', '🍝', '🥑', '🥩', '🍳', '🥣', '🍓'];
    final accent = accents[index % accents.length];
    final symbol = symbols[index % symbols.length];

    return _Press(
      onTap: () => _showRecipeDetail(template),
      onLongPress: () => _quickAdd(template),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: inDiary ? _Zal.sage.withOpacity(0.45) : _Zal.line,
            width: inDiary ? 1.3 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 10,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accent.withOpacity(0.13)),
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
                          style: _Type.overline(
                            color: accent,
                            size: 8,
                            spacing: 1,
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
                        style: _Type.number(
                          10,
                          color: accent.withOpacity(0.75),
                          spacing: 0,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 11,
                      bottom: 11,
                      child: inDiary
                          ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.sage,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_rounded,
                              size: 9,
                              color: _Zal.canvas,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${_fmtPortions(diaryPortions)} порц.',
                              style: GoogleFonts.inter(
                                color: _Zal.canvas,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      )
                          : Container(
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
                            : '${template.items.length} '
                            '${_ingredientsWord(template.items.length)} в составе',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _Type.muted(9).copyWith(height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 1, color: _Zal.line),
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
                              style: _Type.number(21, color: accent)
                                  .copyWith(height: 1),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ККАЛ / ПОРЦИЯ',
                              maxLines: 1,
                              style: _Type.overline(size: 7, spacing: 0.55),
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
                              style: _Type.number(
                                16,
                                color: _Zal.sage,
                                spacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'БЕЛОК',
                              maxLines: 1,
                              style: _Type.overline(size: 7, spacing: 0.55),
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
        Icon(icon, size: 12, color: _Zal.faint),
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
  // EMPTY / SORT / DETAIL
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
              border: Border.all(color: _Zal.lime.withOpacity(0.18)),
            ),
            child: Icon(
              hasQuery ? Icons.search_off_rounded : Icons.menu_book_rounded,
              color: _Zal.lime,
              size: 30,
            ),
          ),
          const SizedBox(height: 19),
          Text(
            hasQuery ? 'Ничего не найдено' : 'Твоя книга пока пуста',
            textAlign: TextAlign.center,
            style: _Type.title(20),
          ),
          const SizedBox(height: 8),
          Text(
            hasQuery
                ? 'Попробуй изменить запрос или название ингредиента'
                : 'Добавь первое блюдо — сохрани состав, калорийность и способ приготовления',
            textAlign: TextAlign.center,
            style: _Type.muted(12).copyWith(height: 1.6),
          ),
          if (!hasQuery) ...[
            const SizedBox(height: 23),
            _PrimaryPill(
              label: 'НОВЫЙ РЕЦЕПТ',
              onTap: () {
                HapticFeedback.mediumImpact();
                _openEditor();
              },
            ),
          ],
        ],
      ),
    );
  }

  String _sortLabel(RecipeSortMode mode) {
    switch (mode) {
      case RecipeSortMode.name:
        return 'А–Я';
      case RecipeSortMode.caloriesDesc:
        return 'Ккал ↓';
      case RecipeSortMode.caloriesAsc:
        return 'Ккал ↑';
      case RecipeSortMode.proteinDesc:
        return 'Белок ↓';
      case RecipeSortMode.recent:
        return 'Новые';
    }
  }

  void _showSort() {
    _showSortSheet<RecipeSortMode>(
      context,
      current: _sort,
      options: const [
        _SortOption(
          RecipeSortMode.recent,
          'Сначала новые',
          'По дате создания',
          Icons.schedule_rounded,
        ),
        _SortOption(
          RecipeSortMode.name,
          'По названию',
          'А → Я',
          Icons.sort_by_alpha_rounded,
        ),
        _SortOption(
          RecipeSortMode.caloriesAsc,
          'Меньше калорий',
          'По возрастанию',
          Icons.south_rounded,
        ),
        _SortOption(
          RecipeSortMode.caloriesDesc,
          'Больше калорий',
          'По убыванию',
          Icons.north_rounded,
        ),
        _SortOption(
          RecipeSortMode.proteinDesc,
          'Больше белка',
          'Белковый приоритет',
          Icons.fitness_center_rounded,
        ),
      ],
      onSelected: (mode) => setState(() => _sort = mode),
    );
  }

  void _showRecipeDetail(MealTemplate template) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _RecipeDetailSheet(
        template: template,
        date: _date,
        initialMeal: widget.initialMeal,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// RECIPE DETAIL — блюдо добавляется ЦЕЛИКОМ
// ═══════════════════════════════════════════════════════════════════

class _RecipeDetailSheet extends StatefulWidget {
  final MealTemplate template;
  final DateTime? date;
  final MealType? initialMeal;

  const _RecipeDetailSheet({
    required this.template,
    this.date,
    this.initialMeal,
  });

  @override
  State<_RecipeDetailSheet> createState() => _RecipeDetailSheetState();
}

class _RecipeDetailSheetState extends State<_RecipeDetailSheet> {
  double _portions = 1;
  late MealType _meal;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _meal = widget.initialMeal ?? MealType.suggestForNow();
  }

  MealTemplate get template => widget.template;
  DateTime get _date => widget.date ?? DateTime.now();

  Future<void> _add() async {
    if (_adding) return;
    setState(() => _adding = true);
    HapticFeedback.mediumImpact();
    final provider = context.read<NutritionProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final meal = _meal;
    final portions = _portions;
    final result = await _addTemplateToDiary(
      provider: provider,
      template: template,
      portions: portions,
      meal: meal,
      date: _date,
    );

    if (!mounted) return;
    setState(() => _adding = false);

    if (result.addedIds.isEmpty) {
      _zalSnack(
        messenger,
        message: 'Не удалось добавить: ингредиенты не найдены в базе',
        actionLabel: 'Изменить',
        onAction: () {
          navigator.pop();
          navigator.push(
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider.value(
                value: provider,
                child: RecipeEditorScreen(existing: template),
              ),
            ),
          );
        },
      );
      return;
    }

    navigator.pop();
    final mealName = meal.displayName.toLowerCase();
    final message = result.resolved < result.total
        ? '${template.name} · добавлено ${result.resolved} из ${result.total} '
        '${_ingredientsWord(result.total)} · $mealName'
        : '${template.name} · ${_fmtPortions(portions)} порц. → $mealName '
        '· ${result.total} ${_ingredientsWord(result.total)}';
    _zalSnack(
      messenger,
      message: message,
      actionLabel: 'Отменить',
      actionColor: _Zal.rose,
      onAction: () {
        HapticFeedback.heavyImpact();
        for (final id in result.addedIds) {
          provider.removeEntry(id);
        }
      },
    );
  }

  void _openEditor(NutritionProvider provider) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: RecipeEditorScreen(existing: template),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final macros = _templateMacros(provider, template);
    final safePortions = _safePortions(template);
    final factor = _portions / safePortions;
    final perPortion = macros.cal / safePortions;
    final totalGrams = _templateTotalGrams(template);
    final liveGrams = totalGrams * factor;
    final diary = _dishInDiary(provider, template, _date);
    final byId = <String, FoodProduct>{
      for (final product in provider.products) product.id: product,
    };
    final resolvedCount = template.items
        .where((item) => byId.containsKey(item.productId))
        .length;
    final canAdd = resolvedCount > 0 && !_adding;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: _Zal.line)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              _sheetGrabber(),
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
                        style: _Type.muted(13).copyWith(height: 1.65),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _detailHero(perPortion, safePortions, totalGrams),
                    if (diary.additions > 0) ...[
                      const SizedBox(height: 12),
                      _alreadyInDiary(diary),
                    ],
                    const SizedBox(height: 24),
                    _sectionTitle('NUTRITION FACTS', 'КБЖУ на всё блюдо'),
                    const SizedBox(height: 11),
                    _macroPanel(macros),
                    const SizedBox(height: 24),
                    const _SectionLabel(
                      title: 'КОЛИЧЕСТВО',
                      index: '01 / PORTION',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    _fmtPortions(_portions),
                                    style: _Type.number(38),
                                  ),
                                  const SizedBox(width: 5),
                                  Text('порции', style: _Type.muted(13)),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '≈ ${liveGrams.round()} г · '
                                    '${(macros.cal * factor).round()} ккал',
                                style: _Type.muted(11),
                              ),
                            ],
                          ),
                        ),
                        _PortionStepper(
                          value: _portions,
                          onChanged: (value) =>
                              setState(() => _portions = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in const [0.5, 1.0, 1.5, 2.0])
                          _PresetChip(
                            label: _fmtPortions(value),
                            selected: (_portions - value).abs() < 0.001,
                            onTap: () => setState(() => _portions = value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 19),
                    _LiveMacros(
                      title: 'ТВОЯ ПОРЦИЯ',
                      cal: macros.cal * factor,
                      pro: macros.pro * factor,
                      fat: macros.fat * factor,
                      carb: macros.carb * factor,
                    ),
                    const SizedBox(height: 25),
                    const _SectionLabel(
                      title: 'ПРИЁМ ПИЩИ',
                      index: '02 / MEAL',
                    ),
                    const SizedBox(height: 12),
                    _MealRail(
                      selected: _meal,
                      onSelect: (meal) => setState(() => _meal = meal),
                    ),
                    if (resolvedCount < template.items.length) ...[
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _Zal.orangeSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _Zal.orange.withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: _Zal.orange,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                resolvedCount == 0
                                    ? 'Ингредиенты блюда не найдены в базе. Обнови состав в редакторе, чтобы добавить блюдо в дневник.'
                                    : 'Часть ингредиентов не найдена в базе '
                                    '(${template.items.length - resolvedCount}). '
                                    'Блюдо будет добавлено частично.',
                                style:
                                _Type.muted(11).copyWith(height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (template.tags.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _sectionTitle('FOOD PROFILE', 'Категории'),
                      const SizedBox(height: 11),
                      _tags(),
                    ],
                    const SizedBox(height: 25),
                    _sectionTitle(
                      'INGREDIENTS',
                      'Состав блюда',
                      trailing: '${template.items.length} позиций',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Этот список появится в дневнике, когда раскроешь карточку блюда.',
                      style: _Type.muted(10).copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    ..._ingredients(byId),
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
              _actionBar(provider, canAdd),
            ],
          ),
        );
      },
    );
  }

  Widget _alreadyInDiary(_DishDiaryInfo diary) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
      decoration: BoxDecoration(
        color: _Zal.sageSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Zal.sage.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 15, color: _Zal.sage),
              const SizedBox(width: 7),
              Text(
                'УЖЕ В ДНЕВНИКЕ',
                style: _Type.overline(color: _Zal.sage, size: 8),
              ),
              const Spacer(),
              Text(
                '${diary.additions} ${_additionsWord(diary.additions)}',
                style: _Type.muted(9),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fmtPortions(diary.portions),
                      style: _Type.number(20, color: _Zal.sage),
                    ),
                    const SizedBox(height: 3),
                    Text('ПОРЦИЙ', style: _Type.overline(size: 8)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${diary.calories.round()}',
                      style: _Type.number(20, color: _Zal.ink),
                    ),
                    const SizedBox(height: 3),
                    Text('ККАЛ', style: _Type.overline(size: 8)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${diary.grams.round()}',
                      style: _Type.number(20, color: _Zal.ink),
                    ),
                    const SizedBox(height: 3),
                    Text('ГРАММ', style: _Type.overline(size: 8)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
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
            border: Border.all(color: _Zal.lime.withOpacity(0.18)),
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
                style: _Type.overline(color: _Zal.lime),
              ),
              const SizedBox(height: 5),
              Text(template.name, style: _Type.title(20)),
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
                    style: _Type.muted(12)
                        .copyWith(fontWeight: FontWeight.w700),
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
              color: _Zal.paper,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: Icon(Icons.close_rounded, color: _Zal.muted, size: 17),
          ),
        ),
      ],
    );
  }

  Widget _detailHero(double perPortion, int safePortions, double totalGrams) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _Zal.paper2,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ENERGY PER SERVING', style: _Type.overline()),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${perPortion.round()}',
                style: _Type.number(42, color: _Zal.lime, spacing: -2)
                    .copyWith(height: 1),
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
                '$safePortions порц.',
              ),
              const SizedBox(width: 17),
              if (template.totalTimeMin != null)
                _heroMeta(
                  Icons.schedule_rounded,
                  '${template.totalTimeMin} мин',
                ),
              const Spacer(),
              _heroMeta(Icons.scale_outlined, '${totalGrams.round()} г'),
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

  Widget _sectionTitle(String overline, String title, {String? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(overline, style: _Type.overline()),
              const SizedBox(height: 4),
              Text(title, style: _Type.heading(16)),
            ],
          ),
        ),
        if (trailing != null) Text(trailing, style: _Type.muted(10)),
      ],
    );
  }

  Widget _macroPanel(_Macros macros) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          _macroItem('${macros.cal.round()}', 'ККАЛ', _Zal.orange),
          _macroItem(macros.pro.toStringAsFixed(1), 'БЕЛКИ', _Zal.sage),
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
            style: _Type.number(17, color: color, spacing: -0.5),
          ),
          const SizedBox(height: 5),
          Text(label, style: _Type.overline(size: 8, spacing: 0.7)),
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _Zal.paper2,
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

  List<Widget> _ingredients(Map<String, FoodProduct> byId) {
    return template.items.map((item) {
      final product = byId[item.productId];
      final ingredientMacros = product?.forGrams(item.grams);
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: _Zal.paper2,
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
                    product == null
                        ? '${item.grams.round()} г · нет в базе'
                        : '${item.grams.round()} г',
                    style: _Type.muted(10).copyWith(
                      color: product == null ? _Zal.orange : _Zal.muted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${ingredientMacros?.calories.round() ?? 0}',
              style: _Type.number(15, color: _Zal.orange),
            ),
            const SizedBox(width: 4),
            Text('ккал', style: _Type.muted(9)),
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
          color: _Zal.paper,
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
                style: _Type.number(12, color: _Zal.lime),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  step.text,
                  style: _Type.body(12).copyWith(height: 1.5),
                ),
              ),
            ),
            if (step.timerSec != null) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: _Zal.paper2,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 12, color: _Zal.lime),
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

  Widget _actionBar(NutritionProvider provider, bool canAdd) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 15),
      decoration: BoxDecoration(
        color: _Zal.canvas,
        border: Border(top: BorderSide(color: _Zal.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 54,
          child: Row(
            children: [
              Expanded(
                child: _Press(
                  haptic: false,
                  onTap: canAdd ? _add : null,
                  child: Opacity(
                    opacity: canAdd ? 1 : 0.4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: _Zal.lime,
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: Center(
                        child: _adding
                            ? SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _Zal.canvas,
                          ),
                        )
                            : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            canAdd
                                ? 'ДОБАВИТЬ БЛЮДОМ · '
                                '${_fmtPortions(_portions)} ПОРЦ.'
                                : 'ОБНОВИ СОСТАВ БЛЮДА',
                            maxLines: 1,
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
              ),
              const SizedBox(width: 10),
              _Press(
                onTap: () => _openEditor(provider),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Icon(Icons.edit_rounded, size: 18, color: _Zal.lime),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmtTimer(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    if (minutes == 0) return '${remaining}с';
    return remaining == 0 ? '${minutes}м' : '${minutes}м ${remaining}с';
  }
}
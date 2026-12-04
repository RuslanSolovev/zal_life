
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';
import 'barcode_lookup_service.dart'
    hide BarcodeSource, BarcodeProduct, OnlineHit;

// ═══════════════════════════════════════════════════════════════════════
// ZAL LIFE — BARCODE EXPERIENCE
// Editorial Nutrition · Premium UI
// ═══════════════════════════════════════════════════════════════════════

class _C {
  static const bg = Color(0xFFF5F5F1);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202820);
  static const muted = Color(0xFF858B82);
  static const line = Color(0xFFE9EAE4);

  static const forest = Color(0xFF315D49);
  static const forestDark = Color(0xFF203F32);
  static const mint = Color(0xFFE8F0E9);

  static const orange = Color(0xFFE58B5B);
  static const orangeSoft = Color(0xFFFAEEE6);

  static const blue = Color(0xFF7798B8);
  static const blueSoft = Color(0xFFEAF0F6);

  static const purple = Color(0xFF9380B4);
  static const purpleSoft = Color(0xFFF0ECF6);

  static const yellow = Color(0xFFD6A84F);
  static const yellowSoft = Color(0xFFF8F1E2);

  static const red = Color(0xFFC87979);
  static const redSoft = Color(0xFFF8ECEB);
}

TextStyle _font({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = _C.ink,
  double spacing = 0,
  double height = 1.2,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: spacing,
    height: height,
  );
}

TextStyle get _eyebrow => _font(
  size: 9,
  weight: FontWeight.w800,
  color: _C.muted,
  spacing: 1.5,
);

Widget _grabber() {
  return Container(
    width: 38,
    height: 4,
    decoration: BoxDecoration(
      color: const Color(0xFFDADDD5),
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

InputDecoration _dec(
    String label, {
      String? hint,
      String? suffix,
    }) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    suffixText: suffix,
    labelStyle: _font(size: 11, color: _C.muted),
    hintStyle: _font(size: 12, color: _C.muted.withOpacity(0.7)),
    filled: true,
    fillColor: _C.bg,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 15,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _C.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _C.forest, width: 1.3),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
  );
}

Widget _sectionLabel(String text, {Widget? trailing}) {
  return Row(
    children: [
      Text(text, style: _eyebrow),
      const Spacer(),
      if (trailing != null) trailing,
    ],
  );
}

Widget _sheetHeader({
  required String eyebrow,
  required String title,
  String? subtitle,
  Color accent = _C.forest,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow.toUpperCase(),
        style: _eyebrow.copyWith(color: accent),
      ),
      const SizedBox(height: 6),
      Text(
        title,
        style: _font(
          size: 23,
          weight: FontWeight.w700,
          spacing: -0.8,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: _font(size: 11, color: _C.muted, height: 1.5),
        ),
      ],
    ],
  );
}

Widget _primaryButton({
  required String title,
  required VoidCallback? onTap,
  IconData icon = Icons.check_rounded,
}) {
  return SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: _C.forestDark,
        disabledBackgroundColor: const Color(0xFFE3E5DF),
        foregroundColor: Colors.white,
        disabledForegroundColor: _C.muted,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title.toUpperCase(),
            style: _font(
              size: 11,
              weight: FontWeight.w800,
              color: Colors.white,
              spacing: 1.1,
            ),
          ),
          const SizedBox(width: 9),
          Icon(icon, size: 17),
        ],
      ),
    ),
  );
}

Widget _macroField(
    TextEditingController controller,
    String label,
    Color accent, {
      bool decimal = true,
    }) {
  return Expanded(
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: _font(size: 16, weight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: _font(
          size: 10,
          weight: FontWeight.w700,
          color: accent,
        ),
        filled: true,
        fillColor: accent.withOpacity(0.075),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 13,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: accent.withOpacity(0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: accent.withOpacity(0.7)),
        ),
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════
// 1. PRODUCT FOUND
// ═══════════════════════════════════════════════════════════════════════

Future<BarcodeProduct?> showBarcodeResultSheet(
    BuildContext context,
    BarcodeProduct product, {
      String? hint,
      NutritionProvider? provider,
    }) {
  return showModalBottomSheet<BarcodeProduct>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: false,
    builder: (_) => _ResultSheet(
      product: product,
      hint: hint,
      provider: provider,
    ),
  );
}

class _ResultSheet extends StatefulWidget {
  final BarcodeProduct product;
  final String? hint;
  final NutritionProvider? provider;

  const _ResultSheet({
    required this.product,
    this.hint,
    this.provider,
  });

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  late final TextEditingController _name;
  late final TextEditingController _cal;
  late final TextEditingController _pro;
  late final TextEditingController _fat;
  late final TextEditingController _carb;
  late final TextEditingController _fiber;
  late final TextEditingController _packGrams;

  bool _showAlternatives = false;
  List<FoodProduct> _alternatives = const [];

  @override
  void initState() {
    super.initState();

    final p = widget.product;

    _name = TextEditingController(text: p.displayName);
    _cal = TextEditingController(
      text: p.calories > 0 ? p.calories.toStringAsFixed(0) : '',
    );
    _pro = TextEditingController(
      text: p.protein > 0 ? p.protein.toStringAsFixed(1) : '',
    );
    _fat = TextEditingController(
      text: p.fat > 0 ? p.fat.toStringAsFixed(1) : '',
    );
    _carb = TextEditingController(
      text: p.carbs > 0 ? p.carbs.toStringAsFixed(1) : '',
    );
    _fiber = TextEditingController(
      text: p.fiber > 0 ? p.fiber.toStringAsFixed(1) : '',
    );
    _packGrams = TextEditingController(
      text: p.packageGrams?.toStringAsFixed(0) ?? '',
    );

    _loadAlternatives();
  }

  void _loadAlternatives() {
    final provider = widget.provider;
    if (provider == null) return;

    final category = widget.product.category;
    if (category.isEmpty || category == 'other') return;

    final currentName = widget.product.displayName.toLowerCase().trim();

    final candidates = provider.products.where((p) {
      if (p.category != category) return false;
      if (p.barcode == widget.product.barcode) return false;
      if (p.name.toLowerCase().trim() == currentName) return false;
      return true;
    }).toList();

    candidates.sort((a, b) {
      final aHasNutrition = a.calories > 0 || a.protein > 0;
      final bHasNutrition = b.calories > 0 || b.protein > 0;

      if (aHasNutrition != bHasNutrition) {
        return aHasNutrition ? -1 : 1;
      }

      return a.name.compareTo(b.name);
    });

    _alternatives = candidates.take(4).toList();
  }

  @override
  void dispose() {
    _name.dispose();
    _cal.dispose();
    _pro.dispose();
    _fat.dispose();
    _carb.dispose();
    _fiber.dispose();
    _packGrams.dispose();
    super.dispose();
  }

  double _value(TextEditingController controller) {
    return double.tryParse(
      controller.text.replaceAll(',', '.').trim(),
    ) ??
        0;
  }

  void _selectAlternative(FoodProduct alt) {
    setState(() {
      _name.text = alt.name;

      if (alt.calories > 0) {
        _cal.text = alt.calories.toStringAsFixed(0);
      }
      if (alt.protein > 0) {
        _pro.text = alt.protein.toStringAsFixed(1);
      }
      if (alt.fat > 0) {
        _fat.text = alt.fat.toStringAsFixed(1);
      }
      if (alt.carbs > 0) {
        _carb.text = alt.carbs.toStringAsFixed(1);
      }
      if (alt.fiber > 0) {
        _fiber.text = alt.fiber.toStringAsFixed(1);
      }
    });

    HapticFeedback.mediumImpact();
  }

  void _confirm() {
    final p = widget.product;

    HapticFeedback.mediumImpact();

    Navigator.pop(
      context,
      BarcodeProduct(
        barcode: p.barcode,
        name: _name.text.trim(),
        brand: p.brand,
        category: p.category,
        calories: _value(_cal),
        protein: _value(_pro),
        fat: _value(_fat),
        carbs: _value(_carb),
        fiber: _value(_fiber),
        packageGrams: double.tryParse(
          _packGrams.text.replaceAll(',', '.'),
        ),
        imageUrl: p.imageUrl,
        source: p.source,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    final source = _sourceInfo(p.source);
    final needsName = _name.text.trim().isEmpty;
    final needsNutrition = !p.hasNutrition;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.94,
        ),
        decoration: const BoxDecoration(
          color: _C.bg,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 11),
              _grabber(),
              const SizedBox(height: 15),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHeader(
                        eyebrow: 'ZAL LIFE / PRODUCT SCANNER',
                        title: 'Проверь продукт',
                        subtitle:
                        'Уточни информацию, чтобы дневник питания '
                            'считал всё точно.',
                      ),
                      const SizedBox(height: 18),

                      _ProductHero(
                        product: p,
                        sourceLabel: source.$1,
                        sourceColor: source.$2,
                        hint: widget.hint,
                      ),

                      const SizedBox(height: 22),

                      if (needsNutrition)
                        _Notice(
                          icon: Icons.auto_awesome_outlined,
                          color: _C.yellow,
                          background: _C.yellowSoft,
                          title: 'Не хватает пищевой ценности',
                          text:
                          'Добавь данные с упаковки. Они сохранятся '
                              'в твоей базе для следующих сканирований.',
                        ),

                      if (needsNutrition) const SizedBox(height: 18),

                      _sectionLabel('01 / НАЗВАНИЕ ПРОДУКТА'),
                      const SizedBox(height: 9),
                      TextField(
                        controller: _name,
                        onChanged: (_) => setState(() {}),
                        style: _font(size: 14, weight: FontWeight.w600),
                        decoration: _dec(
                          'Название',
                          hint: 'Например, греческий йогурт',
                        ),
                      ),

                      const SizedBox(height: 22),

                      _sectionLabel(
                        '02 / ПИЩЕВАЯ ЦЕННОСТЬ',
                        trailing: Text(
                          'НА 100 Г',
                          style: _eyebrow.copyWith(color: _C.forest),
                        ),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          _macroField(_cal, 'ККАЛ', _C.orange),
                          const SizedBox(width: 7),
                          _macroField(_pro, 'БЕЛКИ', _C.forest),
                          const SizedBox(width: 7),
                          _macroField(_fat, 'ЖИРЫ', _C.blue),
                          const SizedBox(width: 7),
                          _macroField(_carb, 'УГЛЕВ.', _C.yellow),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _fiber,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: _font(size: 13),
                              decoration: _dec('Клетчатка'),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: TextField(
                              controller: _packGrams,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: _font(size: 13),
                              decoration: _dec(
                                'Вес упаковки',
                                suffix: 'г',
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_alternatives.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        _AlternativesSection(
                          alternatives: _alternatives,
                          expanded: _showAlternatives,
                          onToggle: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _showAlternatives = !_showAlternatives;
                            });
                          },
                          onSelect: _selectAlternative,
                        ),
                      ],

                      const SizedBox(height: 24),
                      _primaryButton(
                        title: 'Подтвердить продукт',
                        onTap: needsName ? null : _confirm,
                        icon: Icons.arrow_forward_rounded,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Проверь данные перед сохранением',
                          style: _font(size: 10, color: _C.muted),
                        ),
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
  }
}

(String, Color) _sourceInfo(BarcodeSource source) {
  return switch (source) {
    BarcodeSource.localDb => ('ТВОЯ БАЗА', _C.orange),
    BarcodeSource.cache => ('КЭШ', _C.purple),
    BarcodeSource.openFoodFacts => ('OPEN FOOD FACTS', _C.forest),
    BarcodeSource.upcItemDb => ('UPC ITEM DB', _C.blue),
    BarcodeSource.manual => ('ВРУЧНУЮ', _C.orange),
  };
}

class _ProductHero extends StatelessWidget {
  final BarcodeProduct product;
  final String sourceLabel;
  final Color sourceColor;
  final String? hint;

  const _ProductHero({
    required this.product,
    required this.sourceLabel,
    required this.sourceColor,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final image = product.imageUrl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.line),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 104,
                height: 112,
                decoration: BoxDecoration(
                  color: _C.bg,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: image != null && image.isNotEmpty
                    ? Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return const _ProductPlaceholder();
                  },
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return const _ProductPlaceholder(
                      loading: true,
                    );
                  },
                )
                    : const _ProductPlaceholder(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SizedBox(
                  height: 112,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: sourceColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          sourceLabel,
                          style: _font(
                            size: 8,
                            weight: FontWeight.w800,
                            color: sourceColor,
                            spacing: 0.7,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        product.displayName.isEmpty
                            ? 'Без названия'
                            : product.displayName,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _font(
                          size: 15,
                          weight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (product.brand != null &&
                          product.brand!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          product.brand!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(size: 10, color: _C.muted),
                        ),
                      ],
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(height: 1, color: _C.line),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 16,
                color: _C.muted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  product.barcode,
                  style: _font(
                    size: 10,
                    weight: FontWeight.w600,
                    color: _C.muted,
                  ).copyWith(
                    fontFeatures: const [
                      ui.FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              if (hint != null && hint!.isNotEmpty)
                Flexible(
                  child: Text(
                    hint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _font(size: 9, color: _C.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductPlaceholder extends StatelessWidget {
  final bool loading;

  const _ProductPlaceholder({this.loading = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: loading
          ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: _C.forest,
        ),
      )
          : Icon(
        Icons.inventory_2_outlined,
        size: 34,
        color: _C.forest.withOpacity(0.35),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String text;

  const _Notice({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _font(size: 12, weight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: _font(
                    size: 10,
                    color: _C.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 2. ALTERNATIVES
// ═══════════════════════════════════════════════════════════════════════

class _AlternativesSection extends StatelessWidget {
  final List<FoodProduct> alternatives;
  final bool expanded;
  final VoidCallback onToggle;
  final void Function(FoodProduct) onSelect;

  const _AlternativesSection({
    required this.alternatives,
    required this.expanded,
    required this.onToggle,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.line),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: _C.purpleSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      color: _C.purple,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ПОХОЖИЕ ПРОДУКТЫ',
                          style: _font(
                            size: 9,
                            weight: FontWeight.w800,
                            color: _C.purple,
                            spacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${alternatives.length} варианта из твоей базы',
                          style: _font(size: 10, color: _C.muted),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _C.purple,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              children: [
                Container(height: 1, color: _C.line),
                ...alternatives.map(
                      (product) => _AlternativeTile(
                    product: product,
                    onTap: () => onSelect(product),
                  ),
                ),
                const SizedBox(height: 5),
              ],
            ),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }
}

class _AlternativeTile extends StatelessWidget {
  final FoodProduct product;
  final VoidCallback onTap;

  const _AlternativeTile({
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 11,
        ),
        child: Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text(
                product.categoryEmoji,
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _font(size: 11, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      _miniMacro(
                        '${product.calories.round()} ккал',
                        _C.orange,
                      ),
                      _miniMacro(
                        'Б ${product.protein.toStringAsFixed(0)}',
                        _C.forest,
                      ),
                      _miniMacro(
                        'Ж ${product.fat.toStringAsFixed(0)}',
                        _C.blue,
                      ),
                      _miniMacro(
                        'У ${product.carbs.toStringAsFixed(0)}',
                        _C.yellow,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.north_east_rounded,
              size: 15,
              color: _C.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniMacro(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: _font(
          size: 8,
          weight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 3. PRODUCT NOT FOUND
// ═══════════════════════════════════════════════════════════════════════

class NotFoundChoice {
  final FoodProduct? local;
  final String? manualName;
  final bool retryOnline;

  const NotFoundChoice({
    this.local,
    this.manualName,
    this.retryOnline = false,
  });
}

Future<NotFoundChoice?> showBarcodeNotFoundSheet(
    BuildContext context, {
      required NutritionProvider provider,
      required String barcode,
      String? hint,
    }) {
  return showModalBottomSheet<NotFoundChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _NotFoundSheet(
      provider: provider,
      barcode: barcode,
      hint: hint,
    ),
  );
}

class _NotFoundSheet extends StatelessWidget {
  final NutritionProvider provider;
  final String barcode;
  final String? hint;

  const _NotFoundSheet({
    required this.provider,
    required this.barcode,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 11, 20, 24),
      decoration: const BoxDecoration(
        color: _C.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: _grabber()),
            const SizedBox(height: 22),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _C.orangeSoft,
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 26,
                color: _C.orange,
              ),
            ),
            const SizedBox(height: 17),
            _sheetHeader(
              eyebrow: 'ZAL LIFE / SCANNER',
              title: 'Пока не нашли',
              subtitle:
              'Но это не проблема. Выбери, как добавить продукт, '
                  'и мы привяжем его к штрихкоду.',
              accent: _C.orange,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _C.line),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    size: 17,
                    color: _C.muted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      barcode,
                      style: _font(
                        size: 11,
                        weight: FontWeight.w700,
                        color: _C.muted,
                      ),
                    ),
                  ),
                  if (hint != null)
                    Text(
                      hint!,
                      style: _font(size: 9, color: _C.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _NotFoundAction(
              number: '01',
              icon: Icons.travel_explore_rounded,
              color: _C.blue,
              title: 'Найти в интернете',
              subtitle: 'Поиск по названию в OpenFoodFacts',
              onTap: () async {
                final hit = await showModalBottomSheet<OnlineHit>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (_) => _OnlineSearchSheet(
                    provider: provider,
                  ),
                );

                if (hit == null || !context.mounted) return;

                final name = hit.brand != null &&
                    hit.brand!.trim().isNotEmpty
                    ? '${hit.name} (${hit.brand})'
                    : hit.name;

                Navigator.pop(
                  context,
                  NotFoundChoice(manualName: name),
                );
              },
            ),
            const SizedBox(height: 9),
            _NotFoundAction(
              number: '02',
              icon: Icons.inventory_2_outlined,
              color: _C.forest,
              title: 'Выбрать из моей базы',
              subtitle: '${provider.products.length} продуктов сохранено',
              onTap: () async {
                final product = await showModalBottomSheet<FoodProduct>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (_) => _LocalPickSheet(
                    provider: provider,
                  ),
                );

                if (product == null || !context.mounted) return;

                Navigator.pop(
                  context,
                  NotFoundChoice(local: product),
                );
              },
            ),
            const SizedBox(height: 9),
            _NotFoundAction(
              number: '03',
              icon: Icons.edit_note_rounded,
              color: _C.orange,
              title: 'Ввести вручную',
              subtitle: 'Создать карточку нового продукта',
              onTap: () {
                Navigator.pop(
                  context,
                  const NotFoundChoice(manualName: ''),
                );
              },
            ),
            const SizedBox(height: 9),
            _NotFoundAction(
              number: '04',
              icon: Icons.refresh_rounded,
              color: _C.purple,
              title: 'Повторить поиск',
              subtitle: 'Попробовать обратиться к базе ещё раз',
              onTap: () {
                Navigator.pop(
                  context,
                  const NotFoundChoice(retryOnline: true),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundAction extends StatelessWidget {
  final String number;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NotFoundAction({
    required this.number,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _C.line),
          ),
          child: Row(
            children: [
              Text(
                number,
                style: _font(
                  size: 10,
                  weight: FontWeight.w800,
                  color: _C.muted,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: _font(size: 12, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: _font(size: 10, color: _C.muted),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: color,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 4. ONLINE SEARCH
// ═══════════════════════════════════════════════════════════════════════

class _OnlineSearchSheet extends StatefulWidget {
  final NutritionProvider provider;

  const _OnlineSearchSheet({required this.provider});

  @override
  State<_OnlineSearchSheet> createState() => _OnlineSearchSheetState();
}

class _OnlineSearchSheetState extends State<_OnlineSearchSheet> {
  final TextEditingController _ctrl = TextEditingController();

  List<OnlineHit> _hits = const [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _ctrl.text.trim();
    if (query.length < 2 || _loading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _hits = const [];
    });

    try {
      final result = await widget.provider.searchProductsOnline(query);

      if (!mounted) return;

      setState(() {
        _hits = result;
        _loading = false;
        if (result.isEmpty) {
          _error = 'Попробуй изменить запрос или добавить бренд';
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Не удалось выполнить поиск. Попробуй ещё раз.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.86,
        decoration: const BoxDecoration(
          color: _C.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 11),
              _grabber(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 19, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHeader(
                        eyebrow: 'ZAL LIFE / DISCOVER',
                        title: 'Поиск продуктов',
                        subtitle:
                        'Найди продукт по названию или бренду.',
                        accent: _C.blue,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _search(),
                              decoration: _dec(
                                'Что будем искать?',
                                hint: 'Например, молоко Простоквашино',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 51,
                            width: 52,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _search,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _C.forestDark,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Icon(
                                Icons.search_rounded,
                                size: 21,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 17),
                      _sectionLabel(
                        'РЕЗУЛЬТАТЫ',
                        trailing: Text(
                          _hits.isEmpty
                              ? ''
                              : '${_hits.length} найдено',
                          style: _font(
                            size: 10,
                            color: _C.blue,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Expanded(
                        child: _buildResults(),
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
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: _C.forest,
              strokeWidth: 2,
            ),
            SizedBox(height: 14),
            Text(
              'Ищем продукты...',
              style: TextStyle(
                color: _C.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    if (_hits.isEmpty) {
      return _EmptyState(
        icon: _error == null
            ? Icons.manage_search_rounded
            : Icons.search_off_rounded,
        title: _error == null ? 'Начни поиск' : 'Ничего не найдено',
        subtitle: _error ?? 'Введи название продукта или его бренд',
        color: _C.blue,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 15),
      itemCount: _hits.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final hit = _hits[index];

        return Material(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context, hit);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _C.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: _C.blueSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.restaurant_rounded,
                      color: _C.blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hit.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _font(
                            size: 12,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${hit.brand ?? 'Без бренда'} · '
                              '${hit.calories.round()} ккал / 100 г',
                          style: _font(size: 9, color: _C.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 31,
                    height: 31,
                    decoration: BoxDecoration(
                      color: _C.mint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: _C.forest,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 5. LOCAL DATABASE PICKER
// ═══════════════════════════════════════════════════════════════════════

class _LocalPickSheet extends StatefulWidget {
  final NutritionProvider provider;

  const _LocalPickSheet({required this.provider});

  @override
  State<_LocalPickSheet> createState() => _LocalPickSheetState();
}

class _LocalPickSheetState extends State<_LocalPickSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final list = _query.trim().isEmpty
        ? widget.provider.products.take(80).toList()
        : widget.provider.searchProducts(_query).take(80).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: _C.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 11),
            _grabber(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 19, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHeader(
                      eyebrow: 'ZAL LIFE / YOUR COLLECTION',
                      title: 'Моя база',
                      subtitle:
                      'Выбери продукт — его данные будут '
                          'использованы для этого штрихкода.',
                    ),
                    const SizedBox(height: 17),
                    TextField(
                      autofocus: true,
                      onChanged: (value) {
                        setState(() => _query = value);
                      },
                      decoration: _dec(
                        'Поиск по базе',
                        hint: 'Название продукта...',
                      ).copyWith(
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: _C.muted,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionLabel(
                      'СОХРАНЁННЫЕ ПРОДУКТЫ',
                      trailing: Text(
                        '${list.length} / ${widget.provider.products.length}',
                        style: _font(
                          size: 9,
                          weight: FontWeight.w700,
                          color: _C.forest,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Expanded(
                      child: list.isEmpty
                          ? const _EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Пока пусто',
                        subtitle: 'Попробуй другое название',
                        color: _C.forest,
                      )
                          : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 15),
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(height: 7),
                        itemBuilder: (_, index) {
                          final product = list[index];

                          return Material(
                            color: _C.surface,
                            borderRadius: BorderRadius.circular(15),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(context, product);
                              },
                              borderRadius: BorderRadius.circular(15),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: _C.line),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: _C.mint,
                                        borderRadius:
                                        BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        product.categoryEmoji,
                                        style: const TextStyle(
                                          fontSize: 19,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: _font(
                                              size: 11,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${product.calories.round()} '
                                                'ккал / 100 г',
                                            style: _font(
                                              size: 9,
                                              color: _C.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.link_rounded,
                                      color: _C.forest,
                                      size: 18,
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
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: color.withOpacity(0.09),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: _font(size: 15, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: _font(
                size: 11,
                color: _C.muted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

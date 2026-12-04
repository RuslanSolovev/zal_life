
// features/nutrition/ui/screens/pantry_screen.dart

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/nutrition_models.dart';
import '../../providers/nutrition_provider.dart';
import '../widgets/transfer_to_shopping_sheet.dart';
import 'add_pantry_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE — PANTRY
// Editorial / Premium / Warm minimalism
// ═══════════════════════════════════════════════════════════════════

class _P {
  static const bg = Color(0xFFF5F4EF);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202C27);
  static const muted = Color(0xFF89918B);
  static const line = Color(0xFFE9E9E2);

  static const green = Color(0xFF315D4A);
  static const greenLight = Color(0xFFE7EEE7);

  static const orange = Color(0xFFC77F5D);
  static const orangeLight = Color(0xFFF5E9E1);

  static const red = Color(0xFFB96F7D);
  static const redLight = Color(0xFFF5E8EB);

  static const blue = Color(0xFF7396B8);
  static const blueLight = Color(0xFFE9EFF5);

  static const gold = Color(0xFFB38A4E);
  static const goldLight = Color(0xFFF3EDE1);
}

class _Scale {
  final double value;

  _Scale(BuildContext context)
      : value = (MediaQuery.sizeOf(context).width / 390).clamp(0.86, 1.16);

  double call(double v) => v * value;
}

TextStyle _font({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = _P.ink,
  double height = 1.15,
  double spacing = 0,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

String _fmtNum(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  final s = v.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

String _itemsWord(int n) =>
    n == 1 ? 'позиция' : (n >= 2 && n <= 4 ? 'позиции' : 'позиций');

String _timesWord(int n) =>
    n == 1 ? 'раз' : (n >= 2 && n <= 4 ? 'раза' : 'раз');

String _categoryToAisle(String category) {
  switch (category) {
    case 'vegetables':
      return 'Овощи';
    case 'fruits':
      return 'Фрукты';
    case 'meat':
      return 'Мясо';
    case 'fish':
      return 'Рыба';
    case 'dairy':
      return 'Молочка';
    case 'bakery':
    case 'grains':
      return 'Бакалея';
    case 'drinks':
      return 'Напитки';
    case 'sweets':
      return 'Сладости';
    case 'sauces':
      return 'Соусы';
    default:
      return 'Другое';
  }
}

String _aisleEmoji(String aisle) {
  switch (aisle) {
    case 'Овощи':
      return '🥬';
    case 'Фрукты':
      return '🍎';
    case 'Мясо':
      return '🥩';
    case 'Рыба':
      return '🐟';
    case 'Молочка':
      return '🥛';
    case 'Хлеб':
      return '🥐';
    case 'Бакалея':
      return '🌾';
    case 'Заморозка':
      return '🧊';
    case 'Напитки':
      return '☕';
    case 'Сладости':
      return '🍫';
    case 'Соусы':
      return '🧂';
    default:
      return '🍽️';
  }
}

Color _aisleAccent(String aisle) {
  switch (aisle) {
    case 'Овощи':
      return const Color(0xFF6C9E88);
    case 'Фрукты':
      return const Color(0xFFFF8A65);
    case 'Мясо':
      return const Color(0xFFFF6B8B);
    case 'Рыба':
      return const Color(0xFF7EA8C6);
    case 'Молочка':
      return const Color(0xFFE0B65F);
    case 'Хлеб':
      return const Color(0xFFD4A04A);
    case 'Бакалея':
      return const Color(0xFF8DAE96);
    case 'Напитки':
      return const Color(0xFF6C9E88);
    case 'Сладости':
      return const Color(0xFFFF6B8B);
    case 'Соусы':
      return const Color(0xFFEF9563);
    default:
      return const Color(0xFF8E949B);
  }
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;

  if (diff == 0) return 'Сегодня';
  if (diff == 1) return 'Вчера';

  return '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.'
      '${d.year}';
}

String _shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}';

// ═══════════════════════════════════════════════════════════════════
// DATA AGGREGATES
// ═══════════════════════════════════════════════════════════════════

class _CatalogEntry {
  final String key;
  final String name;
  final String emoji;
  final String? productId;

  int count = 0;
  double totalSpent = 0;
  double lastQty = 1;
  String unit = 'шт';
  double? lastPrice;
  PriceBasis? lastBasis;
  String? category;
  String? fallback;
  DateTime lastAt = DateTime(2000);

  _CatalogEntry({
    required this.key,
    required this.name,
    required this.emoji,
    required this.productId,
  });
}

class _ProductStat {
  final String name;
  final String emoji;

  int count = 0;
  double spent = 0;
  double lastQty = 0;
  String unit = '';
  DateTime lastAt = DateTime(2000);

  _ProductStat({required this.name, required this.emoji});
}

class _AisleStat {
  final String aisle;

  int count = 0;
  double spent = 0;
  String topProduct = '';
  double topSpent = 0;

  _AisleStat(this.aisle);
}

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen>
    with TickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);

  final _stockSearch = TextEditingController();
  final _catalogSearch = TextEditingController();

  int _stockFilter = 0;
  int _period = 2;
  int _historyMode = 0;
  int _catalogSort = 0;

  @override
  void dispose() {
    _tab.dispose();
    _stockSearch.dispose();
    _catalogSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _Scale(context);
    final provider = context.watch<NutritionProvider>();

    final pantry = provider.pantryItems;
    final bought = provider.shoppingItems.where((i) => i.isBought).toList();
    final expiring =
        pantry.where((i) => i.daysUntilExpiry >= 0 && i.daysUntilExpiry <= 3).length;
    final expired = pantry.where((i) => i.daysUntilExpiry < 0).length;

    return Scaffold(
      backgroundColor: _P.bg,
      body: Column(
        children: [
          _topSection(
            provider: provider,
            pantryCount: pantry.length,
            boughtCount: bought.length,
            expiringCount: expiring,
            expiredCount: expired,
            s: s,
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              physics: const BouncingScrollPhysics(),
              children: [
                _stockTab(provider, s),
                _historyTab(provider, s),
                _catalogTab(provider, s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // TOP AREA
  // ═════════════════════════════════════════════════════════════════

  Widget _topSection({
    required NutritionProvider provider,
    required int pantryCount,
    required int boughtCount,
    required int expiringCount,
    required int expiredCount,
    required _Scale s,
  }) {
    return Container(
      color: _P.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(s(20), s(8), s(20), s(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _roundButton(
                    Icons.arrow_back_rounded,
                        () => Navigator.pop(context),
                    s,
                  ),
                  const Spacer(),
                  Text(
                    'ZAL LIFE  /  NUTRITION',
                    style: _font(
                      size: s(9),
                      weight: FontWeight.w800,
                      color: _P.muted,
                      spacing: 1.6,
                    ),
                  ),
                  const Spacer(),
                  _roundButton(
                    Icons.add_rounded,
                        () => _openAdd(provider),
                    s,
                    filled: true,
                  ),
                ],
              ),
              SizedBox(height: s(22)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'МОЁ ПРОСТРАНСТВО',
                          style: _font(
                            size: s(9),
                            weight: FontWeight.w800,
                            color: _P.green,
                            spacing: 1.7,
                          ),
                        ),
                        SizedBox(height: s(5)),
                        Text(
                          'Кладовая',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: s(34),
                            fontWeight: FontWeight.w600,
                            color: _P.ink,
                            height: 1.0,
                            letterSpacing: -1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.only(bottom: s(3)),
                    child: Text(
                      '${pantryCount.toString().padLeft(2, '0')} ITEMS',
                      style: _font(
                        size: s(9),
                        weight: FontWeight.w800,
                        color: _P.muted,
                        spacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: s(18)),
              _summaryStrip(
                pantryCount: pantryCount,
                expiringCount: expiringCount,
                expiredCount: expiredCount,
                boughtCount: boughtCount,
                s: s,
              ),
              SizedBox(height: s(18)),
              _tabs(s),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryStrip({
    required int pantryCount,
    required int expiringCount,
    required int expiredCount,
    required int boughtCount,
    required _Scale s,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: s(14), horizontal: s(13)),
      decoration: BoxDecoration(
        color: _P.white,
        borderRadius: BorderRadius.circular(s(18)),
        border: Border.all(color: _P.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryMetric(
              icon: '◉',
              value: '$pantryCount',
              label: 'НА ПОЛКАХ',
              color: _P.green,
              s: s,
            ),
          ),
          _verticalDivider(s),
          Expanded(
            child: _summaryMetric(
              icon: '◷',
              value: '$expiringCount',
              label: 'СКОРО',
              color: expiringCount > 0 ? _P.orange : _P.muted,
              s: s,
            ),
          ),
          _verticalDivider(s),
          Expanded(
            child: _summaryMetric(
              icon: '✓',
              value: '$boughtCount',
              label: 'КУПЛЕНО',
              color: _P.blue,
              s: s,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric({
    required String icon,
    required String value,
    required String label,
    required Color color,
    required _Scale s,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              icon,
              style: _font(size: s(12), weight: FontWeight.w800, color: color),
            ),
            SizedBox(width: s(5)),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: s(19),
                fontWeight: FontWeight.w800,
                color: _P.ink,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SizedBox(height: s(3)),
        Text(
          label,
          style: _font(
            size: s(8),
            weight: FontWeight.w800,
            color: _P.muted,
            spacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _verticalDivider(_Scale s) {
    return Container(
      height: s(34),
      width: 1,
      color: _P.line,
    );
  }

  Widget _tabs(_Scale s) {
    return Container(
      padding: EdgeInsets.all(s(4)),
      decoration: BoxDecoration(
        color: const Color(0xFFEAEAE3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tab,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: _P.white,
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.055),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: _P.ink,
        unselectedLabelColor: _P.muted,
        labelStyle: _font(size: s(11), weight: FontWeight.w800),
        unselectedLabelStyle: _font(size: s(11), weight: FontWeight.w600),
        tabs: const [
          Tab(text: 'Полки'),
          Tab(text: 'История'),
          Tab(text: 'Мои продукты'),
        ],
      ),
    );
  }

  Widget _roundButton(
      IconData icon,
      VoidCallback onTap,
      _Scale s, {
        bool filled = false,
      }) {
    return _PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: s(42),
        height: s(42),
        decoration: BoxDecoration(
          color: filled ? _P.green : _P.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: filled ? _P.green : _P.line,
          ),
          boxShadow: filled
              ? [
            BoxShadow(
              color: _P.green.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: Icon(
          icon,
          color: filled ? Colors.white : _P.ink,
          size: s(18),
        ),
      ),
    );
  }

  void _openAdd(NutritionProvider provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const AddPantryScreen(),
        ),
      ),
    );
  }

  void _snack(String text, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: _font(
              size: 13,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ═════════════════════════════════════════════════════════════════
  // STOCK TAB
  // ═════════════════════════════════════════════════════════════════

  Widget _stockTab(NutritionProvider provider, _Scale s) {
    final all = provider.pantryItems;
    final query = _stockSearch.text.trim().toLowerCase();

    var items = all.where((item) {
      if (query.isNotEmpty &&
          !item.displayName.toLowerCase().contains(query)) {
        return false;
      }

      if (_stockFilter == 1) {
        return item.daysUntilExpiry >= 0 && item.daysUntilExpiry <= 3;
      }

      if (_stockFilter == 2) return item.daysUntilExpiry < 0;
      return true;
    }).toList()
      ..sort((a, b) {
        final ae = a.expiresAt;
        final be = b.expiresAt;

        if (ae == null && be == null) return 0;
        if (ae == null) return 1;
        if (be == null) return -1;

        return ae.compareTo(be);
      });

    final expiredCount = all.where((i) => i.daysUntilExpiry < 0).length;
    final soonCount =
        all.where((i) => i.daysUntilExpiry >= 0 && i.daysUntilExpiry <= 3).length;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(s(20), s(16), s(20), s(12)),
          child: _searchField(
            _stockSearch,
            'Найти продукт на полках',
            s,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: s(20)),
          child: Row(
            children: [
              _filterChip(
                'Все',
                all.length,
                _stockFilter == 0,
                _P.green,
                    () => setState(() => _stockFilter = 0),
                s,
              ),
              SizedBox(width: s(7)),
              _filterChip(
                'Скоро',
                soonCount,
                _stockFilter == 1,
                _P.orange,
                    () => setState(() => _stockFilter = 1),
                s,
              ),
              SizedBox(width: s(7)),
              _filterChip(
                'Срок истёк',
                expiredCount,
                _stockFilter == 2,
                _P.red,
                    () => setState(() => _stockFilter = 2),
                s,
              ),
            ],
          ),
        ),
        SizedBox(height: s(12)),
        Expanded(
          child: items.isEmpty
              ? _empty(
            '🧺',
            query.isNotEmpty ? 'Ничего не найдено' : 'Пока пусто',
            query.isNotEmpty
                ? 'Попробуй изменить запрос'
                : 'Добавь продукты вручную или перенеси купленное из списка покупок',
            s,
            actionLabel: query.isEmpty ? 'Добавить продукт' : null,
            onAction: query.isEmpty ? () => _openAdd(provider) : null,
          )
              : ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(s(20), s(2), s(20), s(110)),
            itemCount: items.length,
            separatorBuilder: (_, __) => SizedBox(height: s(8)),
            itemBuilder: (_, i) => _stockTile(items[i], provider, s),
          ),
        ),
      ],
    );
  }

  Widget _stockTile(PantryItem item, NutritionProvider provider, _Scale s) {
    final product =
        provider.products.where((p) => p.id == item.productId).firstOrNull;

    final emoji = product?.categoryEmoji ?? '📦';
    final days = item.daysUntilExpiry;
    final expired = days < 0;
    final urgent = days >= 0 && days <= 1;
    final soon = days >= 0 && days <= 3;

    final accent = expired
        ? _P.red
        : urgent
        ? _P.orange
        : soon
        ? _P.gold
        : _P.green;

    final status = item.expiresAt == null
        ? 'Срок хранения не указан'
        : expired
        ? 'Срок годности истёк'
        : days == 0
        ? 'Лучше использовать сегодня'
        : days == 1
        ? 'Остался 1 день'
        : 'Ещё $days дн. · до ${_shortDate(item.expiresAt!)}';

    return Dismissible(
      key: Key('stock_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: s(22)),
        decoration: BoxDecoration(
          color: _P.redLight,
          borderRadius: BorderRadius.circular(s(17)),
        ),
        child: Icon(Icons.delete_outline_rounded, color: _P.red, size: s(22)),
      ),
      confirmDismiss: (_) => _confirm(
        'Убрать продукт?',
        '«${item.displayName}» исчезнет с полок.',
        'Убрать',
      ),
      onDismissed: (_) {
        provider.removeFromPantry(item.id);
        HapticFeedback.mediumImpact();
        _snack('«${item.displayName}» убран с полок', _P.red);
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(s(12), s(12), s(10), s(12)),
        decoration: BoxDecoration(
          color: _P.white,
          borderRadius: BorderRadius.circular(s(17)),
          border: Border.all(color: _P.line),
        ),
        child: Row(
          children: [
            Container(
              width: s(46),
              height: s(46),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.11),
                borderRadius: BorderRadius.circular(s(14)),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: TextStyle(fontSize: s(21))),
            ),
            SizedBox(width: s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _font(size: s(13), weight: FontWeight.w700),
                  ),
                  SizedBox(height: s(4)),
                  Text(
                    '${_fmtNum(item.quantity)} ${item.unit}',
                    style: _font(size: s(11), color: _P.muted),
                  ),
                  SizedBox(height: s(6)),
                  Row(
                    children: [
                      Container(
                        width: s(5),
                        height: s(5),
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: s(5)),
                      Expanded(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(
                            size: s(10),
                            weight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: s(8)),
            _iconAction(
              Icons.add_shopping_cart_rounded,
              _P.blue,
              _P.blueLight,
                  () => showTransferToShoppingSheet(
                context,
                provider,
                name: item.customName ?? item.displayName,
                productId: item.productId,
                quantity: item.quantity,
                unit: item.unit,
                isUrgent: expired || urgent,
              ),
              s,
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // HISTORY TAB
  // ═════════════════════════════════════════════════════════════════

  Widget _historyTab(NutritionProvider provider, _Scale s) {
    final now = DateTime.now();
    final cutoff = _period == 0
        ? now.subtract(const Duration(days: 7))
        : _period == 1
        ? now.subtract(const Duration(days: 30))
        : null;

    final bought = provider.shoppingItems
        .where((i) =>
    i.isBought && (cutoff == null || i.createdAt.isAfter(cutoff)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final totalSpent =
    bought.fold<double>(0, (sum, item) => sum + item.totalPrice);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(s(20), s(16), s(20), s(12)),
          child: Row(
            children: [
              _periodButton('7 дней', 0, s),
              SizedBox(width: s(6)),
              _periodButton('30 дней', 1, s),
              SizedBox(width: s(6)),
              _periodButton('Всё время', 2, s),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: s(20)),
          child: _spendingCard(
            totalSpent: totalSpent,
            count: bought.length,
            s: s,
          ),
        ),
        SizedBox(height: s(14)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: s(20)),
          child: Row(
            children: [
              _modeButton('По дням', 0, s),
              SizedBox(width: s(7)),
              _modeButton('Продукты', 1, s),
              SizedBox(width: s(7)),
              _modeButton('Категории', 2, s),
            ],
          ),
        ),
        SizedBox(height: s(12)),
        Expanded(
          child: bought.isEmpty
              ? _empty(
            '🧾',
            'История пока пуста',
            'Когда ты отметишь покупки, здесь появится статистика расходов',
            s,
          )
              : _historyMode == 0
              ? _historyByDays(bought, provider, s)
              : _historyMode == 1
              ? _historyByProducts(bought, provider, s)
              : _historyByAisles(bought, provider, s),
        ),
      ],
    );
  }

  Widget _periodButton(String label, int value, _Scale s) {
    final selected = _period == value;

    return Expanded(
      child: _PressScale(
        onTap: () => setState(() => _period = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: s(10)),
          decoration: BoxDecoration(
            color: selected ? _P.green : _P.white,
            borderRadius: BorderRadius.circular(s(11)),
            border: Border.all(color: selected ? _P.green : _P.line),
          ),
          child: Center(
            child: Text(
              label,
              style: _font(
                size: s(10),
                weight: FontWeight.w700,
                color: selected ? Colors.white : _P.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _spendingCard({
    required double totalSpent,
    required int count,
    required _Scale s,
  }) {
    return Container(
      padding: EdgeInsets.all(s(18)),
      decoration: BoxDecoration(
        color: _P.green,
        borderRadius: BorderRadius.circular(s(20)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -s(12),
            top: -s(25),
            child: Container(
              width: s(115),
              height: s(115),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: s(22),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'РАСХОДЫ ЗА ПЕРИОД',
                      style: _font(
                        size: s(9),
                        weight: FontWeight.w800,
                        color: Colors.white.withOpacity(0.65),
                        spacing: 1.2,
                      ),
                    ),
                    SizedBox(height: s(7)),
                    Text(
                      '${totalSpent.round()} ₽',
                      style: GoogleFonts.inter(
                        fontSize: s(29),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1.3,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: s(42),
                color: Colors.white.withOpacity(0.2),
              ),
              SizedBox(width: s(16)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$count',
                    style: GoogleFonts.inter(
                      fontSize: s(22),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _itemsWord(count),
                    style: _font(
                      size: s(10),
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeButton(String label, int value, _Scale s) {
    final selected = _historyMode == value;

    return _PressScale(
      onTap: () => setState(() => _historyMode = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: s(14), vertical: s(9)),
        decoration: BoxDecoration(
          color: selected ? _P.orangeLight : _P.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? _P.orange.withOpacity(0.25) : _P.line,
          ),
        ),
        child: Text(
          label,
          style: _font(
            size: s(10),
            weight: FontWeight.w700,
            color: selected ? _P.orange : _P.muted,
          ),
        ),
      ),
    );
  }

  Widget _historyByDays(
      List<ShoppingItem> bought,
      NutritionProvider provider,
      _Scale s,
      ) {
    final groups = <String, List<ShoppingItem>>{};

    for (final item in bought) {
      groups.putIfAbsent(_dayLabel(item.createdAt), () => []).add(item);
    }

    final keys = groups.keys.toList();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(20), s(2), s(20), s(100)),
      itemCount: keys.length,
      separatorBuilder: (_, __) => SizedBox(height: s(12)),
      itemBuilder: (_, i) {
        final day = keys[i];
        final items = groups[day]!;
        final dayTotal =
        items.fold<double>(0, (sum, item) => sum + item.totalPrice);

        return Container(
          padding: EdgeInsets.all(s(14)),
          decoration: BoxDecoration(
            color: _P.white,
            borderRadius: BorderRadius.circular(s(17)),
            border: Border.all(color: _P.line),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    day.toUpperCase(),
                    style: _font(
                      size: s(10),
                      weight: FontWeight.w800,
                      color: _P.orange,
                      spacing: 0.8,
                    ),
                  ),
                  SizedBox(width: s(8)),
                  Text(
                    '${items.length} ${_itemsWord(items.length)}',
                    style: _font(size: s(10), color: _P.muted),
                  ),
                  const Spacer(),
                  if (dayTotal > 0)
                    Text(
                      '${dayTotal.round()} ₽',
                      style: _font(
                        size: s(13),
                        weight: FontWeight.w800,
                        color: _P.green,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: s(10)),
                child: Divider(height: 1, color: _P.line),
              ),
              ...items.map((item) {
                final product = provider.products
                    .where((p) => p.id == item.productId)
                    .firstOrNull;

                return Padding(
                  padding: EdgeInsets.only(bottom: s(10)),
                  child: Row(
                    children: [
                      Text(
                        product?.categoryEmoji ?? '📦',
                        style: TextStyle(fontSize: s(16)),
                      ),
                      SizedBox(width: s(9)),
                      Expanded(
                        child: Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(
                            size: s(11),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${_fmtNum(item.quantity)} ${item.unit}',
                        style: _font(size: s(10), color: _P.muted),
                      ),
                      SizedBox(width: s(9)),
                      Text(
                        '${item.createdAt.hour.toString().padLeft(2, '0')}:'
                            '${item.createdAt.minute.toString().padLeft(2, '0')}',
                        style: _font(
                          size: s(10),
                          color: _P.muted,
                        ),
                      ),
                      if (item.totalPrice > 0) ...[
                        SizedBox(width: s(9)),
                        Text(
                          '${item.totalPrice.round()} ₽',
                          style: _font(
                            size: s(10),
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _historyByProducts(
      List<ShoppingItem> bought,
      NutritionProvider provider,
      _Scale s,
      ) {
    final map = <String, _ProductStat>{};

    for (final item in bought) {
      final key = item.displayName.toLowerCase().trim();
      final product = provider.products
          .where((p) => p.id == item.productId)
          .firstOrNull;

      final stat = map.putIfAbsent(
        key,
            () => _ProductStat(
          name: item.displayName,
          emoji: product?.categoryEmoji ?? '📦',
        ),
      );

      stat.count++;
      stat.spent += item.totalPrice;

      if (item.createdAt.isAfter(stat.lastAt)) {
        stat.lastAt = item.createdAt;
        stat.lastQty = item.quantity;
        stat.unit = item.unit;
      }
    }

    final stats = map.values.toList()
      ..sort((a, b) => b.spent.compareTo(a.spent));

    final maxSpent =
    stats.isEmpty ? 1.0 : stats.first.spent.clamp(1.0, double.infinity);

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(20), s(2), s(20), s(100)),
      itemCount: stats.length,
      separatorBuilder: (_, __) => SizedBox(height: s(8)),
      itemBuilder: (_, i) {
        final item = stats[i];
        final progress = (item.spent / maxSpent).clamp(0.0, 1.0);

        return Container(
          padding: EdgeInsets.all(s(13)),
          decoration: BoxDecoration(
            color: _P.white,
            borderRadius: BorderRadius.circular(s(16)),
            border: Border.all(color: _P.line),
          ),
          child: Row(
            children: [
              SizedBox(
                width: s(22),
                child: Text(
                  '${i + 1}'.padLeft(2, '0'),
                  style: _font(
                    size: s(9),
                    weight: FontWeight.w800,
                    color: _P.muted,
                  ),
                ),
              ),
              Text(item.emoji, style: TextStyle(fontSize: s(19))),
              SizedBox(width: s(11)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _font(size: s(12), weight: FontWeight.w700),
                    ),
                    SizedBox(height: s(4)),
                    Text(
                      '${item.count} ${_timesWord(item.count)} · '
                          'последний раз ${_fmtNum(item.lastQty)} ${item.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _font(size: s(9), color: _P.muted),
                    ),
                    SizedBox(height: s(8)),
                    _progressLine(progress, _P.orange, s),
                  ],
                ),
              ),
              SizedBox(width: s(10)),
              Text(
                '${item.spent.round()} ₽',
                style: _font(size: s(12), weight: FontWeight.w800),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _historyByAisles(
      List<ShoppingItem> bought,
      NutritionProvider provider,
      _Scale s,
      ) {
    final map = <String, _AisleStat>{};

    for (final item in bought) {
      final product = provider.products
          .where((p) => p.id == item.productId)
          .firstOrNull;

      final aisle = (item.category != null && item.category!.isNotEmpty)
          ? item.category!
          : _categoryToAisle(product?.category ?? 'other');

      final stat = map.putIfAbsent(aisle, () => _AisleStat(aisle));

      stat.count++;
      stat.spent += item.totalPrice;

      if (item.totalPrice > stat.topSpent) {
        stat.topSpent = item.totalPrice;
        stat.topProduct = item.displayName;
      }
    }

    final stats = map.values.toList()
      ..sort((a, b) => b.spent.compareTo(a.spent));

    final total = stats.fold<double>(0, (sum, item) => sum + item.spent);

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(20), s(2), s(20), s(100)),
      itemCount: stats.length,
      separatorBuilder: (_, __) => SizedBox(height: s(8)),
      itemBuilder: (_, i) {
        final item = stats[i];
        final accent = _aisleAccent(item.aisle);
        final pct = total > 0 ? item.spent / total : 0.0;

        return Container(
          padding: EdgeInsets.all(s(14)),
          decoration: BoxDecoration(
            color: _P.white,
            borderRadius: BorderRadius.circular(s(17)),
            border: Border.all(color: _P.line),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: s(42),
                    height: s(42),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(s(13)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _aisleEmoji(item.aisle),
                      style: TextStyle(fontSize: s(19)),
                    ),
                  ),
                  SizedBox(width: s(11)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.aisle,
                          style: _font(size: s(12), weight: FontWeight.w700),
                        ),
                        SizedBox(height: s(3)),
                        Text(
                          '${item.count} ${_itemsWord(item.count)}'
                              '${item.topProduct.isNotEmpty ? ' · ${item.topProduct}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(size: s(9), color: _P.muted),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: s(8)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.spent.round()} ₽',
                        style: _font(size: s(12), weight: FontWeight.w800),
                      ),
                      SizedBox(height: s(3)),
                      Text(
                        '${(pct * 100).round()}%',
                        style: _font(
                          size: s(10),
                          weight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: s(12)),
              _progressLine(pct.clamp(0.0, 1.0), accent, s),
            ],
          ),
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // CATALOG TAB
  // ═════════════════════════════════════════════════════════════════

  Widget _catalogTab(NutritionProvider provider, _Scale s) {
    final bought = provider.shoppingItems.where((i) => i.isBought).toList();
    final map = <String, _CatalogEntry>{};

    for (final item in bought) {
      final pid = item.productId;
      final hasPid = pid != null && pid.isNotEmpty;
      final key =
      hasPid ? 'p:$pid' : 'n:${item.displayName.toLowerCase().trim()}';

      final product =
          provider.products.where((p) => p.id == pid).firstOrNull;

      final entry = map.putIfAbsent(
        key,
            () => _CatalogEntry(
          key: key,
          name: item.displayName,
          emoji: product?.categoryEmoji ?? '📦',
          productId: pid,
        ),
      );

      entry.count++;
      entry.totalSpent += item.totalPrice;

      if (item.createdAt.isAfter(entry.lastAt)) {
        entry.lastAt = item.createdAt;
        entry.lastQty = item.quantity;
        entry.unit = item.unit;
        entry.lastPrice = item.estimatedPrice;
        entry.lastBasis = item.priceBasis;
        entry.category = item.category ?? entry.category;
        entry.fallback = item.fallbackName ?? entry.fallback;
      }
    }

    final query = _catalogSearch.text.trim().toLowerCase();

    final entries = map.values
        .where((e) => query.isEmpty || e.name.toLowerCase().contains(query))
        .toList();

    switch (_catalogSort) {
      case 0:
        entries.sort((a, b) => b.count.compareTo(a.count));
        break;
      case 1:
        entries.sort((a, b) => b.lastAt.compareTo(a.lastAt));
        break;
      default:
        entries.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }

    final active = provider.activeShoppingList;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(s(20), s(16), s(20), s(12)),
          child: _searchField(
            _catalogSearch,
            'Найти в истории покупок',
            s,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: s(20)),
          child: Row(
            children: [
              _sortButton('Частые', 0, s),
              SizedBox(width: s(6)),
              _sortButton('Недавние', 1, s),
              SizedBox(width: s(6)),
              _sortButton('А–Я', 2, s),
              const Spacer(),
              Text(
                '${entries.length} ПРОДУКТОВ',
                style: _font(
                  size: s(8),
                  weight: FontWeight.w800,
                  color: _P.muted,
                  spacing: 0.7,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s(12)),
        Expanded(
          child: entries.isEmpty
              ? _empty(
            '📚',
            'Каталог формируется',
            'Каждый купленный продукт сохраняется здесь, чтобы его можно было добавить повторно',
            s,
          )
              : ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(s(20), s(2), s(20), s(100)),
            itemCount: entries.length,
            separatorBuilder: (_, __) => SizedBox(height: s(8)),
            itemBuilder: (_, i) {
              final entry = entries[i];
              final inList = active
                  .where(
                    (item) =>
                item.displayName.toLowerCase().trim() ==
                    entry.name.toLowerCase().trim(),
              )
                  .length;

              return _catalogTile(entry, inList, provider, s);
            },
          ),
        ),
      ],
    );
  }

  Widget _sortButton(String label, int value, _Scale s) {
    final selected = _catalogSort == value;

    return _PressScale(
      onTap: () => setState(() => _catalogSort = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: s(11), vertical: s(8)),
        decoration: BoxDecoration(
          color: selected ? _P.goldLight : _P.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? _P.gold.withOpacity(0.3) : _P.line,
          ),
        ),
        child: Text(
          label,
          style: _font(
            size: s(9),
            weight: FontWeight.w700,
            color: selected ? _P.gold : _P.muted,
          ),
        ),
      ),
    );
  }

  Widget _catalogTile(
      _CatalogEntry entry,
      int inList,
      NutritionProvider provider,
      _Scale s,
      ) {
    return _PressScale(
      onTap: () => _quickAdd(entry, provider),
      child: Container(
        padding: EdgeInsets.all(s(12)),
        decoration: BoxDecoration(
          color: _P.white,
          borderRadius: BorderRadius.circular(s(17)),
          border: Border.all(color: _P.line),
        ),
        child: Row(
          children: [
            Container(
              width: s(46),
              height: s(46),
              decoration: BoxDecoration(
                color: _P.goldLight,
                borderRadius: BorderRadius.circular(s(14)),
              ),
              alignment: Alignment.center,
              child: Text(
                entry.emoji,
                style: TextStyle(fontSize: s(21)),
              ),
            ),
            SizedBox(width: s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _font(size: s(12), weight: FontWeight.w700),
                        ),
                      ),
                      if (inList > 0) ...[
                        SizedBox(width: s(5)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: s(6),
                            vertical: s(3),
                          ),
                          decoration: BoxDecoration(
                            color: _P.greenLight,
                            borderRadius: BorderRadius.circular(s(6)),
                          ),
                          child: Text(
                            inList > 1 ? 'В списке ×$inList' : 'В списке',
                            style: _font(
                              size: s(8),
                              weight: FontWeight.w700,
                              color: _P.green,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: s(5)),
                  Text(
                    'Покупали ${entry.count} ${_timesWord(entry.count)}',
                    style: _font(size: s(9), color: _P.muted),
                  ),
                  SizedBox(height: s(3)),
                  Text(
                    '${_fmtNum(entry.lastQty)} ${entry.unit}'
                        ' · ${_shortDate(entry.lastAt)}'
                        '${entry.lastPrice != null && entry.lastPrice! > 0 ? ' · ${entry.lastPrice!.round()} ₽' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _font(size: s(9), color: _P.muted),
                  ),
                ],
              ),
            ),
            SizedBox(width: s(10)),
            Container(
              width: s(36),
              height: s(36),
              decoration: BoxDecoration(
                color: _P.green,
                borderRadius: BorderRadius.circular(s(12)),
              ),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: s(19),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _quickAdd(_CatalogEntry entry, NutritionProvider provider) {
    provider.addShoppingItem(
      productId: entry.productId,
      customName: entry.name,
      quantity: entry.lastQty,
      unit: entry.unit,
      estimatedPrice: entry.lastPrice,
      priceBasis: entry.lastBasis ?? PriceBasis.perKg,
      fallbackName: entry.fallback,
      category: entry.category,
    );

    HapticFeedback.mediumImpact();
    _snack('«${entry.name}» добавлен в список покупок', _P.green);
  }

  // ═════════════════════════════════════════════════════════════════
  // SHARED COMPONENTS
  // ═════════════════════════════════════════════════════════════════

  Widget _searchField(
      TextEditingController controller,
      String hint,
      _Scale s,
      ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: s(14)),
      decoration: BoxDecoration(
        color: _P.white,
        borderRadius: BorderRadius.circular(s(14)),
        border: Border.all(color: _P.line),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: _P.muted, size: s(19)),
          SizedBox(width: s(10)),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: (_) => setState(() {}),
              style: _font(size: s(12)),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: _font(size: s(12), color: _P.muted),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: s(14)),
                isDense: true,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            _PressScale(
              onTap: () {
                controller.clear();
                setState(() {});
              },
              child: Icon(
                Icons.close_rounded,
                color: _P.muted,
                size: s(17),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(
      String label,
      int count,
      bool selected,
      Color accent,
      VoidCallback onTap,
      _Scale s,
      ) {
    return _PressScale(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: s(13), vertical: s(9)),
        decoration: BoxDecoration(
          color: selected ? accent : _P.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? accent : _P.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: _font(
                size: s(10),
                weight: FontWeight.w700,
                color: selected ? Colors.white : _P.muted,
              ),
            ),
            SizedBox(width: s(6)),
            Text(
              '$count',
              style: _font(
                size: s(9),
                weight: FontWeight.w800,
                color: selected ? Colors.white.withOpacity(0.8) : _P.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconAction(
      IconData icon,
      Color color,
      Color background,
      VoidCallback onTap,
      _Scale s,
      ) {
    return _PressScale(
      onTap: onTap,
      child: Container(
        width: s(36),
        height: s(36),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(s(11)),
        ),
        child: Icon(icon, color: color, size: s(17)),
      ),
    );
  }

  Widget _progressLine(double value, Color color, _Scale s) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: SizedBox(
        height: s(4),
        child: LinearProgressIndicator(
          value: value,
          backgroundColor: _P.line,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    );
  }

  Widget _empty(
      String emoji,
      String title,
      String subtitle,
      _Scale s, {
        String? actionLabel,
        VoidCallback? onAction,
      }) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(s(30)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: s(76),
              height: s(76),
              decoration: BoxDecoration(
                color: _P.white,
                shape: BoxShape.circle,
                border: Border.all(color: _P.line),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: TextStyle(fontSize: s(32))),
            ),
            SizedBox(height: s(19)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.playfairDisplay(
                fontSize: s(21),
                fontWeight: FontWeight.w600,
                color: _P.ink,
              ),
            ),
            SizedBox(height: s(8)),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: s(270)),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: _font(
                  size: s(11),
                  color: _P.muted,
                  height: 1.55,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: s(20)),
              _PressScale(
                onTap: onAction,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: s(18),
                    vertical: s(12),
                  ),
                  decoration: BoxDecoration(
                    color: _P.green,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    actionLabel,
                    style: _font(
                      size: s(11),
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<bool> _confirm(
      String title,
      String text,
      String action,
      ) async {
    final s = _Scale(context);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _P.white,
        insetPadding: EdgeInsets.symmetric(horizontal: s(28)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(s(22)),
        ),
        child: Padding(
          padding: EdgeInsets.all(s(21)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: s(42),
                height: s(42),
                decoration: BoxDecoration(
                  color: _P.redLight,
                  borderRadius: BorderRadius.circular(s(13)),
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: _P.red,
                  size: s(20),
                ),
              ),
              SizedBox(height: s(16)),
              Text(
                title,
                style: _font(size: s(17), weight: FontWeight.w800),
              ),
              SizedBox(height: s(8)),
              Text(
                text,
                style: _font(
                  size: s(12),
                  color: _P.muted,
                  height: 1.5,
                ),
              ),
              SizedBox(height: s(22)),
              Row(
                children: [
                  Expanded(
                    child: _dialogButton(
                      'Отмена',
                      false,
                          () => Navigator.pop(ctx, false),
                      s,
                    ),
                  ),
                  SizedBox(width: s(9)),
                  Expanded(
                    child: _dialogButton(
                      action,
                      true,
                          () => Navigator.pop(ctx, true),
                      s,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return result == true;
  }

  Widget _dialogButton(
      String label,
      bool destructive,
      VoidCallback onTap,
      _Scale s,
      ) {
    return _PressScale(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: s(12)),
        decoration: BoxDecoration(
          color: destructive ? _P.red : _P.bg,
          borderRadius: BorderRadius.circular(s(12)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: _font(
            size: s(11),
            weight: FontWeight.w700,
            color: destructive ? Colors.white : _P.ink,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PRESS INTERACTION
// ═══════════════════════════════════════════════════════════════════

class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _PressScale({
    required this.child,
    required this.onTap,
  });

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

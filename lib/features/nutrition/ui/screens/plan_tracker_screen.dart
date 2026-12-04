// features/nutrition/ui/screens/plan_tracker_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/nutrition_models.dart';
import '../../models/nutrition_program.dart';
import '../../providers/nutrition_provider.dart';
import '../widgets/water_tap_card.dart';

/// Короткая тактильная последовательность для действий БЕЗ пересчёта цифр.
/// Реальный вибросигнал + impact — то, что чувствуется на этом устройстве.
Future<void> _playHapticPulses(int count, {int intervalMs = 82}) async {
  for (var i = 0; i < count; i++) {
    try {
      await HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 28));
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 28));
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Haptics must never interrupt the nutrition action.
    }
    if (i < count - 1) {
      await Future.delayed(Duration(milliseconds: intervalMs));
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
// SYNCED FEEDBACK ENGINE — цифры и вибрация на одном таймере
// ═══════════════════════════════════════════════════════════════════════

const int _kCalorieSyncMs = 1000;
const int _kCaloriePulses = 6;

class _SyncedCountRun {
  _SyncedCountRun({required this.onValue, required this.onFinished});

  final void Function(double value) onValue;
  final void Function() onFinished;

  static const int _tickMs = 16;
  static const int _impactDelayMs = 28;
  static const int _minGapMs = 80;
  static const int _maxGapMs = 140;

  Timer? _timer;
  Stopwatch? _watch;
  double _from = 0;
  double _to = 0;
  double _current = 0;
  int _durationMs = _kCalorieSyncMs;
  int _gapMs = _minGapMs;
  int _nextPulseMs = 0;
  int _lastFireMs = -1000;
  int _pulseCount = 0;
  int _pulseTarget = _kCaloriePulses;
  bool _active = false;

  bool get active => _active;
  double get current => _current;
  double get target => _to;

  void start({
    required double from,
    required double to,
    required int durationMs,
    required int pulses,
  }) {
    _timer?.cancel();
    _from = from;
    _to = to;
    _current = from;
    _durationMs = durationMs < 200 ? 200 : durationMs;
    final wanted = pulses < 2 ? 2 : pulses;
    _pulseTarget = wanted;
    _pulseCount = 0;
    final slots = wanted - 1;
    final trainMs = math.min(_durationMs * 0.72, slots * _maxGapMs);
    _gapMs = (trainMs / slots).round().clamp(_minGapMs, _maxGapMs).toInt();
    _active = true;
    _lastFireMs = -1000;
    _firePulse();
    _nextPulseMs = _gapMs;
    onValue(_current);
    _watch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), _step);
  }

  void retarget(double to) {
    if (!_active) {
      _current = to;
      _to = to;
      onValue(to);
      onFinished();
      return;
    }
    final elapsed = _watch?.elapsedMilliseconds ?? _durationMs;
    final remaining = (_durationMs - elapsed).clamp(320, _durationMs).toInt();
    _from = _current;
    _to = to;
    _durationMs = remaining;
    _watch = Stopwatch()..start();
    _lastFireMs = -1000;
    _nextPulseMs = _gapMs;
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _watch = null;
    _active = false;
  }

  void _step(Timer timer) {
    final watch = _watch;
    if (watch == null) return;
    final elapsedMs = watch.elapsedMilliseconds;

    while (_pulseCount < _pulseTarget &&
        _nextPulseMs < _durationMs &&
        elapsedMs >= _nextPulseMs) {
      _firePulse();
      _nextPulseMs += _gapMs;
    }

    final p = (elapsedMs / _durationMs).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(p);
    _current = _from + (_to - _from) * eased;
    onValue(_current);

    if (p >= 1.0) {
      _current = _to;
      onValue(_to);
      cancel();
      onFinished();
    }
  }

  void _firePulse() {
    final now = _watch?.elapsedMilliseconds ?? 0;
    if (now - _lastFireMs < 45 || _pulseCount >= _pulseTarget) return;
    _lastFireMs = now;
    _pulseCount++;
    try {
      HapticFeedback.vibrate();
      Future.delayed(const Duration(milliseconds: _impactDelayMs), () {
        if (!_active) return;
        try {
          HapticFeedback.heavyImpact();
        } catch (_) {}
      });
    } catch (_) {
      // Haptics must never interrupt the nutrition action.
    }
  }
}

double _entryCalories(NutritionProvider provider, FoodDiaryEntry entry) {
  final product = provider.products
      .where((item) => item.id == entry.productId)
      .firstOrNull ??
      provider.products
          .where((item) => _foodKey(item.name) == _foodKey(entry.productName))
          .firstOrNull;
  if (product == null) return entry.calories;
  return product.calories * entry.grams / 100.0;
}

double _entriesCalories(
    NutritionProvider provider, Iterable<FoodDiaryEntry> entries) {
  var sum = 0.0;
  for (final entry in entries) {
    sum += _entryCalories(provider, entry);
  }
  return sum;
}

// ═══════════════════════════════════════════════════════════════════════
// ZAL LIFE — PLAN TRACKER · NEON NUTRITION LAB
// Палитра: глубокая страница + заметно светлее карточки + цветные акценты
// ═══════════════════════════════════════════════════════════════════════

class _T {
  // Страница — самая тёмная плоскость
  static const bg = Color(0xFF070C0B);
  static const bgTop = Color(0xFF0D1614);
  static const bgBottom = Color(0xFF05090A);

  // Лестница поверхностей: каждый шаг заметно светлее предыдущего
  static const surface = Color(0xFF1B2422);
  static const surface2 = Color(0xFF24302C);
  static const surface3 = Color(0xFF303E39);
  static const surfaceHi = Color(0xFF3D4E47);

  // Бренд и акценты
  static const lime = Color(0xFFD4FF3D);
  static const limeDark = Color(0xFFA9E022);
  static const limeSoft = Color(0xFF33491B);
  static const mint = Color(0xFF4FE3A6);
  static const cyan = Color(0xFF3FD9E8);
  static const blue = Color(0xFF63A8FF);
  static const purple = Color(0xFFB98CFF);
  static const orange = Color(0xFFFF9A4D);
  static const amber = Color(0xFFFFC44D);
  static const pink = Color(0xFFFF6F97);
  static const red = Color(0xFFFF5C5C);

  // Текст
  static const white = Color(0xFFFFFFFF);
  static const text = Color(0xFFE8F0EA);
  static const muted = Color(0xFF9FB2A8);
  static const faint = Color(0xFF6E8279);

  // Линии
  static const border = Color(0xFF3A4A44);
  static const borderLight = Color(0xFF50635B);
}

TextStyle _display({
  double size = 22,
  FontWeight weight = FontWeight.w700,
  Color color = _T.white,
  double height = 1.05,
  double spacing = -0.8,
}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

TextStyle _body({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = _T.text,
  double height = 1.35,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

TextStyle _mono({
  double size = 10,
  FontWeight weight = FontWeight.w700,
  Color color = _T.muted,
  double spacing = 1.1,
}) =>
    GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
    );

/// Единая «живая» панель: градиент из светлой поверхности в базовую,
/// цветная рамка и мягкое свечение акцента. Карточки больше не сливаются.
BoxDecoration _panelDecoration({
  Color? accent,
  double radius = 19,
  double tint = 0.10,
  bool glow = false,
  double borderWidth = 1,
}) {
  final a = accent ?? _T.surfaceHi;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(a.withValues(alpha: tint), _T.surface2),
        _T.surface,
      ],
    ),
    border: Border.all(
      color: accent == null
          ? _T.border
          : Color.alphaBlend(accent.withValues(alpha: 0.34), _T.border),
      width: borderWidth,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.38),
        blurRadius: 20,
        offset: const Offset(0, 9),
      ),
      if (glow && accent != null)
        BoxShadow(
          color: accent.withValues(alpha: 0.16),
          blurRadius: 28,
          spreadRadius: -6,
        ),
    ],
  );
}

BoxDecoration _insetDecoration({Color? accent, double radius = 13}) {
  final a = accent ?? _T.surfaceHi;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(a.withValues(alpha: 0.13), _T.surface3),
        _T.surface2,
      ],
    ),
    border: Border.all(
      color: accent == null
          ? _T.border
          : Color.alphaBlend(accent.withValues(alpha: 0.30), _T.border),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════
// GLOBAL HELPERS
// ═══════════════════════════════════════════════════════════════════════

String _plural(int n, String one, String few, String many) {
  if (n % 10 == 1 && n % 100 != 11) return one;
  if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) return few;
  return many;
}

Color _mealColor(MealType type) {
  switch (type) {
    case MealType.breakfast:
      return _T.amber;
    case MealType.lunch:
      return _T.lime;
    case MealType.dinner:
      return _T.cyan;
    default:
      return _T.purple;
  }
}

String _foodKey(String value) => value.trim().toLowerCase();

class _LiveNutritionTotals {
  final double calories;
  final double protein;
  final double fat;
  final double carbs;
  final double waterMl;

  const _LiveNutritionTotals({
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.waterMl,
  });

  _LiveNutritionTotals copyWith({double? calories, double? waterMl}) =>
      _LiveNutritionTotals(
        calories: calories ?? this.calories,
        protein: protein,
        fat: fat,
        carbs: carbs,
        waterMl: waterMl ?? this.waterMl,
      );
}

_LiveNutritionTotals _liveNutritionTotals(
    NutritionProvider provider, DateTime date) {
  var calories = 0.0;
  var protein = 0.0;
  var fat = 0.0;
  var carbs = 0.0;
  for (final entry in provider.getEntriesForDate(date)) {
    final product = provider.products
        .where((item) => item.id == entry.productId)
        .firstOrNull ??
        provider.products
            .where((item) => _foodKey(item.name) == _foodKey(entry.productName))
            .firstOrNull;
    if (product == null) {
      calories += entry.calories;
      protein += entry.protein;
      fat += entry.fat;
      carbs += entry.carbs;
      continue;
    }
    final factor = entry.grams / 100.0;
    calories += product.calories * factor;
    protein += product.protein * factor;
    fat += product.fat * factor;
    carbs += product.carbs * factor;
  }
  final storedSummary = provider.getSummaryForDate(date);
  return _LiveNutritionTotals(
    calories: calories,
    protein: protein,
    fat: fat,
    carbs: carbs,
    waterMl: storedSummary.waterMl.toDouble(),
  );
}

double _templateCaloriesFromProducts(
    NutritionProvider provider, dynamic template) {
  if (template == null) return 0;
  var total = 0.0;
  var matched = 0;
  for (final item in template.items) {
    final product = provider.products
        .where((p) => _foodKey(p.name) == _foodKey(item.name.toString()))
        .firstOrNull;
    if (product == null) continue;
    final grams = (item.grams as num).toDouble();
    total += product.calories * grams / 100.0;
    matched++;
  }
  if (matched == 0) return (template.caloriesPerPortion as num).toDouble();
  return total;
}

double _ingredientCalories(
    NutritionProvider provider, dynamic template, Set<String> excluded) {
  if (template == null || excluded.isEmpty) return 0;
  var total = 0.0;
  for (var i = 0; i < template.items.length; i++) {
    if (!excluded.contains('idx_$i')) continue;
    final item = template.items[i];
    final product = provider.products
        .where((p) => _foodKey(p.name) == _foodKey(item.name.toString()))
        .firstOrNull;
    if (product != null) {
      final grams = (item.grams as num).toDouble();
      total += product.calories * grams / 100.0;
    }
  }
  return total;
}

double _currentPlanMealCalories(
    NutritionProvider provider, PlanMeal meal, Set<String> excluded) {
  final rawId = meal.templateId ?? '';
  if (rawId.isEmpty) return 0;
  final isProduct = rawId.startsWith('PROD:');
  final cleanId = isProduct ? rawId.replaceFirst('PROD:', '') : rawId;
  final portions = meal.portions ?? 1.0;
  if (isProduct) {
    final product =
        provider.products.where((p) => p.id == cleanId).firstOrNull;
    return (product?.calories ?? 0) * portions;
  }
  final template =
      provider.templates.where((t) => t.id == cleanId).firstOrNull;
  if (template == null) return 0;
  final base = _templateCaloriesFromProducts(provider, template);
  final excludedKcal = _ingredientCalories(provider, template, excluded);
  return (base - excludedKcal).clamp(0.0, double.infinity).toDouble() * portions;
}

// ═══════════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════════

class PlanTrackerScreen extends StatefulWidget {
  const PlanTrackerScreen({super.key});

  @override
  State<PlanTrackerScreen> createState() => _PlanTrackerScreenState();
}

class _PlanTrackerScreenState extends State<PlanTrackerScreen> {
  late DateTime _selectedDate;
  final ScrollController _scrollCtrl = ScrollController();

  static const double _kcalTol = 0.15;
  static const double _macroTol = 0.10;
  static const String _excludedPrefsKey =
      'zal_plan_tracker_excluded_ingredients_v1';

  bool _weekExpanded = false;
  bool _dayExpanded = false;
  bool _compactHeader = false;
  bool _exclusionsLoaded = false;
  Map<String, Set<String>> _excludedByMealId = {};

  final ValueNotifier<double?> _calorieDisplay = ValueNotifier<double?>(null);
  late final _SyncedCountRun _calorieRun;
  double _calorieTarget = 0;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _calorieRun = _SyncedCountRun(
      onValue: (v) => _calorieDisplay.value = v,
      onFinished: _onCalorieRunFinished,
    );
    _scrollCtrl.addListener(_handleScroll);
    _loadMealIngredientPreferences();
  }

  void _handleScroll() {
    if (!_scrollCtrl.hasClients) return;
    final next = _scrollCtrl.offset > 250;
    if (next != _compactHeader && mounted) {
      setState(() => _compactHeader = next);
    }
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_handleScroll);
    _calorieRun.cancel();
    _calorieDisplay.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onCalorieRunFinished() {
    _calorieDisplay.value = null;
    if (!mounted) return;
    final provider = context.read<NutritionProvider>();
    _calorieTarget = _liveNutritionTotals(provider, _selectedDate).calories;
  }

  /// Вибрация + перебор калорий стартуют ДО первого await.
  void _startCalorieSync(NutritionProvider provider, double delta) {
    if (delta.abs() < 0.5) return;
    final live = _liveNutritionTotals(provider, _selectedDate).calories;
    final base = _calorieRun.active ? _calorieTarget : live;
    final from = _calorieRun.active ? _calorieRun.current : live;
    _calorieTarget = base + delta;
    _calorieRun.start(
      from: from,
      to: _calorieTarget,
      durationMs: _kCalorieSyncMs,
      pulses: _kCaloriePulses,
    );
  }

  void _settleCalories(NutritionProvider provider) {
    if (!mounted) return;
    final actual = _liveNutritionTotals(provider, _selectedDate).calories;
    if ((actual - _calorieTarget).abs() <= 0.5) return;
    _calorieTarget = actual;
    if (_calorieRun.active) {
      _calorieRun.retarget(actual);
    } else {
      _calorieDisplay.value = null;
    }
  }

  /// Налив, цифры и вибропоезд живут внутри WaterTapCard. Здесь только запись.
  Future<void> _onAddWater(NutritionProvider provider, int ml) async {
    await provider.addWater(ml, date: _selectedDate);
  }

  void _selectDate(DateTime date, {bool collapseDay = true}) {
    _calorieRun.cancel();
    _calorieDisplay.value = null;
    _calorieTarget = 0;
    setState(() {
      _selectedDate = date;
      _weekExpanded = false;
      if (collapseDay) _dayExpanded = false;
    });
  }

  Future<void> _loadMealIngredientPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_excludedPrefsKey);
      if (raw == null || raw.isEmpty) {
        if (mounted) setState(() => _exclusionsLoaded = true);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final restored = <String, Set<String>>{};
        for (final entry in decoded.entries) {
          final value = entry.value;
          if (value is List) {
            restored[entry.key] = value.whereType<String>().toSet();
          }
        }
        if (mounted) {
          setState(() {
            _excludedByMealId = restored;
            _exclusionsLoaded = true;
          });
        }
      } else if (mounted) {
        setState(() => _exclusionsLoaded = true);
      }
    } catch (_) {
      if (mounted) setState(() => _exclusionsLoaded = true);
    }
  }

  Future<void> _saveMealIngredientExclusions(
      String mealId, Set<String> excluded) async {
    if (!_exclusionsLoaded) await _loadMealIngredientPreferences();
    final next = Map<String, Set<String>>.from(_excludedByMealId);
    if (excluded.isEmpty) {
      next.remove(mealId);
    } else {
      next[mealId] = Set<String>.from(excluded);
    }
    if (mounted) setState(() => _excludedByMealId = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _excludedPrefsKey,
        jsonEncode(next.map((key, value) => MapEntry(key, value.toList()))),
      );
    } catch (_) {
      // The current screen still works even if local preferences are unavailable.
    }
  }

  Future<void> _onMealExclusionsChanged(
      String mealId, Set<String> excluded) async {
    final current = _excludedByMealId[mealId] ?? const <String>{};
    final unchanged =
        current.length == excluded.length && current.containsAll(excluded);
    if (unchanged) return;
    await _saveMealIngredientExclusions(mealId, excluded);
    // Вибрация идёт только от поезда калорий, если он запущен.
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NutritionProvider>();
    final program = provider.activeProgram;
    if (program == null) return _emptyState(context);

    final days = provider.planDays
        .where((d) => d.programId == program.id)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (days.isNotEmpty) {
      if (_selectedDate.isBefore(days.first.date)) {
        _selectedDate = days.first.date;
      }
      if (_selectedDate.isAfter(days.last.date)) {
        _selectedDate = days.last.date;
      }
    }

    final day = days.where((d) => _sameDay(d.date, _selectedDate)).firstOrNull;
    final allMeals = day == null
        ? <PlanMeal>[]
        : provider
        .getMealsForDay(_selectedDate)
        .where((m) => (m.templateId ?? '').isNotEmpty)
        .toList();

    final groupedMeals = <MealType, List<PlanMeal>>{};
    for (final meal in allMeals) {
      groupedMeals.putIfAbsent(meal.mealType, () => []).add(meal);
    }

    final summary = _liveNutritionTotals(provider, _selectedDate);
    final dayGoals = provider.getGoalsForDate(_selectedDate);
    final completedDays = _countCompletedDays(provider, program, days);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _T.bg,
        body: Stack(
          children: [
            const Positioned.fill(child: _PageBackdrop()),
            Positioned.fill(
              child: RawScrollbar(
                controller: _scrollCtrl,
                thumbColor: _T.lime.withValues(alpha: 0.55),
                thickness: 5,
                radius: const Radius.circular(8),
                padding: const EdgeInsets.only(right: 3, top: 8, bottom: 8),
                interactive: true,
                child: CustomScrollView(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _hero(context, provider, program, days, completedDays),
                    ),
                    SliverToBoxAdapter(child: _weekStrip(context, program, days)),
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    SliverToBoxAdapter(child: _weekOverview(context, provider, days)),
                    const SliverToBoxAdapter(child: SizedBox(height: 28)),
                    SliverToBoxAdapter(
                      child: _dayContent(context, provider, program, day,
                          groupedMeals, summary, dayGoals),
                    ),
                    SliverToBoxAdapter(
                      child: _statsAndHeatmap(context, provider, program, days),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 110)),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: IgnorePointer(
                  ignoring: !_compactHeader,
                  child: AnimatedSlide(
                    offset: _compactHeader ? Offset.zero : const Offset(0, -1),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: _compactHeader ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: _compactTopBar(context, provider, program, days),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: _fab(context, provider, day),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // HERO
  // ═══════════════════════════════════════════════════════════════════

  Widget _hero(BuildContext context, NutritionProvider provider,
      NutritionProgram program, List<PlanDay> days, int completed) {
    final total = days.length;
    final pct = total > 0 ? completed / total : 0.0;
    final dayIndex = days.indexWhere((d) => _sameDay(d.date, _selectedDate));
    final hasBg = (program.backgroundImage ?? '').isNotEmpty;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _iconButton(Icons.arrow_back_rounded, () => Navigator.pop(context),
                onImage: hasBg),
            const Spacer(),
            _labPill(onImage: hasBg),
            const Spacer(),
            _iconButton(
              Icons.flag_rounded,
                  () => _showProgramOptions(context, provider, program),
              onImage: hasBg,
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_T.lime, _T.limeDark],
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: _T.lime.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Text('TRACK MODE',
                  style: _mono(color: _T.bg, size: 9, spacing: 1.2)),
            ),
            const SizedBox(width: 10),
            Text(
              'DAY ${dayIndex + 1} / $total',
              style: _mono(
                size: 10,
                color: hasBg ? Colors.white.withValues(alpha: 0.85) : _T.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _weekdayRu(_selectedDate.weekday).toUpperCase(),
                    style: _mono(size: 10, color: _T.lime, spacing: 2),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_selectedDate.day}',
                        style: _display(
                          size: 56,
                          weight: FontWeight.w800,
                          color: _T.white,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          _monthRu(_selectedDate.month),
                          style: _display(
                            size: 22,
                            weight: FontWeight.w400,
                            color: hasBg
                                ? Colors.white.withValues(alpha: 0.8)
                                : _T.muted,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    program.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _display(
                      size: 18,
                      weight: FontWeight.w500,
                      color: hasBg
                          ? Colors.white.withValues(alpha: 0.95)
                          : _T.text,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chipOnImage(
                          '🎯 ${program.targetCalories.round()} ккал', hasBg, _T.lime),
                      if (program.mode == ProgramMode.byMeals)
                        _chipOnImage('🍽 По расписанию', hasBg, _T.cyan),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            _progressRing(pct, completed, total, hasBg),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: hasBg
                    ? Colors.white.withValues(alpha: 0.25)
                    : _T.border,
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                'День ${dayIndex + 1} из $total',
                style: _body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: hasBg
                      ? Colors.white.withValues(alpha: 0.95)
                      : _T.text,
                ),
              ),
              const Spacer(),
              Text(
                '${_fmtDate(program.startDate)} — ${_fmtDate(program.endDate)}',
                style: _mono(
                  size: 10,
                  color: hasBg
                      ? Colors.white.withValues(alpha: 0.75)
                      : _T.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        image: hasBg
            ? DecorationImage(
          image: AssetImage(program.backgroundImage!),
          fit: BoxFit.cover,
          onError: (_, __) {},
        )
            : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: hasBg
              ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.35),
              Colors.black.withValues(alpha: 0.78),
            ],
          )
              : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                  _T.lime.withValues(alpha: 0.10), _T.surface),
              _T.bgTop,
              _T.bg,
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: SafeArea(bottom: false, child: content),
      ),
    );
  }

  Widget _compactTopBar(
      BuildContext context,
      NutritionProvider provider,
      NutritionProgram program,
      List<PlanDay> days,
      ) {
    final dayIndex = days.indexWhere((d) => _sameDay(d.date, _selectedDate));
    final total = days.length;
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _T.bgTop.withValues(alpha: 0.98),
            _T.surface.withValues(alpha: 0.96),
          ],
        ),
        border: Border(bottom: BorderSide(color: _T.border.withValues(alpha: 0.9))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          _iconButton(Icons.arrow_back_rounded, () => Navigator.pop(context)),
          const SizedBox(width: 12),
          Text(
            'DAY ${dayIndex + 1} / $total',
            style: _mono(color: _T.lime, size: 10, spacing: 1.0),
          ),
          const Spacer(),
          _iconButton(
            Icons.flag_rounded,
                () => _showProgramOptions(context, provider, program),
          ),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap,
      {bool onImage = false}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: onImage
                  ? [
                Colors.black.withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.25),
              ]
                  : [_T.surface3, _T.surface2],
            ),
            border: Border.all(
              color: onImage
                  ? Colors.white.withValues(alpha: 0.3)
                  : _T.borderLight,
            ),
          ),
          child: Icon(icon, size: 19, color: _T.white),
        ),
      ),
    );
  }

  Widget _labPill({bool onImage = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: onImage
              ? [
            Colors.black.withValues(alpha: 0.45),
            Colors.black.withValues(alpha: 0.25),
          ]
              : [_T.surface3, _T.surface2],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: onImage ? Colors.white.withValues(alpha: 0.3) : _T.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: _T.lime,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _T.lime.withValues(alpha: 0.8),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('PLAN TRACKER',
              style: _mono(color: _T.white, size: 9, spacing: 1.4)),
        ],
      ),
    );
  }

  Widget _chipOnImage(String s, bool onImage, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(
                accent.withValues(alpha: onImage ? 0.20 : 0.16), _T.surface2),
            _T.surface2,
          ],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: accent.withValues(alpha: 0.42)),
      ),
      child: Text(s, style: _mono(size: 9, color: _T.white, spacing: 0.4)),
    );
  }

  Widget _progressRing(double pct, int done, int total, bool onImage) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            _T.lime.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: CircularProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              strokeWidth: 7,
              backgroundColor: _T.surface3,
              valueColor: const AlwaysStoppedAnimation(_T.lime),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$done',
                  style: _display(
                      size: 26,
                      weight: FontWeight.w800,
                      color: _T.white,
                      height: 1)),
              Text('из $total',
                  style: _body(
                    size: 10,
                    color: onImage
                        ? Colors.white.withValues(alpha: 0.75)
                        : _T.muted,
                  )),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // WEEK STRIP
  // ═══════════════════════════════════════════════════════════════════

  Widget _weekStrip(
      BuildContext context, NutritionProgram program, List<PlanDay> days) {
    final today = DateTime.now();
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 15),
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final d = days[i];
          final isSel = _sameDay(d.date, _selectedDate);
          final isToday = _sameDay(d.date, today);
          final isPast = d.date.isBefore(today) && !isToday;
          final summary =
          _liveNutritionTotals(context.read<NutritionProvider>(), d.date);
          final goal = d.targetCalories ?? program.targetCalories;
          final hit = goal > 0 &&
              summary.calories >= goal * 0.85 &&
              summary.calories <= goal * 1.15;
          final isCheat = d.dayType == PlanDayType.cheat;
          final isVac = d.dayType == PlanDayType.vacation;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              _selectDate(d.date);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 58,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isSel
                      ? [_T.lime, _T.limeDark]
                      : [_T.surface3, _T.surface],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSel
                      ? _T.lime
                      : (isToday ? _T.cyan.withValues(alpha: 0.6) : _T.border),
                  width: isSel || isToday ? 1.4 : 1,
                ),
                boxShadow: isSel
                    ? [
                  BoxShadow(
                    color: _T.lime.withValues(alpha: 0.32),
                    blurRadius: 20,
                    spreadRadius: -5,
                  ),
                ]
                    : null,
              ),
              child: Opacity(
                opacity: (isPast || (d.date.isAfter(today) && !isSel)) ? 0.72 : 1.0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _weekShort(d.date.weekday),
                      style: _mono(
                        size: 8,
                        color: isSel ? _T.bg : _T.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${d.date.day}',
                        style: _display(
                            size: 22, color: isSel ? _T.bg : _T.white)),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 14,
                      child: isCheat
                          ? const Text('🍕', style: TextStyle(fontSize: 11))
                          : isVac
                          ? const Text('🏖', style: TextStyle(fontSize: 11))
                          : (isPast && hit)
                          ? Icon(Icons.check_rounded,
                          size: 13,
                          color: isSel ? _T.bg : _T.mint)
                          : Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isSel
                              ? _T.bg.withValues(alpha: 0.5)
                              : _T.faint,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // WEEK OVERVIEW
  // ═══════════════════════════════════════════════════════════════════

  DateTime _donly(DateTime d) => DateTime(d.year, d.month, d.day);

  int _statusOf(double actual, double goal, double tol) {
    if (goal <= 0) return 0;
    if (actual < goal * (1 - tol)) return -1;
    if (actual > goal * (1 + tol)) return 1;
    return 0;
  }

  Color _statusColor(int s) => s == 0 ? _T.mint : (s < 0 ? _T.blue : _T.orange);

  _WeekStats _computeWeekStats(NutritionProvider p, List<PlanDay> days) {
    final today = _donly(DateTime.now());
    final sel = _donly(_selectedDate);
    final weekStart = sel.subtract(Duration(days: sel.weekday - 1));
    final byDate = <DateTime, PlanDay>{};
    for (final d in days) {
      byDate[_donly(d.date)] = d;
    }
    final week = <_WeekDayStat>[];
    for (var i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final planDay = byDate[date];
      final isFuture = date.isAfter(today);
      final s = _liveNutritionTotals(p, date);
      final g = p.getGoalsForDate(date);
      final hasData = s.calories > 0 || s.waterMl > 0;
      final counts =
          planDay != null && planDay.dayType.countsForStats && !isFuture;
      week.add(_WeekDayStat(
        date: date,
        planDay: planDay,
        isFuture: isFuture,
        hasData: hasData,
        counts: counts,
        calories: s.calories,
        protein: s.protein,
        fat: s.fat,
        carbs: s.carbs,
        waterMl: s.waterMl.toDouble(),
        goalCalories: g.calories,
        goalProtein: g.protein,
        goalFat: g.fat,
        goalCarbs: g.carbs,
        goalWaterMl: g.waterMl.toDouble(),
      ));
    }
    final counted = week.where((d) => d.counts).toList();
    final tracked = counted.where((d) => d.hasData).toList();
    final n = tracked.length;
    double sum(Iterable<double> v) => v.fold(0.0, (a, b) => a + b);
    double avg(Iterable<double> v) => n == 0 ? 0.0 : sum(v) / n;
    final goalDays = counted.isNotEmpty
        ? counted
        : week.where((d) => d.planDay != null).toList();
    final gn = goalDays.length;
    final fallback = p.getGoalsForDate(_selectedDate);
    double gAvg(Iterable<double> v, double fb) => gn == 0 ? fb : sum(v) / gn;
    int hit = 0, over = 0, under = 0;
    for (final d in tracked) {
      final st = _statusOf(d.calories, d.goalCalories, _kcalTol);
      if (st == 0) hit++;
      if (st == 1) over++;
      if (st == -1) under++;
    }
    return _WeekStats(
      start: weekStart,
      end: weekStart.add(const Duration(days: 6)),
      week: week,
      elapsed: counted.length,
      tracked: n,
      missed: counted.length - n,
      hitDays: hit,
      overDays: over,
      underDays: under,
      avgCalories: avg(tracked.map((d) => d.calories)),
      avgProtein: avg(tracked.map((d) => d.protein)),
      avgFat: avg(tracked.map((d) => d.fat)),
      avgCarbs: avg(tracked.map((d) => d.carbs)),
      avgWater: avg(tracked.map((d) => d.waterMl)),
      goalCalories: gAvg(goalDays.map((d) => d.goalCalories), fallback.calories),
      goalProtein: gAvg(goalDays.map((d) => d.goalProtein), fallback.protein),
      goalFat: gAvg(goalDays.map((d) => d.goalFat), fallback.fat),
      goalCarbs: gAvg(goalDays.map((d) => d.goalCarbs), fallback.carbs),
      goalWater:
      gAvg(goalDays.map((d) => d.goalWaterMl), fallback.waterMl.toDouble()),
    );
  }

  Widget _weekOverview(
      BuildContext context, NutritionProvider provider, List<PlanDay> days) {
    final stats = _computeWeekStats(provider, days);
    final status = _statusOf(stats.avgCalories, stats.goalCalories, _kcalTol);
    final statusColor = _statusColor(status);
    final statusText = stats.tracked == 0
        ? 'НЕТ ДАННЫХ'
        : status == 0
        ? 'В БАЛАНСЕ'
        : status < 0
        ? 'НЕДОБОР'
        : 'ПЕРЕБОР';
    final progress = stats.goalCalories > 0
        ? (stats.avgCalories / stats.goalCalories).clamp(0.0, 1.0)
        : 0.0;
    final planDays = stats.week.where((day) => day.planDay != null).toList();
    final plannedWeekKcal = planDays.fold<double>(0, (sum, day) {
      final meals = provider.getMealsForDay(day.date);
      return sum +
          meals.fold<double>(
              0,
                  (daySum, meal) =>
              daySum +
                  _currentPlanMealCalories(
                    provider,
                    meal,
                    _excludedByMealId[meal.id] ?? const <String>{},
                  ));
    });
    final plannedDailyAverage =
    planDays.isEmpty ? 0.0 : plannedWeekKcal / planDays.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        decoration: _panelDecoration(
            accent: _T.cyan, radius: 22, tint: 0.13, glow: true),
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _weekExpanded = !_weekExpanded;
                    if (_weekExpanded) _dayExpanded = false;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 15, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _T.cyan.withValues(alpha: 0.30),
                                  _T.cyan.withValues(alpha: 0.10),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                  color: _T.cyan.withValues(alpha: 0.45)),
                            ),
                            child: Text('01',
                                style: _mono(
                                    size: 11, color: _T.cyan, spacing: 0.2)),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('WEEK REPORT',
                                    style: _mono(
                                        size: 8, color: _T.cyan, spacing: 1.5)),
                                const SizedBox(height: 3),
                                Text('Обзор недели', style: _display(size: 17)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 7),
                            decoration: BoxDecoration(
                              color: _T.surface3,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                  color: _T.cyan.withValues(alpha: 0.30)),
                            ),
                            child: Text(
                              '${stats.start.day} ${_monthRu(stats.start.month)} — ${stats.end.day} ${_monthRu(stats.end.month)}',
                              style: _mono(
                                  color: _T.cyan, size: 8, spacing: 0.1),
                            ),
                          ),
                          const SizedBox(width: 4),
                          AnimatedRotation(
                            turns: _weekExpanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 220),
                            child: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _T.muted,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            stats.tracked == 0
                                ? '—'
                                : stats.avgCalories.round().toString(),
                            style: _display(
                              size: 32,
                              weight: FontWeight.w800,
                              color: _T.white,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '/ ${stats.goalCalories.round()} ккал в день',
                              style: _body(size: 10, color: _T.muted),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: statusColor.withValues(alpha: 0.45)),
                            ),
                            child: Text(statusText,
                                style: _mono(
                                    size: 8, color: statusColor, spacing: 0.4)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      _GradientBar(
                        value: progress.toDouble(),
                        from: _T.cyan,
                        to: _T.mint,
                        height: 6,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.calendar_view_week_rounded,
                              size: 13, color: _T.muted),
                          const SizedBox(width: 6),
                          Text(
                            'Данные за ${stats.tracked} из ${stats.elapsed} дней',
                            style: _mono(size: 9, color: _T.muted, spacing: 0.1),
                          ),
                          const Spacer(),
                          Text(
                            _weekExpanded ? 'СВЕРНУТЬ' : 'ПОДРОБНЕЕ',
                            style: _mono(size: 8, color: _T.cyan, spacing: 0.8),
                          ),
                        ],
                      ),
                      if (planDays.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: _insetDecoration(
                              accent: _T.lime, radius: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.restaurant_menu_rounded,
                                  size: 12, color: _T.lime),
                              const SizedBox(width: 6),
                              Text('ПЛАН В СРЕДНЕМ',
                                  style: _mono(
                                      size: 7, color: _T.muted, spacing: 0.7)),
                              const Spacer(),
                              Text('${plannedDailyAverage.round()} ккал / день',
                                  style: _mono(
                                      size: 8, color: _T.lime, spacing: 0.05)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              child: _weekExpanded
                  ? Padding(
                padding: const EdgeInsets.fromLTRB(13, 0, 13, 14),
                child: Column(
                  children: [
                    Container(height: 1, color: _T.border),
                    const SizedBox(height: 14),
                    _weekSummaryCard(stats),
                    const SizedBox(height: 11),
                    _weekMacroCard(stats),
                    const SizedBox(height: 11),
                    _weekInsightsCard(stats),
                  ],
                ),
              )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekSummaryCard(_WeekStats s) {
    final status = _statusOf(s.avgCalories, s.goalCalories, _kcalTol);
    final color = _statusColor(status);
    final diff = (s.avgCalories - s.goalCalories).round();
    final pct = s.goalCalories > 0
        ? ((s.avgCalories - s.goalCalories) / s.goalCalories * 100).round()
        : 0;
    final label = s.tracked == 0
        ? 'НЕТ ДАННЫХ'
        : (status == 0 ? 'В НОРМЕ' : (status < 0 ? 'НЕДОБОР' : 'ПЕРЕБОР'));
    final advice = s.tracked == 0
        ? 'Пока нет записей за эту неделю'
        : status == 0
        ? 'Держишь баланс — отклонение в пределах ±15%'
        : status < 0
        ? 'Недобор ≈ ${diff.abs()} ккал/день — можно добавить перекус'
        : 'Перебор ≈ ${diff.abs()} ккал/день — постарайся полегче';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(accent: color, tint: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _microLabel('DAILY AVERAGE')),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Text(label,
                    style: _mono(size: 9, color: color, spacing: 0.6)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${s.avgCalories.round()}',
                  style: _display(
                      size: 40, weight: FontWeight.w800, height: 1)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('/ ${s.goalCalories.round()} ккал',
                    style: _body(size: 13, color: _T.muted)),
              ),
              const Spacer(),
              if (s.tracked > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${pct > 0 ? "+" : ""}$pct%',
                      style: _mono(size: 13, color: color)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(advice, style: _body(size: 12, color: _T.text)),
          const SizedBox(height: 4),
          Text(
            'за ${s.tracked} ${_plural(s.tracked, "день", "дня", "дней")} с записями · допуск ±15%',
            style: _mono(size: 9, color: _T.faint),
          ),
          const SizedBox(height: 18),
          _weekBarChart(s.week),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _miniStat('${s.hitDays}', 'в цели', _T.mint)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('${s.overDays}', 'перебор', _T.orange)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('${s.underDays}', 'недобор', _T.blue)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(color.withValues(alpha: 0.22), _T.surface3),
            Color.alphaBlend(color.withValues(alpha: 0.07), _T.surface2),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Column(
        children: [
          Text(value,
              style: _display(
                  size: 21, weight: FontWeight.w800, color: color, height: 1)),
          const SizedBox(height: 4),
          Text(label.toUpperCase(),
              style: _mono(size: 8, color: color, spacing: 1)),
        ],
      ),
    );
  }

  Widget _weekBarChart(List<_WeekDayStat> week) {
    const maxH = 74.0;
    const cap = 1.3;
    const labelZone = 24.0;
    final goalY = labelZone + maxH / cap;
    return SizedBox(
      height: maxH + labelZone,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: goalY,
            child: Container(
                height: 1.2, color: _T.lime.withValues(alpha: 0.45)),
          ),
          Positioned(
            right: 0,
            bottom: goalY + 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: _T.lime.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text('ЦЕЛЬ',
                  style: _mono(size: 7, color: _T.lime, spacing: 0.8)),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: week
                .map((d) => Expanded(child: _weekBarColumn(d, maxH, cap)))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _weekBarColumn(_WeekDayStat d, double maxH, double cap) {
    final ratio = d.goalCalories > 0 ? d.calories / d.goalCalories : 0.0;
    final hasBar = d.planDay != null && !d.isFuture && d.hasData;
    double h = 4;
    if (hasBar) {
      final r = ratio < 0 ? 0.0 : (ratio > cap ? cap : ratio);
      h = r / cap * maxH;
      if (h < 4) h = 4;
    }
    Color c;
    if (!hasBar) {
      c = _T.surfaceHi;
    } else if (!d.counts) {
      c = _T.orange.withValues(alpha: 0.5);
    } else {
      c = _statusColor(_statusOf(d.calories, d.goalCalories, _kcalTol));
    }
    final isToday = _sameDay(d.date, DateTime.now());
    final isSel = _sameDay(d.date, _selectedDate);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: d.planDay == null
          ? null
          : () {
        HapticFeedback.selectionClick();
        _selectDate(d.date, collapseDay: false);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: maxH,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 19,
                height: h,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [c.withValues(alpha: 0.55), c],
                  ),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: hasBar
                      ? [
                    BoxShadow(
                      color: c.withValues(alpha: 0.35),
                      blurRadius: 10,
                      spreadRadius: -3,
                    ),
                  ]
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 18,
            child: Center(
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSel ? _T.lime : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _weekShort(d.date.weekday),
                  style: _mono(
                    size: 9,
                    color: isSel ? _T.bg : (isToday ? _T.cyan : _T.muted),
                    spacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weekMacroCard(_WeekStats s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(accent: _T.blue, tint: 0.11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _microLabel('MACROS & WATER · AVG/DAY')),
              Text('±10%', style: _mono(size: 9, color: _T.blue)),
            ],
          ),
          const SizedBox(height: 16),
          _weekMacroRow('Белки', s.avgProtein, s.goalProtein, _T.mint, 'г'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _T.border),
          ),
          _weekMacroRow('Жиры', s.avgFat, s.goalFat, _T.amber, 'г'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _T.border),
          ),
          _weekMacroRow('Углеводы', s.avgCarbs, s.goalCarbs, _T.purple, 'г'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _T.border),
          ),
          _weekMacroRow('Вода', s.avgWater, s.goalWater, _T.cyan, 'мл'),
        ],
      ),
    );
  }

  Widget _weekMacroRow(
      String label, double avg, double goal, Color color, String unit) {
    final status = _statusOf(avg, goal, _macroTol);
    final sc = _statusColor(status);
    final pct = goal > 0 ? ((avg - goal) / goal * 100).round() : 0;
    final diff = (avg - goal).abs().round();
    final progress = goal > 0 ? (avg / goal).clamp(0.0, 1.0) : 0.0;
    final badge = status == 0 ? 'норма' : '${pct > 0 ? "+" : ""}$pct%';
    final hint = status == 0
        ? 'в пределах допуска ±10%'
        : status < 0
        ? 'не хватает ≈ $diff $unit/день'
        : 'выше цели на ≈ $diff $unit/день';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 7),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(label, style: _body(size: 13, weight: FontWeight.w700)),
            const Spacer(),
            Text('${avg.round()} / ${goal.round()} $unit',
                style: _mono(size: 11, color: _T.white)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: sc.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: sc.withValues(alpha: 0.42)),
              ),
              child: Text(badge,
                  style: _mono(size: 9, color: sc, spacing: 0.4)),
            ),
          ],
        ),
        const SizedBox(height: 9),
        _GradientBar(
          value: progress.toDouble(),
          from: color.withValues(alpha: 0.7),
          to: sc,
          height: 7,
        ),
        const SizedBox(height: 6),
        Text(hint, style: _body(size: 11, color: _T.muted)),
      ],
    );
  }

  Widget _weekInsightsCard(_WeekStats s) {
    final insights = _buildInsights(s);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(accent: _T.purple, tint: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _microLabel('WEEK INSIGHTS'),
          const SizedBox(height: 14),
          ...insights.asMap().entries.map((e) {
            final i = e.key;
            final ins = e.value;
            return Padding(
              padding:
              EdgeInsets.only(bottom: i == insights.length - 1 ? 0 : 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: _insetDecoration(accent: ins.color, radius: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ins.color.withValues(alpha: 0.30),
                            ins.color.withValues(alpha: 0.10),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        border:
                        Border.all(color: ins.color.withValues(alpha: 0.4)),
                      ),
                      alignment: Alignment.center,
                      child: Icon(ins.icon, size: 18, color: ins.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ins.title,
                              style: _body(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: _T.white)),
                          const SizedBox(height: 3),
                          Text(ins.detail,
                              style: _body(
                                  size: 12, color: _T.muted, height: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  List<_Insight> _buildInsights(_WeekStats s) {
    final list = <_Insight>[];
    if (s.tracked == 0) {
      list.add(const _Insight(
        Icons.edit_note_rounded,
        _T.blue,
        'Пока нет записей',
        'Отмечай съеденное в приёмах пищи — и здесь появится подробный разбор недели: что в норме, чего не хватает и что в избытке.',
      ));
      return list;
    }
    final kcalStatus = _statusOf(s.avgCalories, s.goalCalories, _kcalTol);
    final kcalDiff = (s.avgCalories - s.goalCalories).round();
    final kcalPct = s.goalCalories > 0
        ? ((s.avgCalories - s.goalCalories) / s.goalCalories * 100).round()
        : 0;
    if (kcalStatus == 1) {
      list.add(_Insight(
        Icons.trending_up_rounded,
        _T.orange,
        'Калории: перебор +${kcalPct.abs()}%',
        'В среднем +${kcalDiff.abs()} ккал/день сверх цели. За неделю набежало ≈ ${(kcalDiff * s.tracked).abs()} ккал. Уменьши порции или замени калорийные перекусы на более лёгкие.',
      ));
    } else if (kcalStatus == -1) {
      list.add(_Insight(
        Icons.trending_down_rounded,
        _T.blue,
        'Калории: недобор −${kcalPct.abs()}%',
        'Не хватает ≈ ${kcalDiff.abs()} ккал/день. Добавь лёгкий перекус: йогурт, орехи, фрукт — или немного увеличь основные порции.',
      ));
    }
    final pStatus = _statusOf(s.avgProtein, s.goalProtein, _macroTol);
    final pDiff = (s.avgProtein - s.goalProtein).round();
    if (pStatus == -1) {
      list.add(_Insight(
        Icons.eco_rounded,
        _T.mint,
        'Белок: недобор',
        'Не хватает ≈ ${pDiff.abs()} г/день. Добавь творог, яйца, курицу, рыбу или бобовые — белок помогает дольше оставаться сытым.',
      ));
    } else if (pStatus == 1) {
      list.add(_Insight(
        Icons.eco_rounded,
        _T.mint,
        'Белок: выше цели',
        '+${pDiff.abs()} г/день. Обычно это не страшно, но учитывай белок в общей калорийности дня.',
      ));
    }
    final fStatus = _statusOf(s.avgFat, s.goalFat, _macroTol);
    final fDiff = (s.avgFat - s.goalFat).round();
    if (fStatus == 1) {
      list.add(_Insight(
        Icons.opacity_rounded,
        _T.amber,
        'Жиры: перебор',
        'Лишние ≈ ${fDiff.abs()} г/день. Чаще всего виноваты масло, соусы, орехи и сыр — попробуй немного уменьшить их.',
      ));
    } else if (fStatus == -1) {
      list.add(_Insight(
        Icons.opacity_rounded,
        _T.amber,
        'Жиры: недобор',
        'Не хватает ≈ ${fDiff.abs()} г/день. Добавь оливковое масло, авокадо, орехи или жирную рыбу — жиры важны для гормонов и сытости.',
      ));
    }
    final cStatus = _statusOf(s.avgCarbs, s.goalCarbs, _macroTol);
    final cDiff = (s.avgCarbs - s.goalCarbs).round();
    if (cStatus == 1) {
      list.add(_Insight(
        Icons.grain_rounded,
        _T.purple,
        'Углеводы: перебор',
        '+${cDiff.abs()} г/день. Проверь сладкое, выпечку и соусы — часть можно заменить на крупы, овощи и фрукты.',
      ));
    } else if (cStatus == -1) {
      list.add(_Insight(
        Icons.grain_rounded,
        _T.purple,
        'Углеводы: недобор',
        'Не хватает ≈ ${cDiff.abs()} г/день. Добавь крупы, цельнозерновой хлеб, фрукты — будет больше энергии на день.',
      ));
    }
    final wStatus = _statusOf(s.avgWater, s.goalWater, _macroTol);
    if (wStatus == -1) {
      final wDiff = (s.goalWater - s.avgWater).round();
      list.add(_Insight(
        Icons.water_drop_rounded,
        _T.cyan,
        'Вода: недобор',
        'В среднем ${s.avgWater.round()} мл из ${s.goalWater.round()} мл. Не хватает ≈ $wDiff мл — это 1–2 стакана в день. Поставь бутылку воды на видное место.',
      ));
    }
    if (s.missed > 0) {
      list.add(_Insight(
        Icons.event_busy_rounded,
        _T.orange,
        'Без записей: ${s.missed} ${_plural(s.missed, "день", "дня", "дней")}',
        'Статистика считается только по дням с записями. Отмечай приёмы пищи каждый день, чтобы разбор был точнее.',
      ));
    }
    if (list.isEmpty) {
      list.add(const _Insight(
        Icons.emoji_events_rounded,
        _T.lime,
        'Отличная неделя!',
        'Все метрики в пределах допуска: калории ±15%, БЖУ и вода ±10%. Баланс на месте — так держать.',
      ));
    }
    return list;
  }

  // ═══════════════════════════════════════════════════════════════════
  // DAY CONTENT
  // ═══════════════════════════════════════════════════════════════════

  Widget _dayContent(
      BuildContext context,
      NutritionProvider provider,
      NutritionProgram program,
      PlanDay? day,
      Map<MealType, List<PlanMeal>> groupedMeals,
      _LiveNutritionTotals summary,
      NutritionGoals dayGoals,
      ) {
    if (day == null) return const SizedBox.shrink();
    final isPast = day.date.isBefore(
        DateTime.now().subtract(const Duration(days: 1)));
    final sortedTypes = MealType.values
        .where((t) => groupedMeals.containsKey(t)).toList();
    final hasMeals = groupedMeals.isNotEmpty;
    final plannedCalories = groupedMeals.values
        .expand((items) => items)
        .fold<double>(0, (sum, meal) => sum + _currentPlanMealCalories(
      provider, meal,
      _excludedByMealId[meal.id] ?? const <String>{},
    ));
    final plannedMealsCount = groupedMeals.values
        .fold<int>(0, (sum, items) => sum + items.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader('02', 'DAY LOG', 'Обзор дня',
                  accent: _T.lime,
                  trailing: isPast ? null : _dayTypeChip(provider, day)),
              const SizedBox(height: 14),
              ValueListenableBuilder<double?>(
                valueListenable: _calorieDisplay,
                builder: (context, override, _) {
                  final shown = override == null
                      ? summary : summary.copyWith(calories: override);
                  return _dayOverviewDisclosure(
                    shown, dayGoals,
                    plannedCalories: plannedCalories,
                    plannedMealsCount: plannedMealsCount,
                  );
                },
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Container(width: 8, height: 8,
                      decoration: BoxDecoration(
                        color: _T.lime, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(
                            color: _T.lime.withValues(alpha: 0.75), blurRadius: 9)],
                      )),
                  const SizedBox(width: 10),
                  Text('MEAL FLOW', style: _mono(
                      size: 10, color: _T.white, spacing: 1.7)),
                  const Spacer(),
                  Text('${groupedMeals.values.fold<int>(0, (s, m) => s + m.length)} ПОЗИЦИЙ',
                      style: _mono(size: 8, color: _T.muted, spacing: 0.5)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        if (hasMeals)
          Stack(
            children: [
              Positioned(
                left: 23,
                top: 8,
                bottom: 8,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _T.lime.withValues(alpha: 0.22),
                        _T.lime,
                        _T.mint,
                        _T.lime.withValues(alpha: 0.42),
                      ],
                    ),
                    boxShadow: [BoxShadow(
                        color: _T.lime.withValues(alpha: 0.45), blurRadius: 9)],
                  ),
                ),
              ),
              Column(
                children: sortedTypes.asMap().entries.map((entry) {
                  final type = entry.value;
                  return _MealGroupCard(
                    provider: provider,
                    mealType: type,
                    meals: groupedMeals[type]!,
                    isPast: isPast,
                    selectedDate: _selectedDate,
                    onAddFood: () => _showAddFoodSheet(
                        context, provider, _selectedDate, type),
                    excludedForMeal: (mealId) =>
                    _excludedByMealId[mealId] ?? const <String>{},
                    onSaveExclusions: _onMealExclusionsChanged,
                    onEditMeal: (meal) => _editPlanMeal(provider, meal),
                    onDeleteMeal: (meal) => _deletePlanMeal(provider, meal),
                    onUnmarkMeal: (meal) => _unmarkPlanMeal(provider, meal),
                    onCalorieDelta: (delta) => _startCalorieSync(provider, delta),
                    onCalorieSettle: () => _settleCalories(provider),
                  );
                }).toList(),
              ),
            ],
          )
        else if (program.mode == ProgramMode.byMeals)
          Padding(
            padding: const EdgeInsets.only(left: 42, right: 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(26),
              decoration: _panelDecoration(accent: _T.lime, tint: 0.07),
              child: Column(children: [
                const Icon(Icons.restaurant_menu_rounded,
                    color: _T.lime, size: 34),
                const SizedBox(height: 13),
                Text('Пока пусто', style: _display(size: 19)),
                const SizedBox(height: 6),
                Text('Добавь блюда — они появятся на линии питания',
                    textAlign: TextAlign.center,
                    style: _body(size: 12, color: _T.muted)),
              ]),
            ),
          ),
        if (!isPast)
          Padding(
            padding: const EdgeInsets.fromLTRB(42, 16, 0, 0),
            child: _addMealButton(context, provider, groupedMeals),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 26, 0, 0),
          child: WaterTapCard(
            totalMl: summary.waterMl.round(),
            goalMl: dayGoals.waterMl,
            onAdd: (ml) => _onAddWater(provider, ml.round()),
          ),
        ),
      ],
    );
  }

  Widget _dayOverviewDisclosure(
      _LiveNutritionTotals summary,
      NutritionGoals goals, {
        required double plannedCalories,
        required int plannedMealsCount,
      }) {
    final diff = goals.calories - summary.calories;
    final over = diff < -50;
    final under = diff > 50;
    final color = over ? _T.orange : under ? _T.blue : _T.lime;
    final label = over ? 'ПЕРЕБОР' : under ? 'ЕСТЬ ЗАПАС' : 'В БАЛАНСЕ';
    final progress = goals.calories > 0
        ? (summary.calories / goals.calories).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      decoration: _panelDecoration(
          accent: color, radius: 20, tint: 0.14, glow: true),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _dayExpanded = !_dayExpanded;
                  if (_dayExpanded) _weekExpanded = false;
                });
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 13, 15),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 39,
                          height: 39,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color.withValues(alpha: 0.32),
                                color.withValues(alpha: 0.10),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border:
                            Border.all(color: color.withValues(alpha: 0.45)),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            over
                                ? Icons.trending_up_rounded
                                : under
                                ? Icons.bolt_rounded
                                : Icons.check_rounded,
                            color: color,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('КАЛОРИЙНЫЙ БАЛАНС',
                                  style: _mono(
                                      size: 8, color: _T.muted, spacing: 1.0)),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(summary.calories.round().toString(),
                                      style: _display(
                                        size: 26,
                                        weight: FontWeight.w800,
                                        color: _T.white,
                                        height: 1,
                                      )),
                                  const SizedBox(width: 6),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text('/ ${goals.calories.round()} ккал',
                                        style:
                                        _body(size: 10, color: _T.muted)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border:
                            Border.all(color: color.withValues(alpha: 0.45)),
                          ),
                          child: Text(label,
                              style:
                              _mono(size: 8, color: color, spacing: 0.3)),
                        ),
                        const SizedBox(width: 3),
                        AnimatedRotation(
                          turns: _dayExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 220),
                          child: const Icon(Icons.keyboard_arrow_down_rounded,
                              color: _T.muted, size: 21),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    _GradientBar(
                      value: progress.toDouble(),
                      from: color.withValues(alpha: 0.65),
                      to: color,
                      height: 7,
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Text(
                          diff >= 0
                              ? 'Осталось ${diff.round()} ккал'
                              : 'Выше цели на ${diff.abs().round()} ккал',
                          style: _mono(size: 9, color: _T.text, spacing: 0.1),
                        ),
                        const Spacer(),
                        Text(_dayExpanded ? 'СКРЫТЬ БЖУ' : 'ПОКАЗАТЬ БЖУ',
                            style:
                            _mono(size: 8, color: color, spacing: 0.8)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration:
                      _insetDecoration(accent: _T.lime, radius: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.restaurant_menu_rounded,
                              size: 12, color: _T.lime),
                          const SizedBox(width: 6),
                          Text('ПО ПЛАНУ',
                              style: _mono(
                                  size: 7, color: _T.muted, spacing: 0.7)),
                          const Spacer(),
                          Text(
                            '$plannedMealsCount блюд · ${plannedCalories.round()} ккал',
                            style:
                            _mono(size: 8, color: _T.lime, spacing: 0.05),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: _dayExpanded
                ? Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: [
                  Container(height: 1, color: _T.border),
                  const SizedBox(height: 12),
                  _balanceCard(summary, goals),
                ],
              ),
            )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(_LiveNutritionTotals summary, NutritionGoals goals) {
    final diffKcal = goals.calories - summary.calories;
    final isOver = diffKcal < -50;
    final isUnder = diffKcal > 50;
    final isOnTrack = !isOver && !isUnder;
    final statusColor = isOnTrack ? _T.mint : (isUnder ? _T.blue : _T.orange);
    final statusText = isOnTrack ? 'В цели' : (isUnder ? 'Недобор' : 'Перебор');
    final advice = isOnTrack
        ? 'Отлично держишь баланс'
        : (isUnder
        ? 'Можно добавить лёгкий перекус'
        : 'Завтра постарайся полегче');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(accent: _T.lime, tint: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _microLabel('CONSUMED')),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                  border:
                  Border.all(color: statusColor.withValues(alpha: 0.45)),
                ),
                child: Text(statusText,
                    style: _mono(size: 9, color: statusColor, spacing: 0.6)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${summary.calories.round()}',
                  style: _display(
                    size: 46,
                    weight: FontWeight.w800,
                    color: _T.lime,
                    height: 1,
                  )),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('/ ${goals.calories.round()} ккал',
                    style: _body(size: 14, color: _T.muted)),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  '${diffKcal > 0 ? "+" : ""}${diffKcal.abs().round()}',
                  style: _mono(size: 14, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(advice, style: _body(size: 12, color: _T.text)),
          const SizedBox(height: 18),
          Container(height: 1, color: _T.border),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _macroBar(
                      'БЕЛКИ', 'Б', summary.protein, goals.protein, _T.mint, 'г')),
              const SizedBox(width: 9),
              Expanded(
                  child: _macroBar(
                      'ЖИРЫ', 'Ж', summary.fat, goals.fat, _T.amber, 'г')),
              const SizedBox(width: 9),
              Expanded(
                  child: _macroBar('УГЛЕВ.', 'У', summary.carbs, goals.carbs,
                      _T.purple, 'г')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroBar(String label, String letter, double actual, double target,
      Color color, String unit) {
    final pct = target > 0 ? (actual / target).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 12, 10, 12),
      decoration: _insetDecoration(accent: color, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.34),
                      color.withValues(alpha: 0.12),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Text(letter,
                    style: _display(
                        size: 13, color: color, weight: FontWeight.w800)),
              ),
              const Spacer(),
              Text(label,
                  style: _mono(size: 8, color: _T.muted, spacing: 0.4)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${actual.round()}',
                  style: _display(
                      size: 24, color: color, weight: FontWeight.w800)),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('/${target.round()}$unit',
                    style: _mono(size: 9, color: _T.muted)),
              ),
            ],
          ),
          const SizedBox(height: 9),
          _GradientBar(
            value: pct.toDouble(),
            from: color.withValues(alpha: 0.6),
            to: color,
            height: 6,
          ),
        ],
      ),
    );
  }

  Widget _dayTypeChip(NutritionProvider provider, PlanDay day) {
    final regular = day.dayType == PlanDayType.regular;
    final accent = regular ? _T.cyan : _T.orange;
    return PopupMenuButton<PlanDayType>(
      initialValue: day.dayType,
      color: _T.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _T.borderLight),
      ),
      elevation: 8,
      onSelected: (t) {
        HapticFeedback.selectionClick();
        provider.setPlanDayType(day.id, t);
      },
      itemBuilder: (_) => PlanDayType.values
          .map((t) => PopupMenuItem(
        value: t,
        child: Row(
          children: [
            if (t.emoji.isNotEmpty) ...[
              Text(t.emoji),
              const SizedBox(width: 8),
            ],
            Text(t.label,
                style: _body(size: 13, weight: FontWeight.w600)),
          ],
        ),
      ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.alphaBlend(accent.withValues(alpha: 0.20), _T.surface3),
              _T.surface2,
            ],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (day.dayType.emoji.isNotEmpty) ...[
              Text(day.dayType.emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 5),
            ],
            Text(day.dayType.label,
                style: _body(size: 11, weight: FontWeight.w700, color: accent)),
            const SizedBox(width: 3),
            Icon(Icons.expand_more_rounded, size: 14, color: accent),
          ],
        ),
      ),
    );
  }

  Widget _addMealButton(BuildContext context, NutritionProvider provider,
      Map<MealType, List<PlanMeal>> groupedMeals) {
    final available =
    MealType.values.where((t) => !groupedMeals.containsKey(t)).toList();
    return InkWell(
      onTap: () => _showAddMealTypeSheet(context, provider, groupedMeals),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color.alphaBlend(_T.lime.withValues(alpha: 0.24), _T.surface2),
              Color.alphaBlend(_T.mint.withValues(alpha: 0.12), _T.surface2),
            ],
          ),
          border: Border.all(color: _T.lime.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: _T.lime.withValues(alpha: 0.16),
              blurRadius: 24,
              spreadRadius: -6,
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_T.lime, _T.limeDark]),
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.add_rounded, size: 18, color: _T.bg),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Добавить приём пищи',
                    style: _body(
                        size: 13, weight: FontWeight.w700, color: _T.white)),
                const SizedBox(height: 2),
                Text(
                  available.isEmpty
                      ? 'Все типы добавлены'
                      : '${available.length} ${_plural(available.length, "тип", "типа", "типов")} доступно',
                  style: _mono(size: 9, color: _T.muted),
                ),
              ],
            ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child:
              Icon(Icons.arrow_forward_rounded, color: _T.lime, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddMealTypeSheet(BuildContext context,
      NutritionProvider provider,
      Map<MealType, List<PlanMeal>> groupedMeals) async {
    final present = groupedMeals.keys.toSet();
    final available =
    MealType.values.where((t) => !present.contains(t)).toList();
    if (available.isEmpty) {
      _info('Все приёмы добавлены',
          'В этот день уже есть все типы приёмов пищи. Добавь позиции через «+» в нужном приёме.');
      return;
    }
    final type = await showModalBottomSheet<MealType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final screenHeight = MediaQuery.of(ctx).size.height;
        final sheetHeight = math.min(screenHeight * 0.78, 580.0).toDouble();
        return SizedBox(
          height: sheetHeight,
          child: Material(
            color: _T.bgTop,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(
                        _T.lime.withValues(alpha: 0.08), _T.surface),
                    _T.bgTop,
                  ],
                ),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: _T.border),
              ),
              padding: const EdgeInsets.fromLTRB(21, 14, 21, 12),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _T.surfaceHi,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('MEAL TYPES',
                        style: _mono(color: _T.lime, size: 9, spacing: 1.6)),
                    const SizedBox(height: 7),
                    Text('Выбери приём', style: _display(size: 25)),
                    const SizedBox(height: 5),
                    Text('После выбора откроется поиск блюд',
                        style: _body(size: 12, color: _T.muted)),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: available.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final t = available[index];
                          final color = _mealColor(t);
                          return Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () {
                                // Ровно два тычка при выборе приёма пищи.
                                _playHapticPulses(2, intervalMs: 110);
                                if (ctx.mounted) Navigator.pop(ctx, t);
                              },
                              child: Container(
                                constraints:
                                const BoxConstraints(minHeight: 78),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 13),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color.alphaBlend(
                                          color.withValues(alpha: 0.20),
                                          _T.surface2),
                                      _T.surface,
                                    ],
                                  ),
                                  border: Border.all(
                                      color: color.withValues(alpha: 0.38)),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            color.withValues(alpha: 0.34),
                                            color.withValues(alpha: 0.12),
                                          ],
                                        ),
                                        borderRadius:
                                        BorderRadius.circular(13),
                                        border: Border.all(
                                            color:
                                            color.withValues(alpha: 0.45)),
                                      ),
                                      child: Text(t.emoji,
                                          style:
                                          const TextStyle(fontSize: 22)),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                        MainAxisAlignment.center,
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(t.displayName,
                                              style: _display(size: 16)),
                                          const SizedBox(height: 3),
                                          Text('Добавить блюдо в этот приём',
                                              style: _body(
                                                  size: 11, color: _T.muted)),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.arrow_forward_rounded,
                                        color: color, size: 18),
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
          ),
        );
      },
    );
    if (type != null && mounted) {
      await _showAddFoodSheet(context, provider, _selectedDate, type);
    }
  }

  Future<void> _showAddFoodSheet(BuildContext context,
      NutritionProvider provider, DateTime date, MealType type) async {
    final pick = await showModalBottomSheet<_FoodConfig>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FoodLibrarySheet(
        provider: provider,
        title: 'Добавить в приём',
        subtitle: '${type.emoji} ${type.displayName}',
        allowConfig: true,
      ),
    );
    if (pick == null || !mounted) return;
    final beforeIds =
    provider.getMealsForDay(date).map((meal) => meal.id).toSet();
    await provider.addToPlan(
      date: date,
      mealType: type,
      templateId: pick.templateId,
      portions: pick.isProduct ? pick.grams / 100.0 : pick.portions,
    );
    final added = provider
        .getMealsForDay(date)
        .where((meal) =>
    !beforeIds.contains(meal.id) &&
        meal.mealType == type &&
        meal.templateId == pick.templateId)
        .toList();
    if (added.isNotEmpty) {
      await _saveMealIngredientExclusions(
          added.last.id, pick.excludedIngredientIds);
    }
    // Калории не пересчитываются — вибрации нет.
  }

  List<FoodDiaryEntry> _entriesForPlanMeal(
      NutritionProvider provider, DateTime date, PlanMeal meal) {
    if (meal.note == 'Пропущено') return const <FoodDiaryEntry>[];
    final allEntries = provider.getEntriesForDate(date).toList();
    final linked = <FoodDiaryEntry>[];
    for (final entry in allEntries) {
      final dynamic dynamicEntry = entry;
      var belongsToMeal = false;
      try {
        belongsToMeal = dynamicEntry.planMealId == meal.id;
      } catch (_) {}
      if (!belongsToMeal) {
        try {
          belongsToMeal = dynamicEntry.mealId == meal.id;
        } catch (_) {}
      }
      if (!belongsToMeal) {
        try {
          belongsToMeal = dynamicEntry.sourceMealId == meal.id;
        } catch (_) {}
      }
      if (belongsToMeal) linked.add(entry);
    }
    if (linked.isNotEmpty) return linked;

    final rawId = meal.templateId ?? '';
    final samePlanItems = provider
        .getMealsForDay(date)
        .where((candidate) =>
    candidate.mealType == meal.mealType &&
        candidate.templateId == meal.templateId &&
        candidate.note != 'Пропущено')
        .length;

    if (rawId.startsWith('PROD:')) {
      final productId = rawId.replaceFirst('PROD:', '');
      final product =
          provider.products.where((item) => item.id == productId).firstOrNull;
      final productName = product?.name;
      final productRows = allEntries
          .where((entry) =>
      entry.mealType == meal.mealType &&
          (entry.productId == productId ||
              (productName != null &&
                  _foodKey(entry.productName) == _foodKey(productName))))
          .toList();
      if (productRows.isEmpty) return const <FoodDiaryEntry>[];
      final expectedGrams = (meal.portions ?? 1.0) * 100.0;
      if (samePlanItems <= 1) {
        final totalGrams =
        productRows.fold<double>(0, (sum, entry) => sum + entry.grams);
        if (productRows.length > 1 &&
            (totalGrams - expectedGrams).abs() <= 5) {
          return productRows;
        }
      }
      productRows.sort((a, b) => (a.grams - expectedGrams)
          .abs()
          .compareTo((b.grams - expectedGrams).abs()));
      return <FoodDiaryEntry>[productRows.first];
    }

    final template =
        provider.templates.where((item) => item.id == rawId).firstOrNull;
    if (template == null) {
      return allEntries
          .where((entry) =>
      entry.mealType == meal.mealType &&
          entry.templateId == meal.templateId)
          .toList();
    }
    final templateRows = allEntries
        .where((entry) =>
    entry.mealType == meal.mealType &&
        (entry.templateId == meal.templateId ||
            _foodKey(entry.templateName ?? '') == _foodKey(template.name)))
        .toList();
    if (samePlanItems <= 1 && templateRows.isNotEmpty) return templateRows;

    final pool = List<FoodDiaryEntry>.from(templateRows.isNotEmpty
        ? templateRows
        : allEntries.where((entry) => entry.mealType == meal.mealType));
    final result = <FoodDiaryEntry>[];
    for (final item in template.items) {
      final expectedName = _foodKey(item.name.toString());
      final expectedGrams =
          (item.grams as num).toDouble() * (meal.portions ?? 1.0);
      var index = pool.indexWhere((entry) =>
      _foodKey(entry.productName) == expectedName &&
          (entry.grams - expectedGrams).abs() <=
              (expectedGrams * 0.12).clamp(3.0, 12.0));
      if (index < 0) {
        index = pool.indexWhere(
                (entry) => _foodKey(entry.productName) == expectedName);
      }
      if (index >= 0) result.add(pool.removeAt(index));
    }
    return result;
  }

  Future<void> _removeDiaryRows(
      NutritionProvider provider, Iterable<FoodDiaryEntry> entries) async {
    for (final entry in entries) {
      await provider.removeEntry(entry.id);
    }
  }

  Future<void> _applyExcludedIngredientsToNewEntries(
      NutritionProvider provider,
      DateTime date,
      PlanMeal meal,
      Set<String> excluded,
      Set<String> beforeIds) async {
    if (excluded.isEmpty) return;
    final rawId = meal.templateId ?? '';
    if (rawId.isEmpty || rawId.startsWith('PROD:')) return;
    final template =
        provider.templates.where((item) => item.id == rawId).firstOrNull;
    if (template == null) return;
    final excludedNames = <String, int>{};
    for (var i = 0; i < template.items.length; i++) {
      if (!excluded.contains('idx_$i')) continue;
      final name = _foodKey(template.items[i].name.toString());
      excludedNames[name] = (excludedNames[name] ?? 0) + 1;
    }
    final created = provider
        .getEntriesForDate(date)
        .where((entry) =>
    !beforeIds.contains(entry.id) &&
        entry.mealType == meal.mealType &&
        entry.templateId == meal.templateId)
        .toList();
    for (final entry in created) {
      final key = _foodKey(entry.productName);
      final remaining = excludedNames[key] ?? 0;
      if (remaining > 0) {
        await provider.removeEntry(entry.id);
        excludedNames[key] = remaining - 1;
      }
    }
  }

  Future<void> _unmarkPlanMeal(
      NutritionProvider provider, PlanMeal meal) async {
    final entries = _entriesForPlanMeal(provider, _selectedDate, meal);
    // Поезд стартует сразу, если есть что вычитать.
    _startCalorieSync(provider, -_entriesCalories(provider, entries));
    await _removeDiaryRows(provider, entries);
    await provider.unmarkMealAsCompleted(meal.id);
    _settleCalories(provider);
  }

  Future<void> _deletePlanMeal(
      NutritionProvider provider, PlanMeal meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _T.surface2,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _T.pink.withValues(alpha: 0.35)),
        ),
        title: Text('Удалить блюдо?', style: _display(size: 19)),
        content: Text(
          'Блюдо будет удалено из плана. Если оно уже было записано в дневник, его ингредиенты за этот день тоже будут удалены.',
          style: _body(size: 12, color: _T.muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: _body(color: _T.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Удалить',
                style: _body(color: _T.pink, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final linkedEntries = _entriesForPlanMeal(provider, _selectedDate, meal);
    _startCalorieSync(provider, -_entriesCalories(provider, linkedEntries));
    await _removeDiaryRows(provider, linkedEntries);
    await provider.removeMealItem(meal.id);
    await _saveMealIngredientExclusions(meal.id, <String>{});
    _settleCalories(provider);
  }

  Future<void> _editPlanMeal(NutritionProvider provider, PlanMeal meal) async {
    if (meal.note == 'Пропущено') return;
    final rawId = meal.templateId ?? '';
    final isProduct = rawId.startsWith('PROD:');
    final cleanId = isProduct ? rawId.replaceFirst('PROD:', '') : rawId;
    final excluded =
    Set<String>.from(_excludedByMealId[meal.id] ?? const <String>{});
    final template = !isProduct
        ? provider.templates.where((t) => t.id == cleanId).firstOrNull
        : null;
    final product = isProduct
        ? provider.products.where((p) => p.id == cleanId).firstOrNull
        : null;
    if ((!isProduct && template == null) || (isProduct && product == null)) {
      _info('Не удалось открыть блюдо',
          'Позиция больше не найдена в базе продуктов или рецептов.');
      return;
    }
    final initial = _FoodConfig(
      isProduct: isProduct,
      id: cleanId,
      name: template?.name ?? product!.name,
      emoji: product?.categoryEmoji ?? (isProduct ? '🍎' : '🍱'),
      baseCalories: isProduct
          ? (product?.calories ?? 0)
          : _templateCaloriesFromProducts(provider, template),
      portions: isProduct ? 1.0 : (meal.portions ?? 1.0),
      grams: isProduct ? (meal.portions ?? 1.0) * 100.0 : 100.0,
      excludedIngredientIds: excluded,
      excludedCaloriesPerPortion:
      _excludedCaloriesForTemplate(provider, template, excluded),
    );
    final pick = await showModalBottomSheet<_FoodConfig>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FoodLibrarySheet(
        provider: provider,
        title: 'Изменить блюдо',
        subtitle: 'Состав, порция и ингредиенты',
        allowConfig: true,
        initialConfig: initial,
      ),
    );
    if (pick == null || !mounted) return;
    final nextPortions = pick.isProduct ? pick.grams / 100.0 : pick.portions;
    final sameFoodAndPortion = pick.templateId == meal.templateId &&
        (nextPortions - (meal.portions ?? 1.0)).abs() < 0.0001;
    final wasCompleted = meal.isCompleted && meal.note != 'Пропущено';
    final previousEntries = _entriesForPlanMeal(provider, _selectedDate, meal);
    final hasDiaryRows = previousEntries.isNotEmpty;
    final shouldRebuildDiary = wasCompleted || hasDiaryRows;
    final oldKcal = _entriesCalories(provider, previousEntries);

    if (sameFoodAndPortion) {
      if (shouldRebuildDiary) {
        final newKcal =
        _currentPlanMealCalories(provider, meal, pick.excludedIngredientIds);
        _startCalorieSync(provider, newKcal - oldKcal);
        await _removeDiaryRows(provider, previousEntries);
        if (wasCompleted) await provider.unmarkMealAsCompleted(meal.id);
        final beforeIds = provider
            .getEntriesForDate(_selectedDate)
            .map((entry) => entry.id)
            .toSet();
        await _saveMealIngredientExclusions(
            meal.id, pick.excludedIngredientIds);
        await provider.markMealAsCompleted(
          meal.id,
          portions: meal.portions ?? 1.0,
          date: _selectedDate,
        );
        await _applyExcludedIngredientsToNewEntries(
          provider,
          _selectedDate,
          meal,
          pick.excludedIngredientIds,
          beforeIds,
        );
        _settleCalories(provider);
      } else {
        await _saveMealIngredientExclusions(
            meal.id, pick.excludedIngredientIds);
      }
      return;
    }

    if (shouldRebuildDiary) {
      _startCalorieSync(provider, pick.totalCalories - oldKcal);
    }
    final beforePlanIds =
    provider.getMealsForDay(_selectedDate).map((item) => item.id).toSet();
    final beforeDiaryIds = provider
        .getEntriesForDate(_selectedDate)
        .map((entry) => entry.id)
        .toSet();
    await provider.addToPlan(
      date: _selectedDate,
      mealType: meal.mealType,
      templateId: pick.templateId,
      portions: nextPortions,
    );
    final replacements = provider
        .getMealsForDay(_selectedDate)
        .where((item) =>
    !beforePlanIds.contains(item.id) &&
        item.mealType == meal.mealType &&
        item.templateId == pick.templateId)
        .toList();
    final replacement = replacements.isEmpty ? null : replacements.last;
    if (replacement == null) {
      _info('Не удалось сохранить',
          'Новая позиция не появилась в плане. Исходное блюдо осталось без изменений.');
      _settleCalories(provider);
      return;
    }
    await _saveMealIngredientExclusions(
        replacement.id, pick.excludedIngredientIds);
    if (shouldRebuildDiary) {
      await provider.markMealAsCompleted(
        replacement.id,
        portions: nextPortions,
        date: _selectedDate,
      );
      await _applyExcludedIngredientsToNewEntries(
        provider,
        _selectedDate,
        replacement,
        pick.excludedIngredientIds,
        beforeDiaryIds,
      );
    }
    await _removeDiaryRows(provider, previousEntries);
    await provider.removeMealItem(meal.id);
    await _saveMealIngredientExclusions(meal.id, <String>{});
    _settleCalories(provider);
  }

  double _excludedCaloriesForTemplate(
      NutritionProvider provider, dynamic template, Set<String> excluded) {
    return _ingredientCalories(provider, template, excluded);
  }

  // ═══════════════════════════════════════════════════════════════════
  // STATS + HEATMAP
  // ═══════════════════════════════════════════════════════════════════

  Widget _statsAndHeatmap(BuildContext context, NutritionProvider provider,
      NutritionProgram program, List<PlanDay> days) {
    final today = DateTime.now();
    final completedProgramDays = days.where((d) =>
    !d.date.isAfter(today) && d.dayType.countsForStats).toList();
    final trackedDays = completedProgramDays.where((d) {
      final total = _liveNutritionTotals(provider, d.date);
      return total.calories > 0;
    }).toList();
    final avgCalories = trackedDays.isEmpty
        ? 0.0
        : trackedDays.fold<double>(
        0, (sum, d) => sum + _liveNutritionTotals(provider, d.date).calories) /
        trackedDays.length;
    final inGoalDays = trackedDays.where((d) {
      final total = _liveNutritionTotals(provider, d.date);
      final goals = provider.getGoalsForDate(d.date);
      final target = d.targetCalories ??
          (goals.calories > 0 ? goals.calories : program.targetCalories);
      return target > 0 &&
          total.calories >= target * (1 - _kcalTol) &&
          total.calories <= target * (1 + _kcalTol);
    }).length;
    final streak = _calcStreak(provider, days, program);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('03', 'ACTIVITY', 'Статистика', accent: _T.purple),
          const SizedBox(height: 16),
          Row(
            children: [
              _statPill('◉', avgCalories > 0 ? avgCalories.round().toString() : '—',
                  'ср. ккал', _T.cyan),
              const SizedBox(width: 8),
              _statPill('✓', '$inGoalDays', 'дней в цели', _T.mint),
              const SizedBox(width: 8),
              _statPill('🔥', '$streak', 'серия', _T.orange),
            ],
          ),
          const SizedBox(height: 20),
          _microLabel('PROGRAM HEATMAP · LAST 12 WEEKS'),
          const SizedBox(height: 12),
          _heatmap(provider, program, days),
        ],
      ),
    );
  }

  Widget _statPill(String emoji, String value, String label, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
        decoration: _panelDecoration(accent: accent, tint: 0.15, glow: true),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: TextStyle(
              fontSize: emoji == '🔥' ? 16 : 17,
              color: accent,
              fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: _display(
                    size: 22,
                    weight: FontWeight.w800,
                    height: 1,
                    color: accent,
                  )),
            ),
            const SizedBox(height: 5),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: _mono(size: 7, color: _T.muted, spacing: 0.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heatmap(
      NutritionProvider provider, NutritionProgram program, List<PlanDay> programDays) {
    final today = DateTime.now();
    final todayOnly = _donly(today);
    final currentWeekStart = todayOnly.subtract(Duration(days: todayOnly.weekday - 1));
    final firstWeekStart = currentWeekStart.subtract(const Duration(days: 77));
    final byDate = <DateTime, PlanDay>{
      for (final day in programDays) _donly(day.date): day,
    };

    Widget cell(DateTime date) {
      final day = byDate[_donly(date)];
      final totals = _liveNutritionTotals(provider, date);
      final goals = provider.getGoalsForDate(date);
      final target = day?.targetCalories ??
          (goals.calories > 0 ? goals.calories : program.targetCalories);
      final hasData = totals.calories > 0;
      final isToday = _sameDay(date, todayOnly);
      final isSelected = _sameDay(date, _selectedDate);
      final isCheat = day?.dayType == PlanDayType.cheat;
      final isVacation = day?.dayType == PlanDayType.vacation;
      final ratio = target > 0 ? totals.calories / target : 0.0;

      Color fill;
      if (date.isAfter(todayOnly) || !hasData || isCheat || isVacation) {
        fill = _T.surface3;
      } else if (ratio < 1 - _kcalTol) {
        fill = _T.blue.withValues(alpha: 0.78);
      } else if (ratio > 1 + _kcalTol) {
        fill = _T.orange.withValues(alpha: 0.82);
      } else {
        fill = _T.mint.withValues(alpha: 0.78);
      }

      final label = isCheat
          ? '${_fmtDate(date)} — читерский день'
          : isVacation
          ? '${_fmtDate(date)} — отпуск'
          : !hasData
          ? '${_fmtDate(date)} — нет записей'
          : '${_weekdayRu(date.weekday)}, ${_fmtDate(date)}: '
          '${totals.calories.round()} из ${target.round()} ккал, '
          '${ratio < 1 - _kcalTol ? 'недобор' : ratio > 1 + _kcalTol ? 'перебор' : 'в цели'}';

      return Semantics(
        label: label,
        child: Tooltip(
          message: label,
          child: Container(
            width: 16,
            height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (isCheat || isVacation) ? _T.surface3 : fill,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: (isToday || isSelected)
                    ? _T.lime
                    : (hasData && !isCheat && !isVacation
                    ? Colors.white.withValues(alpha: 0.14)
                    : _T.border),
                width: (isToday || isSelected) ? 1.2 : 0.7,
              ),
              boxShadow: hasData && !isCheat && !isVacation
                  ? [
                BoxShadow(
                  color: fill.withValues(alpha: 0.22),
                  blurRadius: 7,
                  spreadRadius: -3,
                ),
              ]
                  : null,
            ),
            child: isCheat
                ? const Text('🍕', style: TextStyle(fontSize: 9, height: 1))
                : isVacation
                ? const Text('🏖', style: TextStyle(fontSize: 9, height: 1))
                : null,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(accent: _T.purple, tint: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _microLabel('12 WEEKS'),
              const Spacer(),
              Text(
                '${_fmtDate(firstWeekStart)} — ${_fmtDate(todayOnly)}',
                style: _mono(size: 8, color: _T.muted, spacing: 0.1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(12, (weekIndex) {
            final weekStart = firstWeekStart.add(Duration(days: weekIndex * 7));
            return Padding(
              padding: EdgeInsets.only(bottom: weekIndex == 11 ? 0 : 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (dayIndex) =>
                    cell(weekStart.add(Duration(days: dayIndex)))),
              ),
            );
          }),
          const SizedBox(height: 14),
          Container(height: 1, color: _T.border),
          const SizedBox(height: 12),
          Wrap(
            spacing: 13,
            runSpacing: 8,
            children: [
              _legendDot(_T.surface3, 'нет данных'),
              _legendDot(_T.blue, 'недобор'),
              _legendDot(_T.mint, 'в цели'),
              _legendDot(_T.orange, 'перебор'),
              const Text('🍕 чит-день', style: TextStyle(fontSize: 9, color: _T.muted)),
              const Text('🏖 отпуск', style: TextStyle(fontSize: 9, color: _T.muted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: _mono(size: 8, color: _T.muted, spacing: 0.3)),
      ],
    );
  }

  Widget _fab(
      BuildContext context, NutritionProvider provider, PlanDay? day) {
    if (day == null || day.date.isAfter(DateTime.now())) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(30),
      child: Semantics(
        button: true,
        label: 'Записать еду',
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () {
            HapticFeedback.lightImpact();
            _showAddFoodSheet(context, provider, _selectedDate, MealType.other);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: _compactHeader ? 58 : 166,
            height: 58,
            padding: EdgeInsets.symmetric(horizontal: _compactHeader ? 0 : 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_T.lime, _T.limeDark],
              ),
              boxShadow: [
                BoxShadow(
                  color: _T.lime.withValues(alpha: 0.45),
                  blurRadius: 24,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: _compactHeader
                ? const Icon(Icons.add_rounded, size: 27, color: _T.bg)
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.restaurant_rounded,
                    size: 19, color: _T.bg),
                const SizedBox(width: 9),
                Text(
                  'Записать еду',
                  style: _display(
                    size: 12,
                    weight: FontWeight.w800,
                    color: _T.bg,
                    spacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════════════════════════

  void _showProgramOptions(BuildContext context, NutritionProvider provider,
      NutritionProgram program) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(_T.lime.withValues(alpha: 0.07), _T.surface),
              _T.bgTop,
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: _T.border),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(21, 14, 21, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _T.surfaceHi,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(height: 23),
                Text('PROGRAM CONTROL',
                    style: _mono(color: _T.lime, size: 9, spacing: 1.6)),
                const SizedBox(height: 7),
                Text('Управление программой', style: _display(size: 25)),
                const SizedBox(height: 6),
                Text('«${program.name}»',
                    style: _body(size: 12, color: _T.muted)),
                const SizedBox(height: 19),
                _actionOption(
                  Icons.check_circle_rounded,
                  _T.mint,
                  'Завершить программу',
                  'Сохранить в историю как успешную',
                      () {
                    Navigator.pop(ctx);
                    _confirmAndExecute(
                      provider,
                      program.id,
                      'Завершить программу?',
                      'Поздравляем! Программа будет сохранена в истории.',
                      provider.finishProgram,
                    );
                  },
                ),
                const SizedBox(height: 10),
                _actionOption(
                  Icons.cancel_rounded,
                  _T.pink,
                  'Отменить программу',
                  'Прервать прохождение',
                      () {
                    Navigator.pop(ctx);
                    _confirmAndExecute(
                      provider,
                      program.id,
                      'Отменить программу?',
                      'Программа будет деактивирована и перемещена в историю.',
                      provider.cancelProgram,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionOption(IconData icon, Color color, String title,
      String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _insetDecoration(accent: color, radius: 15),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.32),
                    color.withValues(alpha: 0.10),
                  ],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: color.withValues(alpha: 0.45)),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: _body(
                          size: 14, weight: FontWeight.w700, color: _T.white)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: _body(size: 11, color: _T.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: color),
          ],
        ),
      ),
    );
  }

  void _confirmAndExecute(NutritionProvider provider, String programId,
      String title, String message, Future<void> Function(String) action) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _T.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _T.borderLight),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _display(size: 24)),
              const SizedBox(height: 12),
              Text(message, style: _body(color: _T.muted)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: _ActionButton(
                  label: 'ПОДТВЕРДИТЬ',
                  onTap: () async {
                    Navigator.pop(ctx);
                    await action(programId);
                    if (mounted) Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('ОТМЕНА', style: _mono(color: _T.muted, size: 10)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _info(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _T.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _T.borderLight),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _display(size: 24)),
              const SizedBox(height: 12),
              Text(message, style: _body(color: _T.muted)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: _ActionButton(
                  label: 'Понятно',
                  onTap: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _T.bg,
        body: Stack(
          children: [
            const Positioned.fill(child: _PageBackdrop()),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                    child: Row(
                      children: [
                        _iconButton(Icons.arrow_back_rounded,
                                () => Navigator.pop(context)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    _T.lime.withValues(alpha: 0.18),
                                    _T.surface2,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                    color: _T.lime.withValues(alpha: 0.3)),
                              ),
                              alignment: Alignment.center,
                              child: const Text('📓',
                                  style: TextStyle(fontSize: 44)),
                            ),
                            const SizedBox(height: 28),
                            Text('Нет активной программы',
                                style: _display(size: 24)),
                            const SizedBox(height: 10),
                            Text(
                              'Создай план питания, чтобы начать отслеживать свой прогресс',
                              textAlign: TextAlign.center,
                              style: _body(size: 14, color: _T.muted),
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: _ActionButton(
                                label: 'ВЕРНУТЬСЯ К ПРОГРАММАМ',
                                onTap: () => Navigator.pop(context),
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
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════════════

  Widget _microLabel(String text) =>
      Text(text, style: _mono(size: 9, color: _T.muted, spacing: 1.5));

  Widget _sectionHeader(String number, String tag, String title,
      {Widget? trailing, Color accent = _T.lime}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.30),
                accent.withValues(alpha: 0.07),
              ],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.20),
                blurRadius: 20,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Text(number,
              style: _display(
                  size: 20,
                  weight: FontWeight.w800,
                  color: accent,
                  height: 1,
                  spacing: -0.5)),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tag, style: _mono(size: 9, color: accent, spacing: 1.7)),
              const SizedBox(height: 3),
              Text(title, style: _display(size: 19)),
            ],
          ),
        ),
        trailing ??
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: accent.withValues(alpha: 0.7), blurRadius: 9),
                ],
              ),
            ),
      ],
    );
  }

  int _countCompletedDays(
      NutritionProvider p, NutritionProgram program, List<PlanDay> days) {
    int count = 0;
    for (final d in days) {
      if (!d.dayType.countsForStats) continue;
      final s = _liveNutritionTotals(p, d.date);
      final goal = d.targetCalories ?? program.targetCalories;
      if (goal > 0 &&
          s.calories >= goal * 0.85 &&
          s.calories <= goal * 1.15) {
        count++;
      }
    }
    return count;
  }

  int _calcStreak(
      NutritionProvider p, List<PlanDay> days, NutritionProgram program) {
    int streak = 0;
    for (int i = days.length - 1; i >= 0; i--) {
      final d = days[i];
      if (d.date.isAfter(DateTime.now())) continue;
      if (!d.dayType.countsForStats) continue;
      final s = _liveNutritionTotals(p, d.date);
      final goal = d.targetCalories ?? program.targetCalories;
      final hit = goal > 0 &&
          s.calories >= goal * 0.85 &&
          s.calories <= goal * 1.15;
      if (hit) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _weekShort(int wd) =>
      const ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'][wd - 1];

  String _weekdayRu(int wd) => const [
    'Понедельник', 'Вторник', 'Среда', 'Четверг',
    'Пятница', 'Суббота', 'Воскресенье'
  ][wd - 1];

  String _monthRu(int m) => const [
    'янв', 'фев', 'мар', 'апр', 'май', 'июн',
    'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
  ][m - 1];

  String _fmtDate(DateTime d) => '${d.day} ${_monthRu(d.month)}';
}

// ═══════════════════════════════════════════════════════════════════════
// MEAL GROUP CARD — цветная полоса приёма пищи
// ═══════════════════════════════════════════════════════════════════════

class _MealGroupCard extends StatelessWidget {
  final NutritionProvider provider;
  final MealType mealType;
  final List<PlanMeal> meals;
  final bool isPast;
  final DateTime selectedDate;
  final VoidCallback onAddFood;
  final Set<String> Function(String mealId) excludedForMeal;
  final Future<void> Function(String mealId, Set<String> excluded)
  onSaveExclusions;
  final Future<void> Function(PlanMeal meal) onEditMeal;
  final Future<void> Function(PlanMeal meal) onDeleteMeal;
  final Future<void> Function(PlanMeal meal) onUnmarkMeal;
  final void Function(double delta) onCalorieDelta;
  final VoidCallback onCalorieSettle;

  const _MealGroupCard({
    required this.provider,
    required this.mealType,
    required this.meals,
    required this.isPast,
    required this.selectedDate,
    required this.onAddFood,
    required this.excludedForMeal,
    required this.onSaveExclusions,
    required this.onEditMeal,
    required this.onDeleteMeal,
    required this.onUnmarkMeal,
    required this.onCalorieDelta,
    required this.onCalorieSettle,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _mealColor(mealType);
    final loggedEntries = provider.getEntriesForDate(selectedDate)
        .where((entry) => entry.mealType == mealType).toList();
    final loggedKcal = _entriesCalories(provider, loggedEntries);
    final plannedKcal = meals.fold<double>(0, (sum, meal) => sum +
        _currentPlanMealCalories(provider, meal, excludedForMeal(meal.id)));
    final hasLogged = loggedKcal > 0;
    final mealIndex = MealType.values.indexOf(mealType) + 1;

    return Padding(
      padding: const EdgeInsets.only(left: 42, right: 0, bottom: 15),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -24,
            top: 29,
            child: Container(
              width: 10, height: 10,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                border: Border.all(color: _T.bg, width: 2),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.85), blurRadius: 10)],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                bottomLeft: Radius.circular(22),
                topRight: Radius.circular(0),
                bottomRight: Radius.circular(0),
              ),
              border: Border(
                left: BorderSide(color: accent.withValues(alpha: 0.75), width: 2),
                top: BorderSide(color: accent.withValues(alpha: 0.18)),
                bottom: BorderSide(color: accent.withValues(alpha: 0.18)),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(accent.withValues(alpha: 0.105), _T.surface2),
                  _T.surface,
                  Color.alphaBlend(accent.withValues(alpha: 0.025), _T.bg),
                ],
              ),
              boxShadow: [BoxShadow(
                color: accent.withValues(alpha: 0.055), blurRadius: 22,
                offset: const Offset(0, 8),
              )],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(17, 16, 16, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('0$mealIndex', style: _display(
                        size: 39, weight: FontWeight.w800,
                        color: accent.withValues(alpha: 0.25), height: 0.95,
                      )),
                      const SizedBox(width: 13),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mealType.displayName.toUpperCase(),
                              style: _display(size: 20, weight: FontWeight.w800, spacing: -0.8)),
                          const SizedBox(height: 4),
                          Text('${meals.length} ${_plural(meals.length, 'блюдо', 'блюда', 'блюд')}  ·  ${mealType.emoji}',
                              style: _mono(size: 8, color: _T.muted, spacing: 0.45)),
                        ],
                      )),
                      if (!isPast)
                        Material(
                          color: accent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            onTap: onAddFood,
                            borderRadius: BorderRadius.circular(11),
                            child: SizedBox(width: 39, height: 39,
                                child: Icon(Icons.add_rounded, color: accent, size: 22)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(children: [
                    Expanded(child: _mealMetric('В ДНЕВНИКЕ', loggedKcal.round(), hasLogged ? _T.mint : _T.muted)),
                    Container(width: 1, height: 29, color: _T.border),
                    Expanded(child: Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: _mealMetric('ПО ПЛАНУ', plannedKcal.round(), accent),
                    )),
                  ]),
                  const SizedBox(height: 12),
                  Container(height: 1, color: accent.withValues(alpha: 0.15)),
                  const SizedBox(height: 3),
                  ...meals.asMap().entries.map((entry) {
                    final meal = entry.value;
                    return _MealItemCard(
                      key: ValueKey(meal.id),
                      provider: provider,
                      meal: meal,
                      mealType: mealType,
                      selectedDate: selectedDate,
                      excludedIngredientIds: excludedForMeal(meal.id),
                      onExclusionsChanged: (excluded) => onSaveExclusions(meal.id, excluded),
                      onEdit: () => onEditMeal(meal),
                      onDelete: () => onDeleteMeal(meal),
                      onUnmark: () => onUnmarkMeal(meal),
                      onCalorieDelta: onCalorieDelta,
                      onCalorieSettle: onCalorieSettle,
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealMetric(String label, int value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _mono(size: 7, color: _T.muted, spacing: 0.9)),
      const SizedBox(height: 3),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('$value', style: _display(size: 19, color: color, weight: FontWeight.w800)),
        const SizedBox(width: 5),
        Padding(padding: const EdgeInsets.only(bottom: 3),
            child: Text('ККАЛ', style: _mono(size: 7, color: _T.muted))),
      ]),
    ],
  );

}

// ═══════════════════════════════════════════════════════════════════════
// MEAL ITEM
// ═══════════════════════════════════════════════════════════════════════

class _MealItemCard extends StatefulWidget {
  final NutritionProvider provider;
  final PlanMeal meal;
  final MealType mealType;
  final DateTime selectedDate;
  final Set<String> excludedIngredientIds;
  final Future<void> Function(Set<String> excluded) onExclusionsChanged;
  final Future<void> Function() onEdit;
  final Future<void> Function() onDelete;
  final Future<void> Function() onUnmark;
  final void Function(double delta) onCalorieDelta;
  final VoidCallback onCalorieSettle;

  const _MealItemCard({
    super.key,
    required this.provider,
    required this.meal,
    required this.mealType,
    required this.selectedDate,
    required this.excludedIngredientIds,
    required this.onExclusionsChanged,
    required this.onEdit,
    required this.onDelete,
    required this.onUnmark,
    required this.onCalorieDelta,
    required this.onCalorieSettle,
  });

  @override
  State<_MealItemCard> createState() => _MealItemCardState();
}

class _MealItemCardState extends State<_MealItemCard> {
  bool _ingredientsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    final provider = widget.provider;
    final rawId = meal.templateId ?? '';
    final isProduct = rawId.startsWith('PROD:');
    final cleanId = isProduct ? rawId.replaceFirst('PROD:', '') : rawId;
    final template = !isProduct
        ? provider.templates.where((item) => item.id == cleanId).firstOrNull : null;
    final product = isProduct
        ? provider.products.where((item) => item.id == cleanId).firstOrNull : null;
    final name = template?.name ?? product?.name ?? 'Неизвестно';
    final accent = _mealColor(widget.mealType);
    final isEaten = meal.isCompleted && meal.note != 'Пропущено';
    final isSkipped = meal.note == 'Пропущено';
    final excluded = widget.excludedIngredientIds;
    final kcal = _currentPlanMealCalories(provider, meal, excluded);
    final portions = meal.portions ?? 1.0;
    final portionLabel = isProduct
        ? '${(portions * 100).round()} г'
        : '${portions.toStringAsFixed(portions % 1 == 0 ? 0 : 1)} порц.';
    final ingredientCount = template?.items.length ?? 0;
    final activeIngredientCount = (ingredientCount - excluded.length).clamp(0, ingredientCount);
    final canEdit = !isSkipped;

    double protein = 0, fat = 0, carbs = 0;
    if (isProduct && product != null) {
      protein = product.protein * portions;
      fat = product.fat * portions;
      carbs = product.carbs * portions;
    } else if (template != null) {
      for (var i = 0; i < template.items.length; i++) {
        if (excluded.contains('idx_$i')) continue;
        final item = template.items[i];
        final food = provider.products.where((p) =>
        _foodKey(p.name) == _foodKey(item.name.toString())).firstOrNull;
        if (food == null) continue;
        final factor = (item.grams as num).toDouble() * portions / 100.0;
        protein += food.protein * factor;
        fat += food.fat * factor;
        carbs += food.carbs * factor;
      }
    }
    final macroTotal = protein + fat + carbs;
    final pShare = macroTotal > 0 ? protein / macroTotal : 1 / 3;
    final fShare = macroTotal > 0 ? fat / macroTotal : 1 / 3;
    final cShare = macroTotal > 0 ? carbs / macroTotal : 1 / 3;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(13, 14, 12, 12),
      decoration: BoxDecoration(
        color: _T.bg.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isEaten
            ? _T.mint.withValues(alpha: 0.27) : _T.border.withValues(alpha: 0.9)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 43, height: 43,
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [accent.withValues(alpha: 0.25), accent.withValues(alpha: 0.055)]),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            alignment: Alignment.center,
            child: Text(isProduct ? (product?.categoryEmoji ?? '🍎') : '🍱',
                style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: _display(size: 16, weight: FontWeight.w700,
                    color: isSkipped ? _T.faint : _T.white, height: 1.08).copyWith(
                    decoration: isSkipped ? TextDecoration.lineThrough : null)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              _miniTag(portionLabel, _T.muted, _T.surface3),
              if (isSkipped)
                _miniTag('пропущено', _T.pink, _T.pink.withValues(alpha: 0.13))
              else if (isEaten)
                _miniTag('в дневнике', _T.mint, _T.mint.withValues(alpha: 0.13))
              else
                _miniTag(isProduct ? 'продукт' : 'блюдо', _T.muted, _T.surface3),
            ]),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${kcal.round()}', style: _display(size: 26, weight: FontWeight.w800,
                color: isSkipped ? _T.faint : _T.lime, height: 0.95)),
            Text('ККАЛ', style: _mono(size: 7, color: _T.muted, spacing: 1.1)),
          ]),
        ]),
        const SizedBox(height: 15),
        Row(children: [
          Text('MACRO SPECTRUM', style: _mono(size: 7, color: _T.muted, spacing: 1.0)),
          const Spacer(),
          _macroValue('Б', protein, _T.lime),
          const SizedBox(width: 10),
          _macroValue('Ж', fat, _T.orange),
          const SizedBox(width: 10),
          _macroValue('У', carbs, _T.blue),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(5), child: SizedBox(
          height: 7,
          child: Row(children: [
            Expanded(flex: (pShare * 1000).round().clamp(1, 1000), child: Container(color: _T.lime)),
            Expanded(flex: (fShare * 1000).round().clamp(1, 1000), child: Container(color: _T.orange)),
            Expanded(flex: (cShare * 1000).round().clamp(1, 1000), child: Container(color: _T.blue)),
          ]),
        )),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(isSkipped ? 'ПРИЁМ ПРОПУЩЕН' : isEaten ? 'УЖЕ ДОБАВЛЕНО В ДНЕВНИК' : 'ЗАПЛАНИРОВАНО',
              style: _mono(size: 7, color: isSkipped ? _T.pink : isEaten ? _T.mint : _T.muted, spacing: 0.55))),
          _checkButton(isEaten, isSkipped),
          if (canEdit)
            IconButton(
              tooltip: 'Изменить блюдо', visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              padding: EdgeInsets.zero,
              onPressed: () { HapticFeedback.selectionClick(); widget.onEdit(); },
              icon: const Icon(Icons.tune_rounded, size: 17, color: _T.muted),
            ),
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 35, minHeight: 35),
            icon: const Icon(Icons.more_horiz_rounded, color: _T.muted, size: 20),
            color: _T.surface2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            itemBuilder: (_) => [
              if (!isEaten && !isSkipped) _menuItem('eat', Icons.check_circle_outline_rounded, _T.lime, 'Отметить как съеденное'),
              if (!isSkipped) _menuItem('edit', Icons.edit_outlined, _T.blue, 'Изменить блюдо'),
              if (!isEaten && !isSkipped) _menuItem('skip', Icons.block_outlined, _T.orange, 'Пропустить'),
              const PopupMenuDivider(height: 1),
              _menuItem('delete', Icons.delete_outline_rounded, _T.pink, 'Удалить блюдо'),
            ],
            onSelected: _onMenuSelected,
          ),
        ]),
        if (template != null && ingredientCount > 0) ...[
          const SizedBox(height: 7),
          InkWell(
            onTap: () { HapticFeedback.selectionClick(); setState(() => _ingredientsExpanded = !_ingredientsExpanded); },
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Icon(Icons.restaurant_menu_rounded, size: 14, color: accent),
                const SizedBox(width: 8),
                Text('СОСТАВ', style: _mono(size: 8, color: _T.text, spacing: 0.8)),
                const SizedBox(width: 7),
                Text('$activeIngredientCount / $ingredientCount', style: _mono(size: 8, color: _T.muted)),
                const Spacer(),
                Text(_ingredientsExpanded ? 'СВЕРНУТЬ' : 'РАСКРЫТЬ',
                    style: _mono(size: 7, color: accent, spacing: 0.7)),
                AnimatedRotation(turns: _ingredientsExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: accent)),
              ]),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _ingredientsExpanded
                ? _ingredientsList(template, isEaten, isSkipped)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ]),
    );
  }

  Widget _miniTag(String label, Color color, Color background) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Text(
        label,
        style: _mono(size: 7, color: color, spacing: 0.25),
      ),
    );
  }

  Widget _macroValue(String label, double value, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: _mono(size: 8, color: color, spacing: 0.2)),
      const SizedBox(width: 3),
      Text('${value.round()}г', style: _mono(size: 8, color: _T.text, spacing: 0)),
    ],
  );

  PopupMenuEntry<String> _menuItem(
      String value, IconData icon, Color color, String label) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 10),
          Text(label, style: _body(size: 12, weight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _ingredientsList(dynamic template, bool isEaten, bool isSkipped) {
    final allEntries = widget.provider
        .getEntriesForDate(widget.selectedDate)
        .where((entry) => entry.mealType == widget.mealType)
        .toList();
    final entries = _entriesForThisMeal(template, allEntries);
    return Container(
      margin: const EdgeInsets.only(left: 49, bottom: 10),
      padding: const EdgeInsets.fromLTRB(11, 4, 8, 6),
      decoration: _insetDecoration(radius: 12),
      child: Column(
        children: [
          for (var i = 0; i < template.items.length; i++) ...[
            if (i > 0) Container(height: 1, color: _T.border),
            _ingredientRow(template.items[i], i, entries, isEaten, isSkipped),
          ],
          if (!isSkipped)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: widget.onEdit,
                icon: const Icon(Icons.tune_rounded, size: 13, color: _T.lime),
                label: Text('Настроить состав',
                    style: _body(
                        size: 10, color: _T.lime, weight: FontWeight.w700)),
                style: TextButton.styleFrom(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<FoodDiaryEntry> _entriesForThisMeal(
      dynamic template, List<FoodDiaryEntry> allEntries) {
    final same = widget.provider
        .getMealsForDay(widget.selectedDate)
        .where((m) =>
    m.mealType == widget.mealType &&
        m.templateId == widget.meal.templateId &&
        m.note != 'Пропущено')
        .length;
    final templateEntries = allEntries
        .where((entry) =>
    entry.templateId == widget.meal.templateId ||
        _foodKey(entry.templateName ?? '') ==
            _foodKey(template.name.toString()))
        .toList();
    if (same <= 1) {
      return templateEntries.isNotEmpty ? templateEntries : allEntries;
    }
    final pool = List<FoodDiaryEntry>.from(
        templateEntries.isNotEmpty ? templateEntries : allEntries);
    final result = <FoodDiaryEntry>[];
    for (final item in template.items) {
      final name = _foodKey(item.name.toString());
      final grams =
          (item.grams as num).toDouble() * (widget.meal.portions ?? 1.0);
      final index = pool.indexWhere((entry) =>
      _foodKey(entry.productName) == name &&
          (entry.grams - grams).abs() <= (grams * 0.12).clamp(3.0, 12.0));
      if (index >= 0) result.add(pool.removeAt(index));
    }
    return result;
  }

  Widget _ingredientRow(dynamic item, int index, List<FoodDiaryEntry> entries,
      bool isEaten, bool isSkipped) {
    final id = 'idx_$index';
    final excluded = widget.excludedIngredientIds.contains(id);
    final name = item.name.toString();
    final grams =
        (item.grams as num).toDouble() * (widget.meal.portions ?? 1.0);
    final matched = entries
        .where((entry) => _foodKey(entry.productName) == _foodKey(name))
        .toList();
    final logged = isEaten && matched.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: excluded ? _T.pink : _T.mint,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (excluded ? _T.pink : _T.mint).withValues(alpha: 0.6),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _body(
                size: 10,
                color: excluded ? _T.faint : _T.text,
                weight: FontWeight.w600,
              ).copyWith(
                decoration: excluded ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text('${grams.round()} г',
              style: _mono(size: 8, color: _T.muted, spacing: 0.1)),
          const SizedBox(width: 8),
          if (!isSkipped && logged)
            IconButton(
              tooltip: 'Удалить ингредиент из дневника',
              visualDensity: VisualDensity.compact,
              constraints:
              const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              onPressed: () async {
                final confirmed =
                await _confirmIngredientRemoval(context, name);
                if (!confirmed) return;
                final entry = matched.first;
                widget.onCalorieDelta(-_entryCalories(widget.provider, entry));
                await widget.provider.removeEntry(entry.id);
                final next = Set<String>.from(widget.excludedIngredientIds)
                  ..add(id);
                await widget.onExclusionsChanged(next);
                widget.onCalorieSettle();
              },
              icon: const Icon(Icons.remove_circle_outline_rounded,
                  size: 16, color: _T.pink),
            )
          else if (!isSkipped && !isEaten)
            IconButton(
              tooltip: excluded ? 'Вернуть ингредиент' : 'Убрать ингредиент',
              visualDensity: VisualDensity.compact,
              constraints:
              const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              onPressed: () async {
                final next = Set<String>.from(widget.excludedIngredientIds);
                if (excluded) {
                  next.remove(id);
                } else {
                  next.add(id);
                }
                await widget.onExclusionsChanged(next);
              },
              icon: Icon(
                excluded
                    ? Icons.add_circle_outline_rounded
                    : Icons.remove_circle_outline_rounded,
                size: 16,
                color: excluded ? _T.mint : _T.pink,
              ),
            )
          else if (excluded)
              const Icon(Icons.remove_circle_outline_rounded,
                  size: 14, color: _T.pink),
        ],
      ),
    );
  }

  Future<bool> _confirmIngredientRemoval(
      BuildContext context, String name) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _T.surface2,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: _T.pink.withValues(alpha: 0.35)),
        ),
        title: Text('Убрать ингредиент?', style: _display(size: 19)),
        content: Text(
          '$name будет удалён из записей этого блюда за выбранный день.',
          style: _body(size: 12, color: _T.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: _body(color: _T.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Убрать',
                style: _body(color: _T.pink, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _onMenuSelected(String value) async {
    final provider = widget.provider;
    final meal = widget.meal;
    final isEaten = meal.isCompleted && meal.note != 'Пропущено';
    final isSkipped = meal.note == 'Пропущено';
    if (value == 'eat' && !isEaten && !isSkipped) {
      await _markMealCompleted();
    } else if (value == 'skip') {
      // Пропуск не меняет калории — без вибрации.
      await provider.skipMeal(meal.id);
    } else if (value == 'edit') {
      await widget.onEdit();
    } else if (value == 'delete') {
      await widget.onDelete();
    }
  }

  Future<void> _markMealCompleted() async {
    final provider = widget.provider;
    final meal = widget.meal;
    // Поезд калорий стартует в момент нажатия, до первого await.
    final expected = _currentPlanMealCalories(
        provider, meal, widget.excludedIngredientIds);
    widget.onCalorieDelta(expected);
    final beforeIds = provider
        .getEntriesForDate(widget.selectedDate)
        .map((entry) => entry.id)
        .toSet();
    await provider.markMealAsCompleted(
      meal.id,
      portions: meal.portions ?? 1.0,
      date: widget.selectedDate,
    );
    final rawId = meal.templateId ?? '';
    if (!rawId.startsWith('PROD:') &&
        widget.excludedIngredientIds.isNotEmpty) {
      final template =
          provider.templates.where((item) => item.id == rawId).firstOrNull;
      if (template != null) {
        final excludedNames = <String, int>{};
        for (var i = 0; i < template.items.length; i++) {
          if (!widget.excludedIngredientIds.contains('idx_$i')) continue;
          final name = _foodKey(template.items[i].name.toString());
          excludedNames[name] = (excludedNames[name] ?? 0) + 1;
        }
        final created = provider
            .getEntriesForDate(widget.selectedDate)
            .where((entry) =>
        !beforeIds.contains(entry.id) &&
            entry.mealType == widget.mealType &&
            entry.templateId == meal.templateId)
            .toList();
        for (final entry in created) {
          final name = _foodKey(entry.productName);
          final remaining = excludedNames[name] ?? 0;
          if (remaining > 0) {
            await provider.removeEntry(entry.id);
            excludedNames[name] = remaining - 1;
          }
        }
      }
    }
    widget.onCalorieSettle();
  }

  Widget _checkButton(bool isEaten, bool isSkipped) {
    final color = isEaten ? _T.mint : (isSkipped ? _T.pink : _T.borderLight);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        if (isEaten) {
          await widget.onUnmark();
        } else if (!isSkipped) {
          await _markMealCompleted();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        width: 33,
        height: 33,
        decoration: BoxDecoration(
          gradient: isEaten
              ? const LinearGradient(colors: [_T.mint, _T.limeDark])
              : LinearGradient(colors: [_T.surface3, _T.surface2]),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.3),
          boxShadow: isEaten
              ? [
            BoxShadow(
              color: _T.mint.withValues(alpha: 0.45),
              blurRadius: 14,
              spreadRadius: -3,
            ),
          ]
              : null,
        ),
        alignment: Alignment.center,
        child: Icon(
          isEaten
              ? Icons.check_rounded
              : (isSkipped ? Icons.block_rounded : Icons.add_rounded),
          size: 17,
          color: isEaten ? _T.bg : (isSkipped ? _T.pink : _T.muted),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// WEEK STATS
// ═══════════════════════════════════════════════════════════════════════

class _WeekDayStat {
  final DateTime date;
  final PlanDay? planDay;
  final bool isFuture;
  final bool hasData;
  final bool counts;
  final double calories;
  final double protein;
  final double fat;
  final double carbs;
  final double waterMl;
  final double goalCalories;
  final double goalProtein;
  final double goalFat;
  final double goalCarbs;
  final double goalWaterMl;

  const _WeekDayStat({
    required this.date,
    required this.planDay,
    required this.isFuture,
    required this.hasData,
    required this.counts,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.waterMl,
    required this.goalCalories,
    required this.goalProtein,
    required this.goalFat,
    required this.goalCarbs,
    required this.goalWaterMl,
  });
}

class _WeekStats {
  final DateTime start;
  final DateTime end;
  final List<_WeekDayStat> week;
  final int elapsed;
  final int tracked;
  final int missed;
  final int hitDays;
  final int overDays;
  final int underDays;
  final double avgCalories;
  final double avgProtein;
  final double avgFat;
  final double avgCarbs;
  final double avgWater;
  final double goalCalories;
  final double goalProtein;
  final double goalFat;
  final double goalCarbs;
  final double goalWater;

  const _WeekStats({
    required this.start,
    required this.end,
    required this.week,
    required this.elapsed,
    required this.tracked,
    required this.missed,
    required this.hitDays,
    required this.overDays,
    required this.underDays,
    required this.avgCalories,
    required this.avgProtein,
    required this.avgFat,
    required this.avgCarbs,
    required this.avgWater,
    required this.goalCalories,
    required this.goalProtein,
    required this.goalFat,
    required this.goalCarbs,
    required this.goalWater,
  });
}

class _Insight {
  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  const _Insight(this.icon, this.color, this.title, this.detail);
}

// ═══════════════════════════════════════════════════════════════════════
// FOOD CONFIG
// ═══════════════════════════════════════════════════════════════════════

class _FoodConfig {
  final bool isProduct;
  final String id;
  final String name;
  final String emoji;
  final double baseCalories;
  final double portions;
  final double grams;
  final double excludedCaloriesPerPortion;
  final Set<String> excludedIngredientIds;

  _FoodConfig({
    required this.isProduct,
    required this.id,
    required this.name,
    required this.baseCalories,
    String? emoji,
    this.portions = 1.0,
    this.grams = 100.0,
    this.excludedCaloriesPerPortion = 0.0,
    Set<String>? excludedIngredientIds,
  })  : emoji = emoji ?? (isProduct ? '🍎' : '🍱'),
        excludedIngredientIds = excludedIngredientIds ?? {};

  String get templateId => isProduct ? 'PROD:$id' : id;

  double get netCaloriesPerPortion {
    final v = baseCalories - excludedCaloriesPerPortion;
    return v < 0 ? 0 : v;
  }

  double get totalCalories => isProduct
      ? baseCalories * (grams / 100.0)
      : netCaloriesPerPortion * portions;

  _FoodConfig copyWith({
    double? portions,
    double? grams,
    double? excludedCaloriesPerPortion,
    Set<String>? excludedIngredientIds,
  }) {
    return _FoodConfig(
      isProduct: isProduct,
      id: id,
      name: name,
      emoji: emoji,
      baseCalories: baseCalories,
      portions: portions ?? this.portions,
      grams: grams ?? this.grams,
      excludedCaloriesPerPortion:
      excludedCaloriesPerPortion ?? this.excludedCaloriesPerPortion,
      excludedIngredientIds:
      excludedIngredientIds ?? this.excludedIngredientIds,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FOOD LIBRARY SHEET
// ═══════════════════════════════════════════════════════════════════════

class _FoodLibrarySheet extends StatefulWidget {
  final NutritionProvider provider;
  final String title;
  final String? subtitle;
  final bool allowConfig;
  final _FoodConfig? initialConfig;

  const _FoodLibrarySheet({
    required this.provider,
    required this.title,
    this.subtitle,
    this.allowConfig = true,
    this.initialConfig,
  });

  @override
  State<_FoodLibrarySheet> createState() => _FoodLibrarySheetState();
}

class _FoodLibrarySheetState extends State<_FoodLibrarySheet> {
  final _searchCtrl = TextEditingController();
  final _gramsCtrl = TextEditingController(text: '100');
  String _query = '';
  int _filter = 0;
  _FoodConfig? _configuring;

  @override
  void initState() {
    super.initState();
    _configuring = widget.initialConfig;
    if (widget.initialConfig != null) {
      _gramsCtrl.text = widget.initialConfig!.grams.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _gramsCtrl.dispose();
    super.dispose();
  }

  void _onPick(_FoodConfig food) {
    if (widget.allowConfig) {
      _gramsCtrl.text = food.grams.toInt().toString();
      setState(() => _configuring = food);
    } else {
      Navigator.pop(context, food);
    }
  }

  double _itemKcal(dynamic item) {
    final name = (item.name as String).trim().toLowerCase();
    final grams = (item.grams as num).toDouble();
    final product = widget.provider.products
        .where((p) => p.name.trim().toLowerCase() == name)
        .firstOrNull;
    if (product == null) return 0;
    return product.calories * grams / 100.0;
  }

  double _excludedCaloriesFor(_FoodConfig food) {
    if (food.isProduct || food.excludedIngredientIds.isEmpty) return 0;
    final template =
        widget.provider.templates.where((t) => t.id == food.id).firstOrNull;
    if (template == null) return 0;
    double sum = 0;
    for (var i = 0; i < template.items.length; i++) {
      if (food.excludedIngredientIds.contains('idx_$i')) {
        sum += _itemKcal(template.items[i]);
      }
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final templates = widget.provider.templates
        .where((t) => q.isEmpty || t.name.toLowerCase().contains(q))
        .toList();
    final products = widget.provider.products
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
        .toList();
    final showTemplates = _filter != 2 && templates.isNotEmpty;
    final showProducts = _filter != 1 && products.isNotEmpty;
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final availableHeight =
    (media.size.height - bottomInset).clamp(320.0, media.size.height).toDouble();
    final sheetHeight = math.min(availableHeight * 0.94, 780.0).toDouble();
    final isConfig = _configuring != null;
    final accent = isConfig ? _T.amber : _T.lime;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Material(
          color: _T.bgTop,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(accent.withValues(alpha: 0.09), _T.surface),
                  _T.bgTop,
                ],
                stops: const [0, 0.35],
              ),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: _T.border),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _T.surfaceHi,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(21, 22, 21, 15),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isConfig
                                    ? (widget.initialConfig != null
                                    ? 'DISH EDITOR'
                                    : 'FOOD SETTINGS')
                                    : 'FOOD DATABASE',
                                style: _mono(
                                    color: accent, size: 9, spacing: 1.7),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                isConfig
                                    ? (widget.initialConfig != null
                                    ? 'Редактор блюда'
                                    : 'Настрой порцию')
                                    : widget.title,
                                style: _display(size: 27),
                              ),
                              if (!isConfig && widget.subtitle != null) ...[
                                const SizedBox(height: 4),
                                Text(widget.subtitle!,
                                    style: _body(size: 12, color: _T.muted)),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (isConfig)
                          _PickerTextButton(
                            label: 'НАЗАД',
                            onTap: () =>
                                setState(() => _configuring = null),
                          )
                        else
                          _PickerCloseButton(
                              onTap: () => Navigator.pop(context)),
                      ],
                    ),
                  ),
                  if (!isConfig) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        decoration: _insetDecoration(radius: 14),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: _body(size: 14),
                          cursorColor: _T.lime,
                          decoration: InputDecoration(
                            hintText: 'Поиск продукта или рецепта...',
                            hintStyle: _body(size: 12, color: _T.faint),
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: _T.lime, size: 20),
                            border: InputBorder.none,
                            contentPadding:
                            const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          _filterChip('ВСЕ', 0),
                          const SizedBox(width: 8),
                          _filterChip('РЕЦЕПТЫ', 1),
                          const SizedBox(width: 8),
                          _filterChip('ПРОДУКТЫ', 2),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 17),
                  Expanded(
                    child: isConfig
                        ? _configPanel()
                        : (showTemplates || showProducts)
                        ? ListView(
                      padding:
                      const EdgeInsets.fromLTRB(20, 0, 20, 25),
                      children: [
                        if (showTemplates) ...[
                          _categoryHeader(
                              'РЕЦЕПТЫ', templates.length, _T.cyan),
                          const SizedBox(height: 10),
                          ...templates.map(
                                (t) => _FoodItemTile(
                              emoji: '🍱',
                              name: t.name,
                              subtitle:
                              '${_templateCaloriesFromProducts(widget.provider, t).round()} ккал / порция',
                              category: 'РЕЦЕПТ',
                              categoryColor: _T.cyan,
                              onTap: () => _onPick(_FoodConfig(
                                isProduct: false,
                                id: t.id,
                                name: t.name,
                                baseCalories:
                                _templateCaloriesFromProducts(
                                    widget.provider, t),
                              )),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        if (showProducts) ...[
                          _categoryHeader(
                              'ПРОДУКТЫ', products.length, _T.mint),
                          const SizedBox(height: 10),
                          ...products.map(
                                (p) => _FoodItemTile(
                              emoji: p.categoryEmoji ?? '🍎',
                              name: p.name,
                              subtitle:
                              '${p.calories.round()} ккал / 100 г',
                              category: 'ПРОДУКТ',
                              categoryColor: _T.mint,
                              onTap: () => _onPick(_FoodConfig(
                                isProduct: true,
                                id: p.id,
                                name: p.name,
                                emoji: p.categoryEmoji,
                                baseCalories: p.calories,
                              )),
                            ),
                          ),
                        ],
                      ],
                    )
                        : Padding(
                      padding: const EdgeInsets.only(top: 70),
                      child: Column(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: _T.surface2,
                              borderRadius:
                              BorderRadius.circular(24),
                              border:
                              Border.all(color: _T.border),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                                Icons.search_off_rounded,
                                color: _T.faint,
                                size: 36),
                          ),
                          const SizedBox(height: 16),
                          Text('Ничего не найдено',
                              style: _display(size: 18)),
                          const SizedBox(height: 6),
                          Text('Попробуй изменить поисковый запрос',
                              style: _body(
                                  size: 12, color: _T.muted)),
                        ],
                      ),
                    ),
                  ),
                  if (isConfig) _configFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryHeader(String title, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(color.withValues(alpha: 0.20), _T.surface2),
            _T.surface,
          ],
        ),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        children: [
          Text(title, style: _mono(size: 10, color: color, spacing: 1.4)),
          const Spacer(),
          Text('$count ITEMS', style: _mono(size: 8, color: _T.muted)),
        ],
      ),
    );
  }

  Widget _configPanel() {
    final food = _configuring!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _panelDecoration(accent: _T.amber, tint: 0.13),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _T.amber.withValues(alpha: 0.26),
                      _T.surface3,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border:
                  Border.all(color: _T.amber.withValues(alpha: 0.4)),
                ),
                child:
                Text(food.emoji, style: const TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(food.name, style: _display(size: 18)),
                    const SizedBox(height: 5),
                    Text(food.isProduct ? 'PRODUCT' : 'RECIPE',
                        style: _mono(size: 9, color: _T.amber)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 23),
        if (food.isProduct) ...[
          _configSectionTitle('WEIGHT', 'Вес продукта'),
          const SizedBox(height: 11),
          _weightInput(food),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [50, 100, 150, 200, 250, 300].map((grams) {
              return _ValueChip(
                label: '$grams г',
                selected: food.grams == grams,
                onTap: () {
                  _gramsCtrl.text = '$grams';
                  setState(
                          () => _configuring = food.copyWith(grams: grams.toDouble()));
                },
              );
            }).toList(),
          ),
        ] else ...[
          _configSectionTitle('PORTIONS', 'Количество порций'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [0.5, 1.0, 1.5, 2.0, 2.5, 3.0].map((portion) {
              return _ValueChip(
                label: '$portion×',
                selected: food.portions == portion,
                onTap: () => setState(
                        () => _configuring = food.copyWith(portions: portion)),
              );
            }).toList(),
          ),
          const SizedBox(height: 25),
          _configSectionTitle('INGREDIENTS', 'Состав рецепта'),
          const SizedBox(height: 6),
          Text('Нажимай на ингредиенты, чтобы исключать их из рецепта.',
              style: _body(size: 11, color: _T.muted, height: 1.5)),
          const SizedBox(height: 13),
          ..._ingredientTiles(food),
        ],
        const SizedBox(height: 22),
        _nutritionPreview(food),
      ],
    );
  }

  Widget _configSectionTitle(String tag, String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tag, style: _mono(size: 9, color: _T.amber, spacing: 1.5)),
        const SizedBox(height: 5),
        Text(title, style: _display(size: 19)),
      ],
    );
  }

  Widget _weightInput(_FoodConfig food) {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 10, 17, 10),
      decoration: _insetDecoration(accent: _T.lime, radius: 15),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _gramsCtrl,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              cursorColor: _T.lime,
              style: _display(size: 34, color: _T.lime),
              decoration: InputDecoration(
                hintText: '100',
                hintStyle: _display(size: 34, color: _T.faint),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                final grams = double.tryParse(value) ?? 0;
                if (grams >= 0) {
                  setState(() => _configuring = food.copyWith(grams: grams));
                }
              },
            ),
          ),
          Text('GRAMS', style: _mono(size: 11, color: _T.lime)),
        ],
      ),
    );
  }

  List<Widget> _ingredientTiles(_FoodConfig food) {
    final template =
        widget.provider.templates.where((t) => t.id == food.id).firstOrNull;
    if (template == null) {
      return [Text('Данные рецепта не найдены', style: _body(color: _T.muted))];
    }
    return template.items.asMap().entries.map((e) {
      final idx = e.key;
      final item = e.value;
      final id = 'idx_$idx';
      final excluded = food.excludedIngredientIds.contains(id);
      final scaledGrams = item.grams * food.portions;
      final kcal = _itemKcal(item) * food.portions;
      final color = excluded ? _T.pink : _T.mint;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: () {
            final newExcluded = Set<String>.from(food.excludedIngredientIds);
            if (excluded) {
              newExcluded.remove(id);
            } else {
              newExcluded.add(id);
            }
            final updated = food.copyWith(excludedIngredientIds: newExcluded);
            setState(() => _configuring = updated.copyWith(
              excludedCaloriesPerPortion: _excludedCaloriesFor(updated),
            ));
          },
          borderRadius: BorderRadius.circular(13),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: LinearGradient(
                colors: [
                  Color.alphaBlend(
                      color.withValues(alpha: excluded ? 0.10 : 0.16),
                      _T.surface2),
                  _T.surface,
                ],
              ),
              border: Border.all(color: color.withValues(alpha: 0.38)),
            ),
            child: Row(
              children: [
                Container(
                  width: 25,
                  height: 25,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withValues(alpha: 0.65)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    excluded ? Icons.remove_rounded : Icons.check_rounded,
                    size: 15,
                    color: _T.bg,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: _body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: excluded ? _T.faint : _T.white,
                        ).copyWith(
                          decoration:
                          excluded ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${scaledGrams.round()} г · ${kcal.round()} ккал',
                          style: _mono(size: 9, color: _T.muted)),
                    ],
                  ),
                ),
                Text(excluded ? 'OFF' : 'ON',
                    style: _mono(size: 9, color: color)),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _nutritionPreview(_FoodConfig food) {
    final calories = food.totalCalories;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(_T.lime.withValues(alpha: 0.24), _T.surface2),
            Color.alphaBlend(_T.mint.withValues(alpha: 0.10), _T.surface),
          ],
        ),
        border: Border.all(color: _T.lime.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: _T.lime.withValues(alpha: 0.14),
            blurRadius: 24,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('NUTRITION PREVIEW',
              style: _mono(size: 9, color: _T.lime, spacing: 1.4)),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${calories.round()}',
                  style: _display(
                      size: 44, color: _T.lime, weight: FontWeight.w800)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('KCAL', style: _mono(size: 10, color: _T.lime)),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              _macroPreview('Б', (calories * 0.3 / 4).round(), _T.mint),
              _macroPreview('Ж', (calories * 0.3 / 9).round(), _T.amber),
              _macroPreview('У', (calories * 0.4 / 4).round(), _T.purple),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroPreview(String label, int value, Color color) {
    return Expanded(
      child: Row(
        children: [
          Text(label, style: _display(size: 16, color: color)),
          const SizedBox(width: 6),
          Text('${value}г', style: _mono(size: 10, color: _T.white)),
        ],
      ),
    );
  }

  Widget _filterChip(String label, int index) {
    final sel = _filter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: sel
                  ? [_T.lime, _T.limeDark]
                  : [_T.surface3, _T.surface2],
            ),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: sel ? _T.lime : _T.border),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: _mono(
                size: 9,
                color: sel ? _T.bg : _T.muted,
                spacing: 0.8,
              )),
        ),
      ),
    );
  }

  Widget _configFooter() {
    final food = _configuring!;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 10),
      decoration: BoxDecoration(
        color: _T.surface,
        border: const Border(top: BorderSide(color: _T.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: _ActionButton(
            label:
            '${widget.initialConfig != null ? 'СОХРАНИТЬ' : 'ДОБАВИТЬ'} · ${food.totalCalories.round()} ККАЛ',
            onTap: () => Navigator.pop(context, _configuring),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FOOD ITEM
// ═══════════════════════════════════════════════════════════════════════

class _FoodItemTile extends StatelessWidget {
  final String emoji;
  final String name;
  final String subtitle;
  final String category;
  final Color categoryColor;
  final VoidCallback onTap;

  const _FoodItemTile({
    required this.emoji,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.categoryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color.alphaBlend(
                      categoryColor.withValues(alpha: 0.10), _T.surface2),
                  _T.surface,
                ],
              ),
              border: Border.all(color: _T.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        categoryColor.withValues(alpha: 0.22),
                        _T.surface3,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: categoryColor.withValues(alpha: 0.32)),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _body(size: 13, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: _mono(size: 9, color: _T.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: categoryColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(category,
                      style: _mono(
                          size: 8, color: categoryColor, spacing: 0.3)),
                ),
                const SizedBox(width: 6),
                Icon(Icons.add_circle_rounded, size: 21, color: categoryColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// SHARED COMPONENTS
// ═══════════════════════════════════════════════════════════════════════

class _PageBackdrop extends StatelessWidget {
  const _PageBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_T.bgTop, _T.bg, _T.bgBottom],
          stops: [0, 0.45, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -150,
            right: -120,
            child: _orb(_T.lime, 360, 0.11),
          ),
          Positioned(
            top: 430,
            left: -170,
            child: _orb(_T.cyan, 330, 0.075),
          ),
          Positioned(
            bottom: -140,
            right: -90,
            child: _orb(_T.purple, 320, 0.07),
          ),
        ],
      ),
    );
  }

  Widget _orb(Color color, double size, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.25),
              Colors.transparent,
            ],
            stops: const [0, 0.5, 1],
          ),
        ),
      ),
    );
  }
}

class _GradientBar extends StatelessWidget {
  final double value;
  final Color from;
  final Color to;
  final double height;

  const _GradientBar({
    required this.value,
    required this.from,
    required this.to,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: _T.surface3)),
            if (v > 0)
              FractionallySizedBox(
                widthFactor: v,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [from, to]),
                    boxShadow: [
                      BoxShadow(
                        color: to.withValues(alpha: 0.45),
                        blurRadius: 9,
                        spreadRadius: -2,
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

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: _T.lime.withValues(alpha: 0.30),
            blurRadius: 22,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [_T.lime, _T.limeDark],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      style: _display(
                        size: 13,
                        color: _T.bg,
                        weight: FontWeight.w800,
                        spacing: 0.3,
                      )),
                  const SizedBox(width: 9),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 18, color: _T.bg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerTextButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PickerTextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: _T.surface3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: const BorderSide(color: _T.borderLight),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(label, style: _mono(color: _T.lime, size: 10)),
    );
  }
}

class _PickerCloseButton extends StatelessWidget {
  final VoidCallback onTap;

  const _PickerCloseButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient:
            const LinearGradient(colors: [_T.surface3, _T.surface2]),
            border: Border.all(color: _T.borderLight),
          ),
          child: const Icon(Icons.close_rounded, size: 19, color: _T.white),
        ),
      ),
    );
  }
}

class _ValueChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ValueChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding:
        const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: selected
                ? [_T.lime, _T.limeDark]
                : [_T.surface3, _T.surface2],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: selected ? _T.lime : _T.border),
          boxShadow: selected
              ? [
            BoxShadow(
              color: _T.lime.withValues(alpha: 0.28),
              blurRadius: 16,
              spreadRadius: -5,
            ),
          ]
              : null,
        ),
        child: Text(label,
            style: _body(
              size: 12,
              weight: FontWeight.w700,
              color: selected ? _T.bg : _T.white,
            )),
      ),
    );
  }
}
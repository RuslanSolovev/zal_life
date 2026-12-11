// features/nutrition/ui/screens/plan_builder_screen.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/nutrition_models.dart';
import '../../models/nutrition_program.dart';
import '../../providers/nutrition_provider.dart';

// ═══════════════════════════════════════════════════════════════════════
// ZAL LIFE — NUTRITION ARCHITECT
// WARM EDITORIAL / LIGHT PERFORMANCE — TRACKER VISUAL LANGUAGE
// ═══════════════════════════════════════════════════════════════════════

class _T {
  static const bg = Color(0xFFF4F2EC);
  static const bgTop = Color(0xFFFAF9F5);
  static const bgBottom = Color(0xFFECEAE2);

  static const surface = Color(0xFFFFFFFF);
  static const surface2 = Color(0xFFF8F7F2);
  static const surface3 = Color(0xFFE5E3DA);
  static const surfaceHi = Color(0xFFDCD9CF);

  static const lime = Color(0xFFA8B77A);
  static const limeDark = Color(0xFF7F9160);
  static const limeSoft = Color(0xFFEEF1E6);
  static const mint = Color(0xFF398A69);
  static const cyan = Color(0xFF286D7D);
  static const blue = Color(0xFF536FCE);
  static const purple = Color(0xFF8A70B5);
  static const orange = Color(0xFFD9854E);
  static const amber = Color(0xFFD8A743);
  static const pink = Color(0xFFC96E79);
  static const red = Color(0xFFC6534F);

  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF20231F);
  static const text = Color(0xFF30342E);
  static const muted = Color(0xFF5D6258);
  static const faint = Color(0xFF85897E);

  static const border = Color(0xFFE2E0D7);
  static const borderLight = Color(0xFFB8B6AC);
}

BoxDecoration _softSurfaceDecoration({
  required Color accent,
  double radius = 20,
  double tint = 0.12,
  bool glow = true,
}) {
  return BoxDecoration(
    color: _T.surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: accent.withOpacity(0.20 + tint * 0.10),
      width: 1,
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF34372E).withOpacity(0.055),
        blurRadius: 24,
        offset: const Offset(0, 9),
      ),
      if (glow)
        BoxShadow(
          color: accent.withOpacity(0.065),
          blurRadius: 20,
          spreadRadius: -8,
        ),
    ],
  );
}

BoxDecoration _softInsetDecoration({Color? accent, double radius = 14}) {
  return BoxDecoration(
    color: _T.surface2,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: accent?.withOpacity(0.28) ?? _T.border,
    ),
  );
}

Color _mealAccent(MealType type) {
  switch (type) {
    case MealType.breakfast:
      return _T.orange;
    case MealType.lunch:
      return _T.lime;
    case MealType.dinner:
      return _T.blue;
    default:
      return _T.purple;
  }
}

TextStyle _display({
  double size = 22,
  FontWeight weight = FontWeight.w700,
  Color color = _T.ink,
  double height = 1.05,
  double spacing = -0.8,
}) =>
    GoogleFonts.manrope(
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
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
    );

// ═══════════════════════════════════════════════════════════════════════
// DATA
// ═══════════════════════════════════════════════════════════════════════

class _SelectedFood {
  final bool isProduct;
  final String id;
  final String name;
  final double baseCalories;
  final double portions;
  final double grams;
  final double excludedCaloriesPerPortion;
  final Set<String> excludedIngredientIds;

  _SelectedFood({
    required this.isProduct,
    required this.id,
    required this.name,
    required this.baseCalories,
    this.portions = 1,
    this.grams = 100,
    this.excludedCaloriesPerPortion = 0,
    Set<String>? excludedIngredientIds,
  }) : excludedIngredientIds = excludedIngredientIds ?? {};

  double get netCaloriesPerPortion {
    final result = baseCalories - excludedCaloriesPerPortion;
    return result < 0 ? 0 : result;
  }

  double get totalCalories => isProduct
      ? baseCalories * grams / 100
      : netCaloriesPerPortion * portions;

  _SelectedFood copyWith({
    double? portions,
    double? grams,
    double? excludedCaloriesPerPortion,
    Set<String>? excludedIngredientIds,
  }) {
    return _SelectedFood(
      isProduct: isProduct,
      id: id,
      name: name,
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

class _PlannedMeal {
  final MealType type;
  final List<_SelectedFood> foods;

  _PlannedMeal({
    required this.type,
    List<_SelectedFood>? foods,
  }) : foods = foods ?? [];
}

// ═══════════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════════

class PlanBuilderScreen extends StatefulWidget {
  const PlanBuilderScreen({super.key});

  @override
  State<PlanBuilderScreen> createState() => _PlanBuilderScreenState();
}

class _PlanBuilderScreenState extends State<PlanBuilderScreen> {
  final _nameCtrl = TextEditingController(text: 'Моя программа');
  final _kcalCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();

  int _durationDays = 7;
  DateTime _startDate = DateTime.now();
  late DateTime _selectedDate;

  bool _creating = false;
  bool _initialized = false;

  final Map<String, List<_PlannedMeal>> _dailyMeals = {};
  final Map<String, PlanDayType> _dailyTypes = {};

  String? _backgroundImage;

  final List<String> _presetBackgrounds = [
    'assets/images/nature_hero3.jpg',
    'assets/images/nature_hero5.jpg',
    'assets/images/nature_hero8.jpg',
    'assets/images/nature_hero12.jpg',
  ];

  double get _kcal => double.tryParse(_kcalCtrl.text) ?? 0;
  double get _protein => double.tryParse(_proteinCtrl.text) ?? 0;
  double get _fat => double.tryParse(_fatCtrl.text) ?? 0;
  double get _carbs => double.tryParse(_carbsCtrl.text) ?? 0;

  List<DateTime> get _allDates =>
      List.generate(_durationDays, (i) => _startDate.add(Duration(days: i)));

  @override
  void initState() {
    super.initState();
    _selectedDate = _startDate;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<NutritionProvider>();
      final goals = provider.defaultGoals;
      final profile = provider.userProfile;

      if (goals != null) {
        _kcalCtrl.text = goals.calories.round().toString();
        _proteinCtrl.text = goals.protein.round().toString();
        _fatCtrl.text = goals.fat.round().toString();
        _carbsCtrl.text = goals.carbs.round().toString();
      } else if (profile != null) {
        _kcalCtrl.text = profile.targetCalories.round().toString();
        _proteinCtrl.text = profile.recommendedProtein.round().toString();
        _fatCtrl.text = profile.recommendedFat.round().toString();
        _carbsCtrl.text = profile.recommendedCarbs.round().toString();
      }

      _initDailyMeals();

      setState(() => _initialized = true);
    });
  }

  void _initDailyMeals() {
    _dailyMeals.clear();
    _dailyTypes.clear();

    for (int i = 0; i < _durationDays; i++) {
      final date = _startDate.add(Duration(days: i));
      final key = _dateKey(date);

      _dailyMeals[key] = [
        _PlannedMeal(type: MealType.breakfast),
        _PlannedMeal(type: MealType.lunch),
        _PlannedMeal(type: MealType.dinner),
      ];

      _dailyTypes[key] = PlanDayType.regular;
    }
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _fatCtrl.dispose();
    _carbsCtrl.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════
  // CREATE PROGRAM
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _create() async {
    if (_creating) return;

    if (_kcal <= 0 || _protein <= 0 || _fat <= 0 || _carbs <= 0) {
      _info(
        'Цели не заполнены',
        'Все значения КБЖУ должны быть больше нуля.',
      );
      return;
    }

    setState(() => _creating = true);

    try {
      final Map<
          String,
          List<
              ({
              MealType type,
              String? templateId,
              double portions,
              double grams,
              List<String> excluded
              })>> dailyPlansMap = {};

      for (final date in _allDates) {
        final key = _dateKey(date);

        final mealsForDay = <
            ({
            MealType type,
            String? templateId,
            double portions,
            double grams,
            List<String> excluded
            })>[];

        for (final plannedMeal in _dailyMeals[key] ?? []) {
          if (plannedMeal.foods.isEmpty) {
            mealsForDay.add((
            type: plannedMeal.type,
            templateId: null,
            portions: 1.0,
            grams: 100.0,
            excluded: [],
            ));
          } else {
            for (final food in plannedMeal.foods) {
              mealsForDay.add((
              type: plannedMeal.type,
              templateId: food.isProduct ? 'PROD:${food.id}' : food.id,
              portions: food.portions,
              grams: food.grams,
              excluded: food.excludedIngredientIds.toList(),
              ));
            }
          }
        }

        dailyPlansMap[key] = mealsForDay;
      }

      await context.read<NutritionProvider>().createProgram(
        name: _nameCtrl.text.trim().isEmpty
            ? 'Моя программа'
            : _nameCtrl.text.trim(),
        startDate: _startDate,
        endDate: _startDate.add(Duration(days: _durationDays - 1)),
        targetCalories: _kcal,
        targetProtein: _protein,
        targetFat: _fat,
        targetCarbs: _carbs,
        dailyPlans: dailyPlansMap,
        backgroundImage: _backgroundImage,
      );

      if (!mounted) return;

      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _info(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _T.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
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

  // ═══════════════════════════════════════════════════════════════════
  // MEALS LOGIC
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _addFoodToMeal(String dateKey, int mealIndex) async {
    final provider = context.read<NutritionProvider>();

    final selected = await showModalBottomSheet<_SelectedFood>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EnhancedFoodPicker(provider: provider),
    );

    if (selected != null && mounted) {
      setState(() {
        _dailyMeals[dateKey]![mealIndex].foods.add(selected);
      });
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _addMealType() async {
    final currentMeals = _dailyMeals[_dateKey(_selectedDate)]!;

    final availableTypes = MealType.values
        .where((t) => !currentMeals.any((meal) => meal.type == t))
        .toList();

    if (availableTypes.isEmpty) {
      _info('Все приёмы добавлены', 'Для этого дня уже выбраны все типы приёмов пищи.');
      return;
    }

    final selectedType = await showModalBottomSheet<MealType>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MealTypePicker(types: availableTypes),
    );

    if (selectedType != null && mounted) {
      setState(() {
        _dailyMeals[_dateKey(_selectedDate)]!
            .add(_PlannedMeal(type: selectedType));
      });
      HapticFeedback.selectionClick();
    }
  }

  void _applyCurrentDayToAll() {
    final currentKey = _dateKey(_selectedDate);
    final currentDayMeals = _dailyMeals[currentKey]!;
    final currentDayType =
        _dailyTypes[currentKey] ?? PlanDayType.regular;

    setState(() {
      for (final date in _allDates) {
        final key = _dateKey(date);

        _dailyMeals[key] = currentDayMeals.map((meal) {
          return _PlannedMeal(
            type: meal.type,
            foods: meal.foods.map((food) {
              return _SelectedFood(
                isProduct: food.isProduct,
                id: food.id,
                name: food.name,
                baseCalories: food.baseCalories,
                portions: food.portions,
                grams: food.grams,
                excludedCaloriesPerPortion:
                food.excludedCaloriesPerPortion,
                excludedIngredientIds: Set.from(
                  food.excludedIngredientIds,
                ),
              );
            }).toList(),
          );
        }).toList();

        _dailyTypes[key] = currentDayType;
      }
    });

    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Расписание применено ко всем дням'),
        backgroundColor: _T.surface2,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  void _cycleDayType() {
    final key = _dateKey(_selectedDate);
    final current = _dailyTypes[key] ?? PlanDayType.regular;

    final next = current == PlanDayType.regular
        ? PlanDayType.cheat
        : current == PlanDayType.cheat
        ? PlanDayType.vacation
        : PlanDayType.regular;

    setState(() => _dailyTypes[key] = next);
    HapticFeedback.selectionClick();
  }

  // ═══════════════════════════════════════════════════════════════════
  // BACKGROUND
  // ═══════════════════════════════════════════════════════════════════

  void _showBackgroundPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BackgroundPicker(
        backgrounds: _presetBackgrounds,
        selected: _backgroundImage,
        onSelect: (path) {
          setState(() => _backgroundImage = path);
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // MAIN BUILD
  // ═══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final currentKey = _dateKey(_selectedDate);
    final currentMeals = _dailyMeals[currentKey] ?? [];
    final currentDayType =
        _dailyTypes[currentKey] ?? PlanDayType.regular;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _T.bg,
        body: Stack(
          children: [
            Positioned(
              top: -150,
              right: -120,
              child: IgnorePointer(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _T.lime.withOpacity(0.035),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 154),
                children: [
                  _topBar(),
                  const SizedBox(height: 28),
                  _hero(),
                  const SizedBox(height: 34),
                  _sectionHeader('01', 'IDENTITY', 'Название и период'),
                  const SizedBox(height: 15),
                  _namePeriodCard(),
                  const SizedBox(height: 36),
                  _sectionHeader('02', 'TARGETS', 'Цели на день'),
                  const SizedBox(height: 15),
                  _goalsCard(),
                  const SizedBox(height: 36),
                  _sectionHeader('03', 'SCHEDULE', 'Расписание'),
                  const SizedBox(height: 15),
                  if (_initialized)
                    Transform.translate(
                      offset: const Offset(-20, 0),
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width,
                        child: _scheduleCard(
                          currentKey,
                          currentMeals,
                          currentDayType,
                        ),
                      ),
                    )
                  else
                    const SizedBox(
                      height: 180,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _T.lime,
                        ),
                      ),
                    ),
                  const SizedBox(height: 28),
                  _footerNote(),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _createButton(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════════════

  Widget _topBar() {
    return Row(
      children: [
        _iconButton(
          Icons.arrow_back_rounded,
              () => Navigator.pop(context),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          decoration: _softInsetDecoration(accent: _T.lime, radius: 30),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: _T.lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'NUTRITION LAB',
                style: _mono(
                  color: _T.ink,
                  size: 9,
                  spacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _imagePickerButton(),
      ],
    );
  }

  Widget _imagePickerButton() {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _showBackgroundPicker();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _T.limeSoft,
            border: Border.all(color: _T.lime.withOpacity(0.55), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: _T.lime.withOpacity(0.22),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Icon(
            Icons.add_photo_alternate_rounded,
            size: 31,
            color: _T.limeDark,
          ),
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_T.surfaceHi, _T.surface],
            ),
            border: Border.all(color: _T.borderLight),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.34),
                blurRadius: 11,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.07),
                blurRadius: 1,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: Icon(icon, size: 19, color: _T.ink),
        ),
      ),
    );
  }

  Widget _hero() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: _T.lime,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                'CREATE MODE',
                style: _mono(
                  color: _T.ink,
                  size: 9,
                  spacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '01 / 03',
              style: _mono(size: 10),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Создай',
          style: _display(
            size: 48,
            weight: FontWeight.w700,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'свой',
              style: _display(
                size: 48,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'РАЦИОН.',
              style: _display(
                size: 43,
                weight: FontWeight.w800,
                color: _T.lime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Собери систему питания под свои цели.\nКаждый день — часть большого результата.',
          style: _body(
            size: 14,
            color: _T.muted,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          height: 1,
          color: _T.border,
        ),
      ],
    );
  }

  Widget _sectionHeader(String number, String tag, String title) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          number,
          style: _display(
            size: 30,
            weight: FontWeight.w700,
            color: _T.limeDark,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tag,
                style: _mono(
                  size: 7,
                  color: _T.muted,
                  spacing: 1.35,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: _display(size: 19),
              ),
            ],
          ),
        ),
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: _T.lime,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // NAME AND PERIOD
  // ═══════════════════════════════════════════════════════════════════

  Widget _namePeriodCard() {
    return Container(
      padding: EdgeInsets.zero,
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _microLabel('НАЗВАНИЕ ПРОГРАММЫ'),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            style: _display(size: 25),
            cursorColor: _T.lime,
            decoration: InputDecoration(
              hintText: 'Моя программа',
              hintStyle: _display(
                size: 25,
                color: _T.faint,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 22),
          Container(height: 1, color: _T.border),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _microLabel('DURATION'),
              ),
              Text(
                'ВЫБЕРИ ПЕРИОД',
                style: _mono(size: 9),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _periodBtn(7, '07', 'ДНЕЙ')),
              const SizedBox(width: 10),
              Expanded(child: _periodBtn(30, '30', 'ДНЕЙ')),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 17,
                color: _T.lime,
              ),
              const SizedBox(width: 9),
              Text(
                'Начало программы',
                style: _body(size: 12, color: _T.muted),
              ),
              const Spacer(),
              InkWell(
                onTap: _selectStartDate,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: _softInsetDecoration(accent: _T.lime, radius: 10),
                  child: Row(
                    children: [
                      Text(
                        '${_startDate.day.toString().padLeft(2, '0')}.${_startDate.month.toString().padLeft(2, '0')}.${_startDate.year}',
                        style: _mono(
                          color: _T.ink,
                          size: 11,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Icon(
                        Icons.edit_calendar_outlined,
                        size: 14,
                        color: _T.lime,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: _T.lime,
              onPrimary: _T.ink,
              surface: _T.surface,
              onSurface: _T.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected == null || !mounted) return;

    setState(() {
      _startDate = DateTime(
        selected.year,
        selected.month,
        selected.day,
      );
      _selectedDate = _startDate;
      _initDailyMeals();
    });

    HapticFeedback.selectionClick();
  }

  Widget _periodBtn(int days, String number, String label) {
    final selected = _durationDays == days;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _durationDays = days;
          _selectedDate = _startDate;
          _initDailyMeals();
        });
      },
      child: AnimatedScale(
        scale: selected ? 1 : 0.985,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: selected
                ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_T.lime, _T.lime],
            )
                : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_T.surfaceHi, _T.surface2],
            ),
            border: Border.all(
              color: selected ? _T.lime : _T.borderLight,
              width: selected ? 1.2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.28),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
              if (selected)
                BoxShadow(
                  color: _T.lime.withOpacity(0.20),
                  blurRadius: 18,
                  spreadRadius: -5,
                ),
              BoxShadow(
                color: Colors.white.withOpacity(selected ? 0.18 : 0.07),
                blurRadius: 1,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(
                number,
                style: _display(
                  size: 31,
                  weight: FontWeight.w800,
                  color: selected ? _T.ink : _T.ink,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: _mono(
                      size: 10,
                      color: selected ? _T.ink : _T.muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    selected ? 'SELECTED' : 'CHOOSE',
                    style: _mono(
                      size: 8,
                      color: selected ? _T.ink.withOpacity(0.62) : _T.faint,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 19,
                color: selected ? _T.ink : _T.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // NUTRITION TARGETS
  // ═══════════════════════════════════════════════════════════════════

  Widget _goalsCard() {
    final caloriesFromMacros = _protein * 4 + _carbs * 4 + _fat * 9;
    final difference = _kcal - caloriesFromMacros;

    return Container(
      padding: EdgeInsets.zero,
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _microLabel('DAILY ENERGY TARGET')),
              Text(
                'KCAL / DAY',
                style: _mono(size: 9),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _kcalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  cursorColor: _T.lime,
                  style: _display(
                    size: 55,
                    weight: FontWeight.w800,
                    color: _T.lime,
                  ),
                  decoration: InputDecoration(
                    hintText: '2000',
                    hintStyle: _display(
                      size: 55,
                      color: _T.faint,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Text(
                  'KCAL',
                  style: _mono(
                    size: 12,
                    color: _T.lime,
                    spacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _energyVisual(),
          const SizedBox(height: 22),
          Container(height: 1, color: _T.border),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _microLabel('БАЛАНС БЕЛКОВ, ЖИРОВ И УГЛЕВОДОВ')),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _macroInput(
                  'БЕЛКИ',
                  'Б',
                  _proteinCtrl,
                  'г',
                  _T.lime,
                  4,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _macroInput(
                  'ЖИРЫ',
                  'Ж',
                  _fatCtrl,
                  'г',
                  _T.orange,
                  9,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _macroInput(
                  'УГЛЕВОДЫ',
                  'У',
                  _carbsCtrl,
                  'г',
                  _T.blue,
                  4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          _macroBalance(caloriesFromMacros, difference),
          const SizedBox(height: 17),
          InkWell(
            onTap: _loadProfileGoals,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: _T.limeSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _T.lime.withOpacity(0.18),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: _T.lime,
                    size: 17,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Загрузить цели из моего профиля',
                      style: _body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: _T.lime,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: _T.lime,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _energyVisual() {
    final total = _kcal > 0 ? _kcal : 1;
    final p = (_protein * 4 / total).clamp(0.0, 1.0);
    final f = (_fat * 9 / total).clamp(0.0, 1.0);
    final c = (_carbs * 4 / total).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        height: 9,
        child: Row(
          children: [
            Expanded(
              flex: math.max(1, (p * 1000).round()),
              child: Container(color: _T.lime),
            ),
            Expanded(
              flex: math.max(1, (f * 1000).round()),
              child: Container(color: _T.orange),
            ),
            Expanded(
              flex: math.max(1, (c * 1000).round()),
              child: Container(color: _T.blue),
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroInput(
      String label,
      String letter,
      TextEditingController controller,
      String unit,
      Color color,
      int kcalFactor,
      ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 13, 10, 12),
      decoration: _softInsetDecoration(accent: color, radius: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color.withOpacity(0.28), color.withOpacity(0.10)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withOpacity(0.34)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.22),
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  letter,
                  style: _display(
                    size: 13,
                    color: color,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _mono(size: 8, color: _T.muted, spacing: 0.35),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  cursorColor: color,
                  style: _display(size: 27, color: color, weight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: _display(size: 27, color: _T.faint),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(unit, style: _mono(size: 9, color: _T.muted)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${((double.tryParse(controller.text) ?? 0) * kcalFactor).round()} KCAL',
            style: _mono(size: 8, color: _T.faint, spacing: 0.5),
          ),
        ],
      ),
    );
  }

  Widget _macroBalance(double macroCalories, double difference) {
    final valid = _kcal > 0 && macroCalories > 0;
    final balanced = difference.abs() <= 50;
    final accent = !valid ? _T.blue : (balanced ? _T.mint : _T.orange);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _softInsetDecoration(accent: accent, radius: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.13),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: accent.withOpacity(0.24)),
            ),
            child: Icon(
              valid
                  ? (balanced ? Icons.check_rounded : Icons.info_outline_rounded)
                  : Icons.analytics_outlined,
              size: 17,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              valid
                  ? (balanced
                  ? 'Калорийность макросов сбалансирована'
                  : 'Разница между целью и макросами')
                  : 'Заполни значения для расчёта баланса',
              style: _body(size: 11, color: _T.muted),
            ),
          ),
          if (valid)
            Text(
              '${difference > 0 ? '+' : ''}${difference.round()}',
              style: _mono(size: 12, color: accent),
            ),
        ],
      ),
    );
  }

  void _loadProfileGoals() {
    final profile = context.read<NutritionProvider>().userProfile;
    final goals = context.read<NutritionProvider>().defaultGoals;

    setState(() {
      if (profile != null) {
        _kcalCtrl.text = profile.targetCalories.round().toString();
        _proteinCtrl.text =
            profile.recommendedProtein.round().toString();
        _fatCtrl.text = profile.recommendedFat.round().toString();
        _carbsCtrl.text = profile.recommendedCarbs.round().toString();
      } else if (goals != null) {
        _kcalCtrl.text = goals.calories.round().toString();
        _proteinCtrl.text = goals.protein.round().toString();
        _fatCtrl.text = goals.fat.round().toString();
        _carbsCtrl.text = goals.carbs.round().toString();
      }
    });

    HapticFeedback.selectionClick();
  }

  // ═══════════════════════════════════════════════════════════════════
  // SCHEDULE
  // ═══════════════════════════════════════════════════════════════════

  Widget _scheduleCard(
      String currentKey,
      List<_PlannedMeal> currentMeals,
      PlanDayType dayType,
      ) {
    final totalFoods =
    currentMeals.fold<int>(0, (sum, meal) => sum + meal.foods.length);

    return Container(
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 13),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _microLabel('YOUR CALENDAR'),
                      const SizedBox(height: 5),
                      Text(
                        'План по дням',
                        style: _display(size: 21),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _T.limeSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$_durationDays DAYS',
                    style: _mono(
                      color: _T.lime,
                      size: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _datePicker(),
          Container(height: 1, color: _T.border),
          Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fmt(_selectedDate),
                            style: _display(size: 19),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${currentMeals.length} приёмов · $totalFoods продуктов',
                            style: _body(
                              size: 11,
                              color: _T.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _applyAllButton(),
                  ],
                ),
                const SizedBox(height: 20),
                if (currentMeals.isEmpty)
                  _emptyMeals()
                else
                  ...List.generate(
                    currentMeals.length,
                        (index) => _mealCard(
                      currentKey,
                      currentMeals,
                      index,
                    ),
                  ),
                const SizedBox(height: 4),
                _addMealButton(),
                const SizedBox(height: 17),
                _dayTypeButton(dayType),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _datePicker() {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: _allDates.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (_, index) {
          final date = _allDates[index];
          final selected = _sameDay(date, _selectedDate);
          final type = _dailyTypes[_dateKey(date)] ?? PlanDayType.regular;
          final foods = (_dailyMeals[_dateKey(date)] ?? [])
              .fold<int>(0, (sum, meal) => sum + meal.foods.length);
          final accent = type == PlanDayType.regular ? _T.lime : _T.orange;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedDate = date);
            },
            child: AnimatedScale(
              scale: selected ? 1 : 0.975,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: selected
                      ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_T.lime, _T.lime],
                  )
                      : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_T.surfaceHi, _T.surface2],
                  ),
                  border: Border.all(
                    color: selected ? _T.lime : _T.borderLight,
                    width: selected ? 1.25 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.29),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                    if (selected)
                      BoxShadow(
                        color: _T.lime.withOpacity(0.20),
                        blurRadius: 17,
                        spreadRadius: -5,
                      ),
                    BoxShadow(
                      color: Colors.white.withOpacity(selected ? 0.16 : 0.06),
                      blurRadius: 1,
                      offset: const Offset(0, -1),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _weekShort(date.weekday),
                            style: _mono(
                              size: 8,
                              color: selected ? _T.ink : _T.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${date.day}',
                            style: _display(
                              size: 24,
                              color: selected ? _T.ink : _T.ink,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _monthRuShort(date.month),
                            style: _mono(
                              size: 8,
                              color: selected ? _T.ink.withOpacity(0.65) : _T.faint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (foods > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: selected ? _T.ink : _T.lime,
                            shape: BoxShape.circle,
                            boxShadow: selected
                                ? const []
                                : [BoxShadow(color: _T.lime.withOpacity(0.5), blurRadius: 5)],
                          ),
                        ),
                      ),
                    if (type != PlanDayType.regular)
                      Positioned(
                        bottom: 3,
                        right: 5,
                        child: Text(type.emoji, style: const TextStyle(fontSize: 9)),
                      ),
                    if (!selected && type != PlanDayType.regular)
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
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

  Widget _applyAllButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _applyCurrentDayToAll,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: _softInsetDecoration(accent: _T.lime, radius: 12),
          child: Row(
            children: [
              const Icon(Icons.copy_all_rounded, size: 14, color: _T.lime),
              const SizedBox(width: 6),
              Text(
                'На все дни',
                style: _body(size: 10, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mealCard(
      String key,
      List<_PlannedMeal> all,
      int mealIndex,
      ) {
    final meal = all[mealIndex];
    final totalCalories = meal.foods.fold<double>(
      0,
          (sum, food) => sum + food.totalCalories,
    );
    final accent = _mealColor(meal.type);
    final count = meal.foods.length;
    final countLabel = count == 1 ? '1 ПРОДУКТ' : '$count ПРОДУКТОВ';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: _softSurfaceDecoration(
        accent: accent,
        radius: 22,
        tint: 0.15,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 18,
              right: 18,
              child: Container(
                height: 1,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 15, 13, 13),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(17),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.alphaBlend(accent.withOpacity(0.36), _T.surfaceHi),
                              Color.alphaBlend(accent.withOpacity(0.14), _T.surface2),
                            ],
                          ),
                          border: Border.all(color: accent.withOpacity(0.52), width: 1.1),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.38),
                              blurRadius: 9,
                              offset: const Offset(0, 5),
                            ),
                            BoxShadow(
                              color: accent.withOpacity(0.17),
                              blurRadius: 15,
                              spreadRadius: -4,
                            ),
                            BoxShadow(
                              color: Colors.white.withOpacity(0.10),
                              blurRadius: 1,
                              offset: const Offset(0, -1),
                            ),
                          ],
                        ),
                        child: Text(meal.type.emoji, style: const TextStyle(fontSize: 26)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meal.type.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _display(
                                size: 18,
                                weight: FontWeight.w800,
                                color: _T.ink,
                                spacing: -0.65,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              count == 0 ? 'ПОКА НЕТ БЛЮД' : countLabel,
                              style: _mono(size: 8, color: _T.muted, spacing: 0.55),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        constraints: const BoxConstraints(minWidth: 62),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.alphaBlend(accent.withOpacity(0.16), _T.surfaceHi),
                              _T.surface2,
                            ],
                          ),
                          border: Border.all(color: accent.withOpacity(0.32)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.27),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                            BoxShadow(
                              color: Colors.white.withOpacity(0.07),
                              blurRadius: 1,
                              offset: const Offset(0, -1),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              totalCalories.round().toString(),
                              maxLines: 1,
                              style: _display(size: 15, weight: FontWeight.w800, color: accent),
                            ),
                            const SizedBox(height: 1),
                            Text('ККАЛ', style: _mono(size: 7, color: _T.muted, spacing: 0.65)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => all.removeAt(mealIndex));
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 36,
                            height: 42,
                            decoration: _softInsetDecoration(radius: 12),
                            child: const Icon(Icons.close_rounded, size: 17, color: _T.muted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (meal.foods.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 9),
                    child: Column(
                      children: List.generate(
                        meal.foods.length,
                            (index) {
                          final food = meal.foods[index];
                          return _foodRow(
                            food,
                            onRemove: () {
                              HapticFeedback.selectionClick();
                              setState(() => meal.foods.removeAt(index));
                            },
                          );
                        },
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
                      decoration: _softInsetDecoration(accent: accent, radius: 14),
                      child: Row(
                        children: [
                          Icon(Icons.restaurant_menu_rounded, color: accent, size: 17),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Добавь блюдо или продукт в этот приём',
                              style: _body(size: 11, color: _T.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: _addFoodButton(key, mealIndex, meal.foods.isNotEmpty),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _mealColor(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return _T.orange;
      case MealType.lunch:
        return _T.lime;
      case MealType.dinner:
        return _T.blue;
      default:
        return _T.purple;
    }
  }

  Widget _foodRow(
      _SelectedFood food, {
        required VoidCallback onRemove,
      }) {
    final accent = food.isProduct ? _T.lime : _T.blue;
    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.fromLTRB(11, 10, 8, 10),
      decoration: _softInsetDecoration(accent: accent, radius: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent.withOpacity(0.24), accent.withOpacity(0.08)],
              ),
              border: Border.all(color: accent.withOpacity(0.25)),
            ),
            child: Icon(
              food.isProduct ? Icons.eco_rounded : Icons.restaurant_rounded,
              size: 17,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _body(size: 12, weight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  food.isProduct
                      ? '${food.grams.toStringAsFixed(food.grams % 1 == 0 ? 0 : 1)} г'
                      : '${food.portions.toStringAsFixed(food.portions % 1 == 0 ? 0 : 1)} порц.',
                  style: _mono(size: 9, color: _T.muted, spacing: 0.4),
                ),
                if (food.excludedIngredientIds.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Исключено: ${food.excludedIngredientIds.length}',
                      style: _body(size: 9, color: _T.pink),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${food.totalCalories.round()}',
                style: _display(size: 15, weight: FontWeight.w800, color: accent),
              ),
              Text('ККАЛ', style: _mono(size: 7, color: _T.muted, spacing: 0.5)),
            ],
          ),
          const SizedBox(width: 5),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(9),
              child: SizedBox(
                width: 34,
                height: 36,
                child: Icon(Icons.remove_circle_outline_rounded, size: 17, color: _T.faint),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addFoodButton(
      String key,
      int mealIndex,
      bool hasFoods,
      ) {
    return _SoftPressable(
      onTap: () => _addFoodToMeal(key, mealIndex),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(_T.lime.withOpacity(0.20), _T.surfaceHi),
              Color.alphaBlend(_T.mint.withOpacity(0.08), _T.surface2),
            ],
          ),
          border: Border.all(color: _T.lime.withOpacity(0.34)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: _T.lime.withOpacity(0.08),
              blurRadius: 15,
              spreadRadius: -6,
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.07),
              blurRadius: 1,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, color: _T.lime, size: 18),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                hasFoods ? 'ДОБАВИТЬ ЕЩЁ' : 'ДОБАВИТЬ ПРОДУКТ ИЛИ РЕЦЕПТ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _mono(size: 9, color: _T.lime, spacing: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyMeals() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _softSurfaceDecoration(accent: _T.lime, radius: 19, tint: 0.08, glow: false),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: _softInsetDecoration(accent: _T.lime, radius: 18),
            child: const Icon(Icons.restaurant_menu_rounded, color: _T.lime, size: 27),
          ),
          const SizedBox(height: 13),
          Text('Пока нет приёмов пищи', style: _display(size: 17, weight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(
            'Добавь первый приём и наполни его продуктами',
            textAlign: TextAlign.center,
            style: _body(size: 11, color: _T.muted),
          ),
        ],
      ),
    );
  }

  Widget _addMealButton() {
    return _SoftPressable(
      onTap: _addMealType,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(_T.lime.withOpacity(0.12), _T.surface3),
              _T.surface2,
            ],
          ),
          border: Border.all(color: _T.lime.withOpacity(0.28)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.22), blurRadius: 9, offset: const Offset(0, 4)),
            BoxShadow(color: Colors.white.withOpacity(0.05), blurRadius: 1, offset: const Offset(0, -1)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_T.lime, _T.limeDark]),
                borderRadius: BorderRadius.circular(9),
                boxShadow: [BoxShadow(color: _T.lime.withOpacity(0.17), blurRadius: 9)],
              ),
              child: const Icon(Icons.add_rounded, size: 18, color: _T.bg),
            ),
            const SizedBox(width: 10),
            Text('Добавить приём пищи', style: _body(size: 12, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _dayTypeButton(PlanDayType type) {
    final regular = type == PlanDayType.regular;
    final accent = regular ? _T.lime : _T.orange;

    return _SoftPressable(
      onTap: _cycleDayType,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _softSurfaceDecoration(accent: accent, radius: 16, tint: 0.09, glow: false),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: _softInsetDecoration(accent: accent, radius: 13),
              child: Text(type.emoji, style: const TextStyle(fontSize: 21)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DAY TYPE', style: _mono(size: 8, color: _T.muted)),
                  const SizedBox(height: 4),
                  Text(type.label, style: _body(size: 13, weight: FontWeight.w700)),
                ],
              ),
            ),
            Text('ИЗМЕНИТЬ', style: _mono(size: 8, color: accent)),
            const SizedBox(width: 6),
            Icon(Icons.swap_horiz_rounded, color: accent, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _footerNote() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.tips_and_updates_outlined,
          color: _T.lime,
          size: 17,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Ты можешь менять продукты, порции и тип каждого дня. Чтобы повторить расписание, используй кнопку «На все дни».',
            style: _body(
              size: 11,
              color: _T.muted,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // CREATE BUTTON
  // ═══════════════════════════════════════════════════════════════════

  Widget _createButton() {
    return _SoftPressable(
      onTap: _creating ? () {} : _create,
      pressedScale: 0.975,
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_T.lime, _T.lime],
          ),
          border: Border.all(color: Colors.white.withOpacity(0.18)),
          boxShadow: [
            BoxShadow(
              color: _T.lime.withOpacity(0.22),
              blurRadius: 27,
              spreadRadius: -5,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.30),
              blurRadius: 13,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.26),
              blurRadius: 1,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 1,
              left: 20,
              right: 20,
              child: Container(height: 1, color: Colors.white.withOpacity(0.24)),
            ),
            Center(
              child: _creating
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: _T.bg),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'СОЗДАТЬ ПРОГРАММУ',
                    style: _display(
                      size: 14,
                      weight: FontWeight.w800,
                      color: _T.ink,
                      spacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.arrow_forward_rounded, color: _T.ink, size: 20),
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

  BoxDecoration _panelDecoration() {
    return _softSurfaceDecoration(
      accent: _T.lime,
      radius: 21,
      tint: 0.075,
      glow: false,
    );
  }

  Widget _microLabel(String text) {
    return Text(
      text,
      style: _mono(
        size: 9,
        color: _T.muted,
        spacing: 1.5,
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _weekShort(int weekday) =>
      const ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'][weekday - 1];

  String _monthRuShort(int month) => const [
    'ЯНВ',
    'ФЕВ',
    'МАР',
    'АПР',
    'МАЙ',
    'ИЮН',
    'ИЮЛ',
    'АВГ',
    'СЕН',
    'ОКТ',
    'НОЯ',
    'ДЕК',
  ][month - 1];

  String _fmt(DateTime date) {
    const months = [
      'января',
      'февраля',
      'марта',
      'апреля',
      'мая',
      'июня',
      'июля',
      'августа',
      'сентября',
      'октября',
      'ноября',
      'декабря',
    ];

    const weekdays = [
      'Понедельник',
      'Вторник',
      'Среда',
      'Четверг',
      'Пятница',
      'Суббота',
      'Воскресенье',
    ];

    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }
}

class _SoftPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _SoftPressable({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.965,
  });

  @override
  State<_SoftPressable> createState() => _SoftPressableState();
}

class _SoftPressableState extends State<_SoftPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FOOD PICKER
// ═══════════════════════════════════════════════════════════════════════

class _EnhancedFoodPicker extends StatefulWidget {
  final NutritionProvider provider;

  const _EnhancedFoodPicker({
    required this.provider,
  });

  @override
  State<_EnhancedFoodPicker> createState() => _EnhancedFoodPickerState();
}

class _EnhancedFoodPickerState extends State<_EnhancedFoodPicker> {
  final _searchCtrl = TextEditingController();
  final _gramsCtrl = TextEditingController(text: '100');

  String _query = '';
  _SelectedFood? _configuringFood;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _gramsCtrl.dispose();
    super.dispose();
  }

  void _startConfiguring(_SelectedFood food) {
    _gramsCtrl.text = food.grams.toStringAsFixed(
      food.grams % 1 == 0 ? 0 : 1,
    );

    setState(() => _configuringFood = food);
    HapticFeedback.selectionClick();
  }

  void _confirmSelection() {
    if (_configuringFood != null) {
      Navigator.pop(context, _configuringFood);
    }
  }

  double _itemKcal(dynamic item) {
    final name = (item.name as String).trim().toLowerCase();
    final grams = (item.grams as num).toDouble();

    final product = widget.provider.products
        .where((p) => p.name.trim().toLowerCase() == name)
        .firstOrNull;

    if (product == null) return 0;

    return product.calories * grams / 100;
  }

  double _excludedCaloriesFor(_SelectedFood food) {
    if (food.isProduct || food.excludedIngredientIds.isEmpty) {
      return 0;
    }

    final template = widget.provider.templates
        .where((t) => t.id == food.id)
        .firstOrNull;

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
    final templates = widget.provider.templates.where((t) {
      return _query.isEmpty ||
          t.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    final products = widget.provider.products.where((p) {
      return _query.isEmpty ||
          p.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.93,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_T.bgTop, _T.bg],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        border: Border.all(color: _T.borderLight.withOpacity(0.65)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: _T.faint,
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
                          _configuringFood == null
                              ? 'FOOD DATABASE'
                              : 'FOOD SETTINGS',
                          style: _mono(
                            color: _T.lime,
                            size: 9,
                            spacing: 1.7,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _configuringFood == null
                              ? 'Выбери еду'
                              : 'Настрой порцию',
                          style: _display(size: 27),
                        ),
                      ],
                    ),
                  ),
                  if (_configuringFood != null)
                    _PickerTextButton(
                      label: 'НАЗАД',
                      onTap: () {
                        setState(() => _configuringFood = null);
                      },
                    )
                  else
                    _PickerCloseButton(
                      onTap: () => Navigator.pop(context),
                    ),
                ],
              ),
            ),
            if (_configuringFood == null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: _T.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: _T.border),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (value) => setState(() => _query = value),
                    style: _body(size: 14),
                    cursorColor: _T.lime,
                    decoration: InputDecoration(
                      hintText: 'Поиск продукта или рецепта...',
                      hintStyle: _body(
                        size: 12,
                        color: _T.muted,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _T.lime,
                        size: 20,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 17),
            Expanded(
              child: _configuringFood != null
                  ? _buildConfigPanel()
                  : _buildFoodList(templates, products),
            ),
            if (_configuringFood != null)
              _configFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodList(
      List<dynamic> templates,
      List<dynamic> products,
      ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      children: [
        if (templates.isNotEmpty) ...[
          _categoryHeader(
            'РЕЦЕПТЫ',
            templates.length,
            _T.blue,
          ),
          const SizedBox(height: 10),
          ...templates.map(
                (template) => _FoodItemTile(
              emoji: '🍱',
              name: template.name,
              subtitle:
              '${template.caloriesPerPortion.round()} ккал / порция',
              category: 'РЕЦЕПТ',
              categoryColor: _T.blue,
              onTap: () => _startConfiguring(
                _SelectedFood(
                  isProduct: false,
                  id: template.id,
                  name: template.name,
                  baseCalories: template.caloriesPerPortion,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (products.isNotEmpty) ...[
          _categoryHeader(
            'ПРОДУКТЫ',
            products.length,
            _T.lime,
          ),
          const SizedBox(height: 10),
          ...products.map(
                (product) => _FoodItemTile(
              emoji: product.categoryEmoji ?? '🍎',
              name: product.name,
              subtitle: '${product.calories.round()} ккал / 100 г',
              category: 'ПРОДУКТ',
              categoryColor: _T.lime,
              onTap: () => _startConfiguring(
                _SelectedFood(
                  isProduct: true,
                  id: product.id,
                  name: product.name,
                  baseCalories: product.calories,
                ),
              ),
            ),
          ),
        ],
        if (templates.isEmpty && products.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Column(
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  color: _T.faint,
                  size: 42,
                ),
                const SizedBox(height: 15),
                Text(
                  'Ничего не найдено',
                  style: _display(size: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  'Попробуй изменить поисковый запрос',
                  style: _body(
                    size: 12,
                    color: _T.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _categoryHeader(
      String title,
      int count,
      Color color,
      ) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: _mono(
            size: 10,
            color: _T.ink,
            spacing: 1.4,
          ),
        ),
        const Spacer(),
        Text(
          '$count ITEMS',
          style: _mono(size: 8),
        ),
      ],
    );
  }

  Widget _buildConfigPanel() {
    final food = _configuringFood!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _T.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _T.border),
          ),
          child: Row(
            children: [
              Container(
                width: 57,
                height: 57,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _T.surface3,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  food.isProduct ? '🍎' : '🍱',
                  style: const TextStyle(fontSize: 28),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      style: _display(size: 18),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      food.isProduct ? 'PRODUCT' : 'RECIPE',
                      style: _mono(
                        size: 9,
                        color: _T.lime,
                      ),
                    ),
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
                  setState(() {
                    _configuringFood =
                        food.copyWith(grams: grams.toDouble());
                  });
                  HapticFeedback.selectionClick();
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
                label: '${portion}×',
                selected: food.portions == portion,
                onTap: () {
                  setState(() {
                    _configuringFood =
                        food.copyWith(portions: portion);
                  });
                  HapticFeedback.selectionClick();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 25),
          _configSectionTitle('INGREDIENTS', 'Состав рецепта'),
          const SizedBox(height: 6),
          Text(
            'Нажимай на ингредиенты, чтобы исключать их из рецепта.',
            style: _body(
              size: 11,
              color: _T.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 13),
          ..._buildIngredientList(food),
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
        Text(
          tag,
          style: _mono(
            size: 9,
            color: _T.lime,
            spacing: 1.5,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: _display(size: 19),
        ),
      ],
    );
  }

  Widget _weightInput(_SelectedFood food) {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 10, 17, 10),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _T.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _gramsCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              cursorColor: _T.lime,
              style: _display(
                size: 34,
                color: _T.lime,
              ),
              decoration: InputDecoration(
                hintText: '100',
                hintStyle: _display(
                  size: 34,
                  color: _T.faint,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                final grams = double.tryParse(value) ?? 0;
                if (grams >= 0) {
                  setState(() {
                    _configuringFood = food.copyWith(grams: grams);
                  });
                }
              },
            ),
          ),
          Text(
            'GRAMS',
            style: _mono(
              size: 11,
              color: _T.lime,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildIngredientList(_SelectedFood food) {
    final template = widget.provider.templates
        .where((t) => t.id == food.id)
        .firstOrNull;

    if (template == null) {
      return [
        Text(
          'Данные рецепта не найдены',
          style: _body(color: _T.muted),
        ),
      ];
    }

    return template.items.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;

      final id = 'idx_$index';
      final excluded = food.excludedIngredientIds.contains(id);

      final scaledGrams = item.grams * food.portions;
      final kcal = _itemKcal(item) * food.portions;

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();

            final excludedIds =
            Set<String>.from(food.excludedIngredientIds);

            if (excluded) {
              excludedIds.remove(id);
            } else {
              excludedIds.add(id);
            }

            final updated = food.copyWith(
              excludedIngredientIds: excludedIds,
            );

            setState(() {
              _configuringFood = updated.copyWith(
                excludedCaloriesPerPortion:
                _excludedCaloriesFor(updated),
              );
            });
          },
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: excluded ? _T.surface : _T.surface2,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: excluded
                    ? _T.pink.withOpacity(0.35)
                    : _T.border,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: excluded ? _T.pink : _T.lime,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    excluded
                        ? Icons.remove_rounded
                        : Icons.check_rounded,
                    size: 14,
                    color: _T.ink,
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
                          color: excluded ? _T.muted : _T.ink,
                        ).copyWith(
                          decoration: excluded
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${scaledGrams.round()} г · ${kcal.round()} ккал',
                        style: _mono(
                          size: 9,
                          color: _T.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  excluded ? 'OFF' : 'ON',
                  style: _mono(
                    size: 9,
                    color: excluded ? _T.pink : _T.lime,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _nutritionPreview(_SelectedFood food) {
    final calories = food.totalCalories;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _softSurfaceDecoration(accent: _T.lime, radius: 17, tint: 0.16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('NUTRITION PREVIEW', style: _mono(size: 9, color: _T.lime, spacing: 1.4)),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${calories.round()}',
                style: _display(size: 43, color: _T.lime, weight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('KCAL', style: _mono(size: 10, color: _T.lime)),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: _softInsetDecoration(radius: 13),
            child: Row(
              children: [
                _macroPreview('Б', (calories * 0.3 / 4).round(), _T.lime),
                _macroPreview('Ж', (calories * 0.3 / 9).round(), _T.orange),
                _macroPreview('У', (calories * 0.4 / 4).round(), _T.blue),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroPreview(String label, int value, Color color) {
    return Expanded(
      child: Row(
        children: [
          Text(
            label,
            style: _display(
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${value}г',
            style: _mono(
              size: 10,
              color: _T.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _configFooter() {
    final food = _configuringFood!;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_T.surface2, _T.surface],
        ),
        border: Border(top: BorderSide(color: _T.borderLight.withOpacity(0.8))),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.28), blurRadius: 16, offset: const Offset(0, -5)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 55,
          child: _ActionButton(
            label: 'ДОБАВИТЬ · ${food.totalCalories.round()} ККАЛ',
            onTap: _confirmSelection,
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
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: _softSurfaceDecoration(
              accent: categoryColor,
              radius: 16,
              tint: 0.065,
              glow: false,
            ),
            child: Row(
              children: [
                Container(
                  width: 47,
                  height: 47,
                  alignment: Alignment.center,
                  decoration: _softInsetDecoration(accent: categoryColor, radius: 13),
                  child: Text(emoji, style: const TextStyle(fontSize: 23)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _body(size: 13, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(subtitle, style: _mono(size: 9, color: _T.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: _softInsetDecoration(accent: categoryColor, radius: 8),
                  child: Text(
                    category,
                    style: _mono(size: 8, color: categoryColor, spacing: 0.3),
                  ),
                ),
                const SizedBox(width: 5),
                Icon(Icons.add_rounded, size: 19, color: categoryColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// MEAL TYPE PICKER
// ═══════════════════════════════════════════════════════════════════════

class _MealTypePicker extends StatelessWidget {
  final List<MealType> types;

  const _MealTypePicker({required this.types});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(21, 14, 21, 30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_T.bgTop, _T.bg],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        border: Border.all(color: _T.borderLight.withOpacity(0.7)),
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
                height: 4,
                decoration: BoxDecoration(color: _T.faint, borderRadius: BorderRadius.circular(5)),
              ),
            ),
            const SizedBox(height: 23),
            Text('MEAL TYPES', style: _mono(color: _T.lime, size: 9, spacing: 1.6)),
            const SizedBox(height: 8),
            Text('Добавить приём', style: _display(size: 26)),
            const SizedBox(height: 19),
            ...types.map((type) {
              final accent = _mealAccent(type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, type);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: _softSurfaceDecoration(
                        accent: accent,
                        radius: 16,
                        tint: 0.09,
                        glow: false,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: _softInsetDecoration(accent: accent, radius: 14),
                            child: Text(type.emoji, style: const TextStyle(fontSize: 23)),
                          ),
                          const SizedBox(width: 13),
                          Expanded(child: Text(type.displayName, style: _display(size: 16, weight: FontWeight.w800))),
                          Icon(Icons.arrow_forward_rounded, color: accent, size: 19),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// BACKGROUND PICKER
// ═══════════════════════════════════════════════════════════════════════

class _BackgroundPicker extends StatelessWidget {
  final List<String> backgrounds;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _BackgroundPicker({
    required this.backgrounds,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_T.bgTop, _T.bg],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        border: Border.all(color: _T.borderLight.withOpacity(0.65)),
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
                height: 4,
                decoration: BoxDecoration(
                  color: _T.faint,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(height: 23),
            Text(
              'VISUAL IDENTITY',
              style: _mono(
                size: 9,
                color: _T.lime,
                spacing: 1.6,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Обложка программы',
              style: _display(size: 25),
            ),
            const SizedBox(height: 7),
            Text(
              'Выбери атмосферу своего плана',
              style: _body(
                size: 12,
                color: _T.muted,
              ),
            ),
            const SizedBox(height: 19),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 1.55,
              children: [
                _backgroundTile(
                  context,
                  null,
                  'БЕЗ ОБЛОЖКИ',
                ),
                ...backgrounds.map(
                      (path) => _backgroundTile(
                    context,
                    path,
                    'NATURE',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _backgroundTile(
      BuildContext context,
      String? path,
      String label,
      ) {
    final isSelected = selected == path;

    return GestureDetector(
      onTap: () {
        onSelect(path);
        Navigator.pop(context);
      },
      child: Container(
        decoration: BoxDecoration(
          color: _T.surface2,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: isSelected ? _T.lime : _T.border,
            width: isSelected ? 2 : 1,
          ),
          image: path != null
              ? DecorationImage(
            image: AssetImage(path),
            fit: BoxFit.cover,
          )
              : null,
        ),
        child: Stack(
          children: [
            if (path != null)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.75),
                      ],
                    ),
                  ),
                ),
              ),
            Center(
              child: path == null
                  ? const Icon(
                Icons.block_rounded,
                color: _T.muted,
                size: 25,
              )
                  : null,
            ),
            Positioned(
              left: 10,
              bottom: 9,
              child: Text(
                label,
                style: _mono(
                  size: 9,
                  color: path == null ? _T.muted : Colors.white,
                ),
              ),
            ),
            if (isSelected)
              const Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  Icons.check_circle_rounded,
                  color: _T.lime,
                  size: 19,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// SHARED COMPONENTS
// ═══════════════════════════════════════════════════════════════════════

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_T.lime, _T.lime],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.18)),
            boxShadow: [
              BoxShadow(color: _T.lime.withOpacity(0.18), blurRadius: 20, spreadRadius: -5, offset: const Offset(0, 6)),
              BoxShadow(color: Colors.black.withOpacity(0.24), blurRadius: 9, offset: const Offset(0, 4)),
              BoxShadow(color: Colors.white.withOpacity(0.22), blurRadius: 1, offset: const Offset(0, -1)),
            ],
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _display(size: 13, color: _T.ink, weight: FontWeight.w800, spacing: 0.3),
                  ),
                ),
                const SizedBox(width: 9),
                const Icon(Icons.arrow_forward_rounded, size: 18, color: _T.bg),
              ],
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

  const _PickerTextButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: _mono(
          color: _T.lime,
          size: 10,
        ),
      ),
    );
  }
}

class _PickerCloseButton extends StatelessWidget {
  final VoidCallback onTap;

  const _PickerCloseButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _T.surface2,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.close_rounded,
            size: 19,
            color: _T.ink,
          ),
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
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: selected ? _T.lime : _T.surface2,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? _T.lime : _T.border,
          ),
        ),
        child: Text(
          label,
          style: _body(
            size: 12,
            weight: FontWeight.w700,
            color: selected ? _T.ink : _T.ink,
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/features/nutrition/providers/nutrition_provider.dart';
import 'package:zal_life/theme/zal_theme.dart';

class NutritionHomeWidget extends StatelessWidget {
  final NutritionProvider provider;
  final VoidCallback onOpen;

  const NutritionHomeWidget({
    super.key,
    required this.provider,
    required this.onOpen,
  });

  // Фон зависит от темы: тёмная — eda11, светлая — eda15.
  static const String _backgroundDarkAsset = 'assets/images/eda11.jpg';
  static const String _backgroundLightAsset = 'assets/images/eda13.jpg';

  // REDLINE — FOOD EDITION.
  // Палитра двойная: тёмная тема — светлый текст по затемнённому фото,
  // светлая тема — глубокий тёплый текст прямо по фото (без затемнения),
  // с мягким светлым ореолом у крупных цифр для читаемости.
  bool get _dark => Zal.isDark;

  Color get _white =>
      _dark ? const Color(0xFFFFF8F1) : const Color(0xFF2B1D16);
  Color get _muted =>
      _dark ? const Color(0xFFC0B4AA) : const Color(0xFF6E5B4F);
  Color get _red =>
      _dark ? const Color(0xFFE34B3F) : const Color(0xFFC43A2C);
  Color get _redLight =>
      _dark ? const Color(0xFFFF8270) : const Color(0xFFD14E33);
  Color get _protein =>
      _dark ? const Color(0xFFFF8270) : const Color(0xFFD95F4A);
  Color get _fat =>
      _dark ? const Color(0xFFE9BD83) : const Color(0xFFA9782F);
  Color get _carbs =>
      _dark ? const Color(0xFFB9D99B) : const Color(0xFF6E9A45);
  Color get _water =>
      _dark ? const Color(0xFF9BCFE2) : const Color(0xFF3E87A8);
  Color get _track =>
      _dark ? const Color(0x38FFFFFF) : const Color(0x2E2B1D16);
  Color get _dividerColor =>
      _dark ? Colors.white.withOpacity(.19) : const Color(0x292B1D16);

  // Светлый ореол вместо тёмной подложки — только в светлой теме.
  List<Shadow>? get _halo => _dark
      ? null
      : const [
    Shadow(color: Color(0xE6FFF8F1), blurRadius: 8),
    Shadow(color: Color(0xB3FFF8F1), blurRadius: 2),
  ];

  double _progress(num value, num goal) {
    if (goal <= 0) return 0;
    return (value / goal).clamp(0.0, 1.0).toDouble();
  }

  String _number(num value) {
    return value.round().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ' ',
    );
  }

  String _dayLabel(DateTime date) {
    const days = [
      'ПОНЕДЕЛЬНИК',
      'ВТОРНИК',
      'СРЕДА',
      'ЧЕТВЕРГ',
      'ПЯТНИЦА',
      'СУББОТА',
      'ВОСКРЕСЕНЬЕ',
    ];
    return days[date.weekday - 1];
  }

  String _monthLabel(DateTime date) {
    const months = [
      'ЯНВАРЯ',
      'ФЕВРАЛЯ',
      'МАРТА',
      'АПРЕЛЯ',
      'МАЯ',
      'ИЮНЯ',
      'ИЮЛЯ',
      'АВГУСТА',
      'СЕНТЯБРЯ',
      'ОКТЯБРЯ',
      'НОЯБРЯ',
      'ДЕКАБРЯ',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  String _entryWord(int count) {
    if (count == 1) return 'ЗАПИСЬ';
    if (count >= 2 && count <= 4) return 'ЗАПИСИ';
    return 'ЗАПИСЕЙ';
  }

  String _insight({
    required double protein,
    required double proteinGoal,
    required double fat,
    required double fatGoal,
    required double carbs,
    required double carbsGoal,
    required int entries,
  }) {
    if (entries == 0) {
      return 'Добавь первый приём пищи — здесь появится твоя картина дня.';
    }

    final proteinLeft = proteinGoal - protein;
    final fatLeft = fatGoal - fat;
    final carbsLeft = carbsGoal - carbs;

    if (proteinGoal > 0 && proteinLeft / proteinGoal >= .15) {
      return 'Белок: осталось ${proteinLeft.round()} г до дневной цели.';
    }

    if (carbsGoal > 0 && carbsLeft / carbsGoal >= .15) {
      return 'Углеводы: в запасе ещё ${carbsLeft.round()} г.';
    }

    if (fatGoal > 0 && fatLeft / fatGoal >= .15) {
      return 'Жиры: до дневной цели осталось ${fatLeft.round()} г.';
    }

    return 'Баланс макронутриентов близок к твоим дневным целям.';
  }

  @override
  Widget build(BuildContext context) {
    // Перестраиваем карточку при смене темы — фон и палитра переключатся сами.
    context.watch<ZalThemeProvider>();
    context.watch<NutritionProvider>();

    final backgroundAsset =
    _dark ? _backgroundDarkAsset : _backgroundLightAsset;

    final today = DateTime.now();
    final summary = provider.getSummaryForDate(today);
    final goals = provider.getGoalsForDate(today);
    final entries = provider.getEntriesForDate(today);

    final calories = summary.calories;
    final caloriesGoal = goals.calories.toDouble();
    final caloriesProgress = _progress(calories, caloriesGoal);
    final caloriesLeft = caloriesGoal - calories;
    final isOverCalories = caloriesLeft < 0;

    final protein = summary.protein;
    final fat = summary.fat;
    final carbs = summary.carbs;

    final proteinGoal = goals.protein.toDouble();
    final fatGoal = goals.fat.toDouble();
    final carbsGoal = goals.carbs.toDouble();

    final water = summary.waterMl;
    final waterGoal = goals.waterMl;
    final waterProgress = _progress(water, waterGoal);

    final insight = _insight(
      protein: protein,
      proteinGoal: proteinGoal,
      fat: fat,
      fatGoal: fatGoal,
      carbs: carbs,
      carbsGoal: carbsGoal,
      entries: entries.length,
    );

    // Обычный Container с width: double.infinity — корректно занимает
    // всю доступную ширину между родительскими отступами и не ломает скролл.
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(_dark ? .25 : .12),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // ЕДИНОЕ ФОНОВОЕ ИЗОБРАЖЕНИЕ ВСЕЙ КАРТОЧКИ (своё для каждой темы)
          Positioned.fill(
            child: Image.asset(
              backgroundAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _dark
                          ? const [
                        Color(0xFF59332B),
                        Color(0xFF261C19),
                        Color(0xFF100F0E),
                      ]
                          : const [
                        Color(0xFFF4EADC),
                        Color(0xFFE7D9C6),
                        Color(0xFFD9CBB6),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Затемнение — ТОЛЬКО в тёмной теме.
          // В светлой фото остаётся чистым, читаемость даёт палитра + ореол.
          if (_dark) ...[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(.69),
                      Colors.black.withOpacity(.53),
                      Colors.black.withOpacity(.65),
                      Colors.black.withOpacity(.84),
                    ],
                    stops: const [0, .30, .65, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withOpacity(.16),
                      Colors.transparent,
                      Colors.black.withOpacity(.16),
                    ],
                    stops: const [0, .5, 1],
                  ),
                ),
              ),
            ),
          ],

          // ВЕСЬ КОНТЕНТ ПОВЕРХ ОДНОГО ФОНА.
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 20, 21, 19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _topHeader(
                  date: today,
                  entriesCount: entries.length,
                ),

                const SizedBox(height: 32),

                _caloriesSection(
                  calories: calories,
                  goal: caloriesGoal,
                  progress: caloriesProgress,
                  left: caloriesLeft,
                  isOver: isOverCalories,
                ),

                const SizedBox(height: 27),

                _divider(),

                const SizedBox(height: 21),

                _macroSection(
                  protein: protein,
                  proteinGoal: proteinGoal,
                  fat: fat,
                  fatGoal: fatGoal,
                  carbs: carbs,
                  carbsGoal: carbsGoal,
                ),

                const SizedBox(height: 25),

                _divider(),

                const SizedBox(height: 20),

                _waterSection(
                  water: water,
                  goal: waterGoal,
                  progress: waterProgress,
                ),

                const SizedBox(height: 23),

                _insightSection(insight),

                const SizedBox(height: 24),

                _footer(entriesCount: entries.length),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // HEADER
  // ------------------------------------------------------------

  Widget _topHeader({
    required DateTime date,
    required int entriesCount,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(
            Icons.restaurant_rounded,
            color: Colors.white,
            size: 17,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ZAL LIFE',
                style: GoogleFonts.manrope(
                  color: _white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  shadows: _halo,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'ДНЕВНИК ПИТАНИЯ  /  ${_dayLabel(date)}',
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  shadows: _halo,
                ),
              ),
            ],
          ),
        ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _monthLabel(date),
              style: GoogleFonts.manrope(
                color: _white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                shadows: _halo,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$entriesCount ${_entryWord(entriesCount)}',
              style: GoogleFonts.inter(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                shadows: _halo,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // CALORIES
  // ------------------------------------------------------------

  Widget _caloriesSection({
    required num calories,
    required double goal,
    required double progress,
    required double left,
    required bool isOver,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _eyebrow('ЭНЕРГИЯ ЗА ДЕНЬ'),
            const Spacer(),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _redLight,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              '${(progress * 100).round()}%',
              style: GoogleFonts.manrope(
                color: _white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                shadows: _halo,
              ),
            ),
          ],
        ),

        const SizedBox(height: 9),

        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _number(calories),
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 62,
                    height: .91,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -3.5,
                    shadows: _halo,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 9, bottom: 7),
              child: Text(
                'ККАЛ',
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                  shadows: _halo,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        Row(
          children: [
            Text(
              'ДНЕВНАЯ ЦЕЛЬ',
              style: GoogleFonts.inter(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                shadows: _halo,
              ),
            ),
            const Spacer(),
            Text(
              '${_number(goal)} ККАЛ',
              style: GoogleFonts.manrope(
                color: _white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                shadows: _halo,
              ),
            ),
          ],
        ),

        const SizedBox(height: 9),

        _progressLine(
          progress: progress,
          color: isOver ? _redLight : _red,
          height: 5,
        ),

        const SizedBox(height: 9),

        Text(
          isOver
              ? 'Превышение на ${_number(left.abs())} ккал'
              : 'Осталось ${_number(left)} ккал',
          style: GoogleFonts.inter(
            color: isOver ? _redLight : _muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            shadows: _halo,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // MACROS
  // ------------------------------------------------------------

  Widget _macroSection({
    required double protein,
    required double proteinGoal,
    required double fat,
    required double fatGoal,
    required double carbs,
    required double carbsGoal,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _eyebrow('МАКРОНУТРИЕНТЫ'),
            const Spacer(),
            Text(
              'Б / Ж / У',
              style: GoogleFonts.inter(
                color: _muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                shadows: _halo,
              ),
            ),
          ],
        ),

        const SizedBox(height: 19),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _macroItem(
                label: 'БЕЛКИ',
                value: protein,
                goal: proteinGoal,
                color: _protein,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: _macroItem(
                label: 'ЖИРЫ',
                value: fat,
                goal: fatGoal,
                color: _fat,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: _macroItem(
                label: 'УГЛЕВОДЫ',
                value: carbs,
                goal: carbsGoal,
                color: _carbs,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _macroItem({
    required String label,
    required double value,
    required double goal,
    required Color color,
  }) {
    final progress = _progress(value, goal);
    final remaining = goal - value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(.4),
                blurRadius: 7,
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: _muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: .5,
            shadows: _halo,
          ),
        ),

        const SizedBox(height: 7),

        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _number(value),
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 27,
                    height: .95,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.3,
                    shadows: _halo,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 3, bottom: 2),
              child: Text(
                'г',
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  shadows: _halo,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),

        Text(
          'из ${_number(goal)} г',
          style: GoogleFonts.inter(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            shadows: _halo,
          ),
        ),

        const SizedBox(height: 10),

        _progressLine(
          progress: progress,
          color: color,
          height: 4,
        ),

        const SizedBox(height: 7),

        Text(
          remaining >= 0
              ? '−${_number(remaining)} г'
              : '+${_number(remaining.abs())} г',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            shadows: _halo,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // WATER — DISPLAY ONLY
  // ------------------------------------------------------------

  Widget _waterSection({
    required int water,
    required int goal,
    required double progress,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _water.withOpacity(.14),
            shape: BoxShape.circle,
            border: Border.all(
              color: _water.withOpacity(_dark ? .25 : .45),
            ),
          ),
          child: Icon(
            Icons.water_drop_rounded,
            color: _water,
            size: 19,
          ),
        ),

        const SizedBox(width: 13),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ВОДНЫЙ БАЛАНС',
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  shadows: _halo,
                ),
              ),

              const SizedBox(height: 4),

              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    (water / 1000).toStringAsFixed(1),
                    style: GoogleFonts.manrope(
                      color: _white,
                      fontSize: 23,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      shadows: _halo,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 5,
                      bottom: 3,
                    ),
                    child: Text(
                      '/ ${(goal / 1000).toStringAsFixed(1)} л',
                      style: GoogleFonts.inter(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        shadows: _halo,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              _progressLine(
                progress: progress,
                color: _water,
                height: 4,
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        Text(
          '${(progress * 100).round()}%',
          style: GoogleFonts.manrope(
            color: _water,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            shadows: _halo,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // INSIGHT
  // ------------------------------------------------------------

  Widget _insightSection(String insight) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 39,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: _red.withOpacity(.45),
                blurRadius: 8,
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ФОКУС ДНЯ',
                style: GoogleFonts.inter(
                  color: _redLight,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                  shadows: _halo,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                insight,
                style: GoogleFonts.inter(
                  color: _white.withOpacity(.91),
                  fontSize: 10,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  shadows: _halo,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // FOOTER
  // ------------------------------------------------------------

  Widget _footer({
    required int entriesCount,
  }) {
    return Material(
      // Тёмная тема — дымчатая панель; светлая — тёплая молочная плашка,
      // чтобы кнопка читалась на чистом фото без затемнения.
      color: _dark ? Colors.black.withOpacity(.34) : const Color(0xF2FFF9F2),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          onOpen();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _dark
                  ? Colors.white.withOpacity(.17)
                  : const Color(0x242B1D16),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: _red.withOpacity(.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: _redLight,
                  size: 17,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ДНЕВНИК ПИТАНИЯ',
                      style: GoogleFonts.inter(
                        color: _white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entriesCount == 0
                          ? 'Добавить первый приём пищи'
                          : 'Все записи и история рациона',
                      style: GoogleFonts.inter(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  Widget _progressLine({
    required double progress,
    required Color color,
    required double height,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Container(
              width: constraints.maxWidth,
              height: height,
              decoration: BoxDecoration(
                color: _track,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Container(
              width: constraints.maxWidth * progress,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(.35),
                    blurRadius: 7,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _eyebrow(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: _muted,
        fontSize: 9,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.3,
        shadows: _halo,
      ),
    );
  }

  Widget _divider() {
    return Container(
      height: 1,
      color: _dividerColor,
    );
  }
}
// zal_nav_bar.dart
//
// ZAL LIFE — FLOATING ISLANDS NAV
// Premium floating navigation
//
// ПОРЯДОК: День (старт) · Главная · Фитнес · Питание · Шагомер
//
// - Стартовая вкладка — «День» (лента дня), акцент sage.
// - «Главная» (HomeScreen / выбранный стиль) — вторая.
// - Активная капсула плавно расширяется, остальные четыре — 52 px.
// - Кольца прогресса, микро-бары, haptic, entrance + float сохранены.
// - Индексы вынесены в ZalTab, чтобы не путаться при вызовах извне.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/features/fitness/database/ui/screens/fitness_dashboard.dart';
import 'package:zal_life/features/fitness/database/ui/screens/pedometer_screen.dart';
import 'package:zal_life/features/fitness/providers/fitness_provider.dart';
import 'package:zal_life/features/fitness/providers/pedometer_provider.dart';
import 'package:zal_life/features/nutrition/providers/nutrition_provider.dart';
import 'package:zal_life/features/nutrition/ui/screens/fuel_dashboard_screen.dart';
import 'package:zal_life/features/day_feed/providers/day_feed_provider.dart';

import 'features/day_feed/screens/day_feed_screen.dart';
import 'home_screen.dart';

// ═══════════════════════════════════════════════════════════════════
// DESIGN SYSTEM
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const ink = Color(0xFFF2F5EF);
  static const forest = Color(0xFF17211A);

  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);

  static const rose = Color(0xFFFF8F9B);
  static const peach = Color(0xFFFFB17A);
  static const blue = Color(0xFF8EB8FF);
  static const sage = Color(0xFF8CD9B4);
}

class _TabMeta {
  final String label;
  final IconData icon;
  final Color accent;
  final Color deep;

  const _TabMeta(this.label, this.icon, this.accent, this.deep);
}

/// Индексы вкладок. Используй их вместо «магических» чисел.
class ZalTab {
  const ZalTab._();

  static const int day = 0;
  static const int home = 1;
  static const int fitness = 2;
  static const int nutrition = 3;
  static const int pedometer = 4;

  static const int count = 5;
}

const List<_TabMeta> _tabs = [
  _TabMeta(
    'День',
    Icons.view_timeline_rounded,
    _Zal.sage,
    Color(0xFF6FC79A),
  ),
  _TabMeta(
    'Главная',
    Icons.cottage_rounded,
    _Zal.lime,
    _Zal.limeDark,
  ),
  _TabMeta(
    'Фитнес',
    Icons.fitness_center_rounded,
    _Zal.peach,
    Color(0xFFFF9D66),
  ),
  _TabMeta(
    'Питание',
    Icons.restaurant_rounded,
    _Zal.rose,
    Color(0xFFFF7590),
  ),
  _TabMeta(
    'Шагомер',
    Icons.directions_walk_rounded,
    _Zal.blue,
    Color(0xFF74A4FF),
  ),
];

/// Активная вкладка «снаружи»: позволяет переключать таб из экранов,
/// открытых поверх MainShell (push-роуты), а не только внутри него.
class ZalTabs {
  const ZalTabs._();
  static final ValueNotifier<int> index = ValueNotifier<int>(ZalTab.day);
}

// ═══════════════════════════════════════════════════════════════════
// NAV SCOPE
// ═══════════════════════════════════════════════════════════════════

class ZalNavScope extends InheritedWidget {
  final int index;
  final ValueChanged<int> goTo;

  const ZalNavScope({
    super.key,
    required this.index,
    required this.goTo,
    required super.child,
  });

  static ZalNavScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ZalNavScope>();
  }

  @override
  bool updateShouldNotify(covariant ZalNavScope oldWidget) {
    return index != oldWidget.index;
  }
}

/// Единая точка навигации.
///
/// Внутри MainShell — переключение вкладки.
/// Поверх MainShell — возврат к корню + переключение вкладки.
/// Без MainShell (онбординг и т.п.) — обычный Navigator.push.
class ZalNav {
  const ZalNav._();

  static void go(BuildContext context, int index) {
    final target = index.clamp(0, ZalTab.count - 1).toInt();
    final scope = ZalNavScope.maybeOf(context);

    if (scope != null) {
      scope.goTo(target);
      return;
    }

    HapticFeedback.selectionClick();
    final nav = Navigator.of(context);

    // Мы внутри push-роута поверх shell: возвращаемся и переключаем таб.
    if (nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
      ZalTabs.index.value = target;
      return;
    }

    // Shell ещё не построен — открываем экран отдельным роутом.
    switch (target) {
      case ZalTab.home:
        nav.push(MaterialPageRoute(builder: (_) => const HomeScreen()));
        break;

      case ZalTab.fitness:
        nav.push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<FitnessProvider>(),
              child: const FitnessDashboard(isDark: true),
            ),
          ),
        );
        break;

      case ZalTab.nutrition:
        nav.push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<NutritionProvider>(),
              child: const FuelDashboardScreen(isDark: true),
            ),
          ),
        );
        break;

      case ZalTab.pedometer:
        nav.push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<PedometerProvider>(),
              child: const PedometerScreen(isDark: true),
            ),
          ),
        );
        break;

      default: // ZalTab.day
        nav.push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: context.read<DayFeedProvider>(),
              child: const DayFeedScreen(isDark: true),
            ),
          ),
        );
        break;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
// MAIN SHELL
// ═══════════════════════════════════════════════════════════════════

class MainShell extends StatefulWidget {
  /// Экран «Главная» (зависит от выбранного стиля). Теперь вкладка №1.
  final Widget homeScreen;
  final bool isDark;
  final int initialIndex;

  const MainShell({
    super.key,
    required this.homeScreen,
    this.isDark = true,
    this.initialIndex = ZalTab.day,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  late int _index = widget.initialIndex.clamp(0, ZalTab.count - 1).toInt();
  bool _reduceMotion = false;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..forward();

  late final AnimationController _switch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1.0,
  );

  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void initState() {
    super.initState();
    ZalTabs.index.addListener(_onExternalTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ZalTabs.index.value = _index;
    });
  }

  void _onExternalTab() {
    final i = ZalTabs.index.value;
    if (i == _index || i < 0 || i >= ZalTab.count) return;
    _go(i);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _float.stop();
      } else if (!_float.isAnimating) {
        _float.repeat();
      }
    }
  }

  @override
  void dispose() {
    ZalTabs.index.removeListener(_onExternalTab);
    _entrance.dispose();
    _switch.dispose();
    _float.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index == _index) return;

    HapticFeedback.selectionClick();

    setState(() => _index = index);
    ZalTabs.index.value = index;

    if (!_reduceMotion) {
      _switch.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedo = context.watch<PedometerProvider>();
    final nutrition = context.watch<NutritionProvider>();
    final fitness = context.watch<FitnessProvider>();
    final dayFeed = context.watch<DayFeedProvider>();

    final now = DateTime.now();

    final summary = nutrition.getSummaryForDate(now);
    final goals = nutrition.getGoalsForDate(now);

    final session = fitness.activeSession;
    final stats = fitness.getStats();

    final weekRaw = stats['workoutsThisWeek'];
    final week = weekRaw is num ? weekRaw.toDouble() : 0.0;

    // Порядок строго совпадает с _tabs и IndexedStack.
    final progress = <double?>[
      // 0 · День — null, когда день пустой: кольца на острове нет.
      dayFeed.dayProgress,

      // 1 · Главная — без кольца.
      null,

      // 2 · Фитнес
      session != null
          ? session.progressPercent.clamp(0.0, 1.0).toDouble()
          : (week / 4).clamp(0.0, 1.0).toDouble(),

      // 3 · Питание
      goals.calories > 0
          ? (summary.calories / goals.calories).clamp(0.0, 1.0).toDouble()
          : 0.0,

      // 4 · Шагомер
      pedo.progress.clamp(0.0, 1.0).toDouble(),
    ];

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final dark = widget.isDark;

    return ZalNavScope(
      index: _index,
      goTo: _go,
      child: PopScope(
        // Корень — вкладка «День». С остальных возврат ведёт на неё.
        canPop: _index == ZalTab.day,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _go(ZalTab.day);
        },
        child: Scaffold(
          backgroundColor: dark ? _Zal.canvas : const Color(0xFFF0EFE8),
          body: Stack(
            children: [
              AnimatedBuilder(
                animation: _switch,
                child: IndexedStack(
                  index: _index,
                  children: [
                    TickerMode(
                      enabled: _index == ZalTab.day,
                      child: DayFeedScreen(isDark: dark),
                    ),
                    TickerMode(
                      enabled: _index == ZalTab.home,
                      child: widget.homeScreen,
                    ),
                    TickerMode(
                      enabled: _index == ZalTab.fitness,
                      child: FitnessDashboard(isDark: dark),
                    ),
                    TickerMode(
                      enabled: _index == ZalTab.nutrition,
                      child: FuelDashboardScreen(isDark: dark),
                    ),
                    TickerMode(
                      enabled: _index == ZalTab.pedometer,
                      child: PedometerScreen(isDark: dark),
                    ),
                  ],
                ),
                builder: (context, child) {
                  final t = _reduceMotion
                      ? 1.0
                      : Curves.easeOutCubic.transform(_switch.value);

                  return Opacity(
                    opacity: 0.9 + 0.1 * t,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 10),
                      child: child,
                    ),
                  );
                },
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _IslandsBar(
                  index: _index,
                  onSelect: _go,
                  progress: progress,
                  liveWorkout: session != null,
                  bottomInset: bottomInset,
                  entrance: _entrance,
                  float: _float,
                  reduceMotion: _reduceMotion,
                  isDark: dark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ISLANDS BAR
// ═══════════════════════════════════════════════════════════════════

class _IslandsBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<double?> progress;
  final bool liveWorkout;
  final double bottomInset;
  final AnimationController entrance;
  final AnimationController float;
  final bool reduceMotion;
  final bool isDark;

  const _IslandsBar({
    required this.index,
    required this.onSelect,
    required this.progress,
    required this.liveWorkout,
    required this.bottomInset,
    required this.entrance,
    required this.float,
    required this.reduceMotion,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? _Zal.canvas : const Color(0xFFF0EFE8);

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 360 ? 10.0 : 16.0;
    final islandGap = screenWidth < 360 ? 5.0 : 9.0;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 118,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bgColor.withOpacity(0),
                    bgColor.withOpacity(0.72),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            30,
            horizontalPadding,
            bottomInset + 12,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  const inactiveWidth = 52.0;

                  // Активный остров забирает остаток ширины,
                  // остальные ЧЕТЫРЕ остаются по 52.
                  final maxActiveWidth = math.max(
                    52.0,
                    availableWidth - inactiveWidth * 4 - islandGap * 4,
                  );

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(ZalTab.count, (i) {
                      return _Island(
                        meta: _tabs[i],
                        active: i == index,
                        progress: progress[i],
                        badge: i == ZalTab.fitness && liveWorkout,
                        onTap: () => onSelect(i),
                        entrance: entrance,
                        float: float,
                        delay: 0.08 * i,
                        phase: i * 1.35,
                        reduceMotion: reduceMotion,
                        isDark: isDark,
                        maxExpandedWidth: maxActiveWidth,
                      );
                    }),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ISLAND
// ═══════════════════════════════════════════════════════════════════

class _Island extends StatefulWidget {
  final _TabMeta meta;
  final bool active;
  final double? progress;
  final bool badge;
  final VoidCallback onTap;

  final AnimationController entrance;
  final AnimationController float;

  final double delay;
  final double phase;

  final bool reduceMotion;
  final bool isDark;

  final double maxExpandedWidth;

  const _Island({
    required this.meta,
    required this.active,
    required this.progress,
    required this.badge,
    required this.onTap,
    required this.entrance,
    required this.float,
    required this.delay,
    required this.phase,
    required this.reduceMotion,
    required this.isDark,
    required this.maxExpandedWidth,
  });

  @override
  State<_Island> createState() => _IslandState();
}

class _IslandState extends State<_Island> with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _preview = false;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  // Точная ширина текста с учётом Google Fonts.
  double _measureLabel(double fontSize, double letterSpacing) {
    final style = GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: letterSpacing,
      height: 1.0,
    );

    final painter = TextPainter(
      text: TextSpan(text: widget.meta.label.toUpperCase(), style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    return painter.width;
  }

  void _handleTap() {
    if (widget.active) {
      HapticFeedback.selectionClick();
      if (!widget.reduceMotion) _pop.forward(from: 0);
    } else {
      setState(() => _preview = false);
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    final active = widget.active;
    final accent = meta.accent;
    final progress = widget.progress;

    // ── ADAPTIVE TYPOGRAPHY ──
    final compact = widget.maxExpandedWidth < 140;
    final fontSize = compact ? 8.5 : 9.5;
    final letterSpacing = compact ? 0.35 : 0.85;

    final labelWidth = _measureLabel(fontSize, letterSpacing);

    // Иконка 52 + текст + отступы.
    final naturalWidth = 52.0 + labelWidth + 18.0;

    final expandedWidth = math
        .min(naturalWidth, widget.maxExpandedWidth)
        .clamp(52.0, 1000.0)
        .toDouble();

    final actualTextWidth = math.max(0.0, expandedWidth - 70.0);

    final labelStyle = GoogleFonts.inter(
      color: _Zal.forest,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: letterSpacing,
      height: 1.0,
    );

    // ── COLORS ──
    final inactiveBg =
    widget.isDark ? _Zal.canvas.withOpacity(0.84) : const Color(0xFFFAF9F3);

    final inactiveBorder = widget.isDark
        ? Colors.white.withOpacity(0.12)
        : const Color(0xFFD8D9D0);

    final duration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 360);

    // ── BUTTON ──
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      onLongPressStart: (_) {
        if (active) return;
        HapticFeedback.selectionClick();
        setState(() => _preview = true);
      },
      onLongPressEnd: (_) => setState(() => _preview = false),
      onLongPressCancel: () => setState(() => _preview = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: widget.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedBuilder(
          animation: _pop,
          builder: (context, child) {
            final pop =
            widget.reduceMotion ? 0.0 : math.sin(math.pi * _pop.value);
            return Transform.scale(scale: 1 + pop * 0.065, child: child);
          },
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            width: active ? expandedWidth : 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: active ? null : inactiveBg,
              gradient: active
                  ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(accent, Colors.white, 0.08)!,
                  meta.deep,
                ],
              )
                  : null,
              border: Border.all(
                color: active
                    ? Colors.white.withOpacity(0.42)
                    : inactiveBorder,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(widget.isDark ? 0.42 : 0.13),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
                if (active)
                  BoxShadow(
                    color: accent.withOpacity(0.30),
                    blurRadius: 22,
                    spreadRadius: 0.5,
                    offset: const Offset(0, 5),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Stack(
                  children: [
                    // PROGRESS RING
                    if (!active && progress != null)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _IslandRingPainter(
                            progress: progress,
                            color: accent,
                          ),
                        ),
                      ),

                    // ACTIVE GLASS HIGHLIGHT
                    if (active)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.23),
                                Colors.white.withOpacity(0.07),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.25, 0.75],
                            ),
                          ),
                        ),
                      ),

                    // ICON + LABEL
                    Row(
                      children: [
                        SizedBox(
                          width: 52,
                          child: Center(
                            child: TweenAnimationBuilder<Color?>(
                              tween: ColorTween(
                                end: active
                                    ? _Zal.forest
                                    : (widget.isDark
                                    ? _Zal.ink.withOpacity(0.94)
                                    : const Color(0xFF171B1C)),
                              ),
                              duration: widget.reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 300),
                              builder: (_, color, __) =>
                                  Icon(meta.icon, size: 21, color: color),
                            ),
                          ),
                        ),

                        // Текст только в активной капсуле.
                        if (active)
                          Expanded(
                            child: ClipRect(
                              child: AnimatedOpacity(
                                opacity: 1,
                                duration: duration,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 14),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: actualTextWidth,
                                        child: FittedBox(
                                          alignment: Alignment.centerLeft,
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            meta.label.toUpperCase(),
                                            maxLines: 1,
                                            softWrap: false,
                                            style: labelStyle,
                                          ),
                                        ),
                                      ),
                                      if (progress != null) ...[
                                        const SizedBox(height: 4),
                                        _MicroBar(
                                          value: progress,
                                          width: math.min(
                                            actualTextWidth,
                                            labelWidth,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    // LIVE WORKOUT INDICATOR
                    if (widget.badge && !active)
                      Positioned(
                        top: 9,
                        right: 9,
                        child: AnimatedBuilder(
                          animation: widget.float,
                          builder: (_, child) {
                            final pulse = widget.reduceMotion
                                ? 1.0
                                : 0.7 +
                                0.3 *
                                    (0.5 +
                                        0.5 *
                                            math.sin(widget.float.value *
                                                2 *
                                                math.pi *
                                                2));
                            return Opacity(opacity: pulse, child: child);
                          },
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: _Zal.peach,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: widget.isDark
                                    ? _Zal.canvas
                                    : const Color(0xFFFAF9F3),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _Zal.peach.withOpacity(0.55),
                                  blurRadius: 7,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // ── ENTRANCE + FLOAT ──
    final showAbove = active || _preview;

    return AnimatedBuilder(
      animation: Listenable.merge([widget.entrance, widget.float]),
      builder: (context, child) {
        double dy = 0;
        double opacity = 1;

        if (!widget.reduceMotion) {
          final t = ((widget.entrance.value - widget.delay) /
              (1 - widget.delay))
              .clamp(0.0, 1.0);

          final eased = Curves.easeOutCubic.transform(t);
          opacity = eased;

          dy = (1 - eased) * 70 +
              math.sin(widget.float.value * 2 * math.pi + widget.phase) * 2.0;
        }

        return Opacity(
          opacity: opacity,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
      child: Semantics(
        button: true,
        selected: active,
        label: meta.label,
        value: progress != null ? '${(progress * 100).round()}%' : null,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            button,

            // ACTIVE DOT / LONG PRESS PREVIEW
            Positioned(
              bottom: 60,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: showAbove ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: AnimatedSlide(
                    offset: showAbove ? Offset.zero : const Offset(0, 0.4),
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: (_preview && !active)
                        ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (widget.isDark
                            ? _Zal.canvas
                            : const Color(0xFF171B1C))
                            .withOpacity(0.94),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: accent.withOpacity(0.45)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            meta.label,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    )
                        : AnimatedScale(
                      scale: active ? 1 : 0,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: accent.withOpacity(0.8),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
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
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MICRO BAR
// ═══════════════════════════════════════════════════════════════════

class _MicroBar extends StatelessWidget {
  final double value;
  final double width;

  const _MicroBar({required this.value, required this.width});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: width,
        height: 3,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: _Zal.forest.withOpacity(0.20)),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              width: width * v,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: LinearGradient(
                  colors: [_Zal.forest.withOpacity(0.65), _Zal.forest],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ISLAND RING PAINTER
// ═══════════════════════════════════════════════════════════════════

class _IslandRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _IslandRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2.2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withOpacity(0.07),
    );

    final p = progress.clamp(0.0, 1.0).toDouble();
    if (p <= 0.004) return;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * p,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = color.withOpacity(0.9),
    );

    if (p >= 0.999) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = color.withOpacity(0.5)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IslandRingPainter old) =>
      old.progress != progress || old.color != color;
}
// features/fitness/ui/screens/progress_screen.dart
//
// ZAL LIFE — PERFORMANCE · мигрировано на единый источник темы Zal
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'exercise_detail_screen.dart';
import 'package:zal_life/theme/zal_theme.dart';

// ============================================================
//  DESIGN SYSTEM — шим над единым фасадом Zal
// ============================================================

class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;
  static Color get forest => Zal.forest;
  static Color get lime => Zal.lime;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get rose => Zal.rose;
  static Color get blue => Zal.blue;
  static Color get yellow => Zal.yellow;
  static Color get peach => Zal.peach;
  static Color get track => Zal.track;
  static Color get gold => Zal.gold;
  static Color get shadow =>
      Zal.isDark ? const Color(0xFF000000) : const Color(0xFF344333);
  // Медали — не из темы, они семантические.
  static const silver = Color(0xFF7F8C93);
  static const bronze = Color(0xFFB0714A);
}

// ── Геометрия ────────────────────────────────────────────────
const _cardR = 20.0;
const _tileR = 16.0;
const _heroR = 26.0;
const _chipR = 11.0;
const _donutMaxD = 260.0;
const _donutLabelW = 64.0;
const _donutMinPct = 3;
const _labelStep = 38.0;

const _monthsGen = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
];

// ============================================================
// ФОРМАТТЕРЫ
// ============================================================

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String _fmtCompact(double v) {
  if (v >= 1000000) return '${_fmtDecimal(v / 1000000, 1)} млн';
  if (v >= 10000) return '${(v / 1000).round()}к';
  if (v >= 1000) return '${_fmtDecimal(v / 1000, 1)}к';
  return v.toStringAsFixed(0);
}

String _fmtDur(double seconds) {
  if (seconds >= 3600) return '${_fmtDecimal(seconds / 3600, 1)} ч';
  if (seconds >= 60) return '${(seconds / 60).round()} мин';
  return '${seconds.round()} сек';
}

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

String _dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';

String _dateLong(DateTime d) => '${d.day} ${_monthsGen[d.month - 1]}';

String _fmtPrimary(double v, String unit) {
  if (v <= 0) return '—';
  if (unit == 'СЕК') return _fmtDur(v);
  if (unit == 'КМ') return _fmtDecimal(v, 2);
  return v.toStringAsFixed(0);
}

/// Контрастный текст поверх цветной плашки — зависит от цвета плашки, не от темы.
Color _onColor(Color c) =>
    ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? _Zal.paper
        : _Zal.ink;

// ============================================================
// ТИПОГРАФИКА / МАСШТАБ
// ============================================================

class _Typography {
  static const features = [FontFeature.tabularFigures()];
  static TextStyle numbers(TextStyle style) =>
      style.copyWith(fontFeatures: features);
}

TextStyle _num(TextStyle style) => _Typography.numbers(style);

TextStyle _labelStyle({
  Color? color,
  double size = 9,
  double spacing = 1.3,
  FontWeight weight = FontWeight.w900,
}) =>
    GoogleFonts.inter(
      color: color ?? _Zal.muted,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
      height: 1.15,
    );

Widget _eyebrow(String text,
    {Color? color, double size = 8.5, double spacing = 1.35}) =>
    Text(text,
        style: _labelStyle(color: color ?? _Zal.sage, size: size, spacing: spacing));

class _Scale {
  final double factor;
  _Scale(BuildContext context)
      : factor = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.15)
      .toDouble();
  double call(double value) => value * factor;
}

BoxDecoration _surface({
  Color? color,
  double radius = _cardR,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : (color ?? _Zal.paper),
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: _Zal.shadow.withValues(alpha: .045),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ]
          : null,
    );

// ============================================================
// ЭКРАН
// ============================================================

class ProgressScreen extends StatefulWidget {
  final bool isCompact;

  const ProgressScreen({super.key, this.isCompact = false});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with TickerProviderStateMixin {
  static const _tabNames = ['ОБЗОР', 'УПРАЖН.', 'ОБЪЁМ', 'МЫШЦЫ'];

  late final TabController _tabs;
  late final AnimationController _pulse;
  final TextEditingController _searchController = TextEditingController();

  String _query = '';
  String _volumeMetric = 'tonnage';
  bool _reduceMotion = false;

  double get _sectionGap => widget.isCompact ? 18 : 24;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _tabNames.length, vsync: this);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _searchController.addListener(() {
      if (!mounted) return;
      final next = _searchController.text.trim().toLowerCase();
      if (next != _query) setState(() => _query = next);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _pulse.stop();
      } else {
        _pulse.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _pulse.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();
    final s = _Scale(context);
    final snap = _Snapshot.of(provider);

    final overlay = (Zal.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarDividerColor: Colors.transparent,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PaperWashPainter(isDark: Zal.isDark),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _header(s, snap),
                  _tabsBar(s),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _overview(s, snap),
                        _exercises(s, provider, snap),
                        _volume(s, provider, snap),
                        _muscles(s, snap),
                      ],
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

  // ══════════════════════════════════════════════════════════
  // ШАПКА
  // ══════════════════════════════════════════════════════════

  Widget _header(_Scale s, _Snapshot snap) {
    final canPop = Navigator.canPop(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(s(18), s(10), s(18), s(6)),
      child: Row(
        children: [
          if (canPop) ...[
            _CircleBtn(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: 'Назад',
              size: s(40),
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.pop(context);
              },
            ),
            SizedBox(width: s(12)),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: s(14), height: 1, color: _Zal.sage),
                    SizedBox(width: s(6)),
                    _Diamond(size: 4, color: _Zal.gold),
                    SizedBox(width: s(6)),
                    Flexible(
                      child: _eyebrow('ZAL / PERFORMANCE', size: s(8.5)),
                    ),
                  ],
                ),
                SizedBox(height: s(5)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_Zal.forest, _Zal.sage, _Zal.gold],
                      stops: const [0.0, 0.62, 1.0],
                    ).createShader(bounds),
                    child: Text(
                      'Твоя форма',
                      maxLines: 1,
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: s(24),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.9,
                        height: 1.05,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (snap.streak > 0) ...[
            SizedBox(width: s(8)),
            _streakChip(s, snap.streak),
          ],
          SizedBox(width: s(8)),
          _CircleBtn(
            icon: Icons.search_rounded,
            tooltip: 'Найти упражнение',
            size: s(42),
            filled: true,
            onTap: _showSearch,
          ),
        ],
      ),
    );
  }

  Widget _streakChip(_Scale s, int streak) {
    return Tooltip(
      message: 'Серия тренировочных дней подряд',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: s(10), vertical: s(7)),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _Zal.gold.withValues(alpha: .35)),
          boxShadow: [
            BoxShadow(
              color: _Zal.gold.withValues(alpha: .12),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department_rounded,
                color: _Zal.gold, size: s(14)),
            SizedBox(width: s(5)),
            Text(
              '$streak',
              style: _num(GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: s(13),
                fontWeight: FontWeight.w900,
              )),
            ),
            SizedBox(width: s(3)),
            Text(
              _plural(streak, 'день', 'дня', 'дней'),
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: s(9),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ТАБЫ
  // ══════════════════════════════════════════════════════════

  Widget _tabsBar(_Scale s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(s(18), s(4), s(18), s(12)),
      child: AnimatedBuilder(
        animation: _tabs,
        builder: (context, _) {
          final idx = _tabs.index;
          return Container(
            padding: EdgeInsets.all(s(4)),
            decoration: BoxDecoration(
              color: _Zal.paperAlt,
              borderRadius: BorderRadius.circular(s(14)),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              children: List.generate(_tabNames.length, (i) {
                final selected = i == idx;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _tabs.animateTo(i);
                    },
                    child: AnimatedContainer(
                      duration:
                      Duration(milliseconds: _reduceMotion ? 0 : 260),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(vertical: s(10)),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_Zal.forest, _Zal.sage],
                        )
                            : null,
                        borderRadius: BorderRadius.circular(s(10)),
                        boxShadow: selected
                            ? [
                          BoxShadow(
                            color: _Zal.sage.withValues(alpha: .28),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                            : null,
                      ),
                      child: Text(
                        _tabNames[i],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: selected ? _Zal.lime : _Zal.muted,
                          fontSize: s(9),
                          fontWeight: FontWeight.w900,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ОБЗОР
  // ══════════════════════════════════════════════════════════

  Widget _overview(_Scale s, _Snapshot snap) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(4), s(18), s(36)),
      children: [
        _hero(s, snap),
        SizedBox(height: s(_sectionGap)),
        const _SectionHeader(
          title: 'Тренировочная динамика',
          subtitle: 'Суммарный силовой объём по дням',
        ),
        SizedBox(height: s(12)),
        _volumeChart(s, snap.daily),
        SizedBox(height: s(_sectionGap)),
        const _SectionHeader(
          title: 'Ключевые показатели',
          subtitle: 'Твоя тренировочная статистика',
        ),
        SizedBox(height: s(12)),
        _bento(s, [
          _MetricData(
            'УПРАЖНЕНИЯ',
            '${snap.active.length}',
            'С историей',
            Icons.fitness_center_rounded,
            _Zal.sage,
          ),
          _MetricData(
            'ЗАПИСИ',
            '${snap.totalRecords}',
            'По упражнениям',
            Icons.bolt_rounded,
            _Zal.blue,
          ),
          _MetricData(
            'ЛУЧШИЙ 1RM',
            snap.maxOneRm > 0
                ? '${snap.maxOneRm.toStringAsFixed(0)} кг'
                : '—',
            'Расчётный максимум',
            Icons.trending_up_rounded,
            _Zal.forest,
          ),
          _MetricData(
            'ТОННАЖ',
            _fmtCompact(snap.totalVolume),
            'Силовые упражнения',
            Icons.bar_chart_rounded,
            _Zal.peach,
          ),
        ]),
        SizedBox(height: s(_sectionGap)),
        _SectionHeader(
          title: 'Личные результаты',
          subtitle: 'Лучшие расчётные 1RM',
          trailing: snap.records.isEmpty
              ? null
              : _LinkBtn(label: 'ВСЕ', onTap: () => _tabs.animateTo(1)),
        ),
        SizedBox(height: s(12)),
        if (snap.records.isEmpty)
          const _EmptyState(
            title: 'Пока нет силовых рекордов',
            subtitle:
            'Добавь результаты тренировок — здесь появятся твои достижения.',
          )
        else
          _recordsShowcase(s, snap.records),
        SizedBox(height: s(_sectionGap)),
        _insightFooter(s, snap),
      ],
    );
  }

  Widget _hero(_Scale s, _Snapshot snap) {
    return Container(
      decoration: _surface(
        radius: s(_heroR),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Zal.paper, _Zal.sageSoft, _Zal.paperAlt],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(s(_heroR)),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: s(120),
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeroSparklinePainter(
                    values: snap.daily.map((e) => e.value).toList(),
                    color: _Zal.sage,
                  ),
                ),
              ),
            ),
            Positioned(
              right: -s(46),
              top: -s(56),
              child: Container(
                width: s(200),
                height: s(200),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _Zal.lime.withValues(alpha: .45),
                      _Zal.lime.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(s(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _PulseDot(
                        animation: _pulse,
                        reduce: _reduceMotion,
                        color: _Zal.sage,
                        size: 6,
                      ),
                      SizedBox(width: s(7)),
                      _eyebrow('ОБЗОР ФОРМЫ', size: s(8.5)),
                      const Spacer(),
                      if (snap.streak > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: s(9),
                            vertical: s(5),
                          ),
                          decoration: BoxDecoration(
                            color: _Zal.lime,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _Zal.sage.withValues(alpha: .30),
                            ),
                          ),
                          child: Text(
                            '${snap.streak} '
                                '${_plural(snap.streak, 'ДЕНЬ', 'ДНЯ', 'ДНЕЙ')} ПОДРЯД',
                            style: _labelStyle(
                              color: _Zal.forest,
                              size: s(8),
                              spacing: .8,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: s(12)),
                  _Ornament(
                      width: s(46), color: _Zal.sage.withValues(alpha: .5)),
                  SizedBox(height: s(16)),
                  Text(
                    'Суммарный объём',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: s(11.5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: s(4)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [_Zal.forest, _Zal.sage],
                            ).createShader(bounds),
                            child: Text(
                              _fmtCompact(snap.totalVolume),
                              style: _num(GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: s(52),
                                fontWeight: FontWeight.w900,
                                height: .95,
                                letterSpacing: -2.6,
                              )),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(left: s(8), bottom: s(9)),
                        child:
                        _eyebrow('КГ', color: _Zal.muted, size: s(10)),
                      ),
                    ],
                  ),
                  SizedBox(height: s(16)),
                  SizedBox(
                    height: 1,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _DashedLinePainter(
                        color: _Zal.muted.withValues(alpha: .35),
                      ),
                    ),
                  ),
                  SizedBox(height: s(14)),
                  Row(
                    children: [
                      Expanded(
                        child: _heroChip(
                          s,
                          '${snap.totalRecords}',
                          'ЗАПИСЕЙ',
                          Icons.bolt_rounded,
                          _Zal.blue,
                        ),
                      ),
                      SizedBox(width: s(8)),
                      Expanded(
                        child: _heroChip(
                          s,
                          '${snap.active.length}',
                          'УПРАЖН.',
                          Icons.fitness_center_rounded,
                          _Zal.sage,
                        ),
                      ),
                      SizedBox(width: s(8)),
                      Expanded(
                        child: _heroChip(
                          s,
                          snap.maxOneRm > 0
                              ? snap.maxOneRm.toStringAsFixed(0)
                              : '—',
                          '1RM КГ',
                          Icons.trending_up_rounded,
                          _Zal.forest,
                        ),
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

  Widget _heroChip(
      _Scale s, String value, String label, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: s(10), vertical: s(10)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(s(13)),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: s(12)),
              SizedBox(width: s(5)),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _labelStyle(size: s(7.5), spacing: .8),
                ),
              ),
            ],
          ),
          SizedBox(height: s(4)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _num(GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: s(19),
              fontWeight: FontWeight.w900,
              letterSpacing: -.6,
            )),
          ),
        ],
      ),
    );
  }

  Widget _volumeChart(_Scale s, List<MapEntry<DateTime, double>> days) {
    if (days.length < 2) {
      return const _EmptyState(
        title: 'Недостаточно данных',
        subtitle: 'Для построения графика нужны минимум две записи.',
      );
    }

    final maxValue = days.map((e) => e.value).fold<double>(0, math.max);
    final total = days.fold<double>(0, (a, b) => a + b.value);
    final spots = <FlSpot>[
      for (var i = 0; i < days.length; i++)
        FlSpot(i.toDouble(), days[i].value),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(s(15), s(16), s(15), s(13)),
      decoration: _surface(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _eyebrow('СИЛОВОЙ ОБЪЁМ'),
                    SizedBox(height: s(5)),
                    Text(
                      '${_fmtCompact(total)} кг',
                      style: _num(GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: s(22),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.8,
                      )),
                    ),
                  ],
                ),
              ),
              Container(
                width: s(36),
                height: s(36),
                decoration: BoxDecoration(
                  color: _Zal.sageSoft,
                  shape: BoxShape.circle,
                  border:
                  Border.all(color: _Zal.sage.withValues(alpha: .30)),
                ),
                child: Icon(Icons.show_chart_rounded,
                    color: _Zal.sage, size: s(17)),
              ),
            ],
          ),
          SizedBox(height: s(18)),
          SizedBox(
            height: s(150),
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
                minX: 0,
                maxX: (days.length - 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxValue > 0 ? maxValue / 3 : 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: _Zal.line,
                    strokeWidth: .8,
                    dashArray: [4, 4],
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: s(42),
                      getTitlesWidget: (value, meta) => Text(
                        _fmtCompact(value),
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: s(8),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: s(24),
                      interval:
                      math.max(1, (days.length / 4).ceil()).toDouble(),
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= days.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: EdgeInsets.only(top: s(8)),
                          child: Text(
                            _dateShort(days[index].key),
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: s(8),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: .35,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    gradient: LinearGradient(
                      colors: [_Zal.sage, _Zal.forest],
                    ),
                    shadow: Shadow(
                      color: _Zal.shadow.withValues(alpha: .18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                    dotData: FlDotData(
                      show: spots.length < 12,
                      getDotPainter: (_, __, ___, ____) =>
                          FlDotCirclePainter(
                            radius: 3.6,
                            color: _Zal.paper,
                            strokeWidth: 2.2,
                            strokeColor: _Zal.sage,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _Zal.sage.withValues(alpha: .20),
                          _Zal.sage.withValues(alpha: .06),
                          _Zal.sage.withValues(alpha: 0),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _Zal.forest,
                    tooltipRoundedRadius: 12,
                    tooltipPadding: EdgeInsets.symmetric(
                      horizontal: s(10),
                      vertical: s(8),
                    ),
                    getTooltipItems: (touched) => touched.map((spot) {
                      final index = spot.x.toInt();
                      return LineTooltipItem(
                        '${_fmtCompact(spot.y)} кг\n',
                        GoogleFonts.manrope(
                          color: _Zal.lime,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                        children: [
                          TextSpan(
                            text: index >= 0 && index < days.length
                                ? _dateLong(days[index].key)
                                : '',
                            style: GoogleFonts.inter(
                              color: _Zal.paper.withValues(alpha: .75),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bento(_Scale s, List<_MetricData> metrics) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: _featuredMetric(s, metrics[0])),
            SizedBox(width: s(9)),
            Expanded(flex: 2, child: _compactMetric(s, metrics[1])),
          ],
        ),
        SizedBox(height: s(9)),
        Row(
          children: [
            Expanded(flex: 2, child: _compactMetric(s, metrics[2])),
            SizedBox(width: s(9)),
            Expanded(flex: 3, child: _featuredMetric(s, metrics[3])),
          ],
        ),
      ],
    );
  }

  Widget _featuredMetric(_Scale s, _MetricData item) {
    return Container(
      height: s(136),
      padding: EdgeInsets.all(s(15)),
      decoration: _surface(
        radius: s(_cardR),
        borderColor: item.color.withValues(alpha: .28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            item.color.withValues(alpha: .13),
            item.color.withValues(alpha: .04),
            _Zal.paper,
          ],
          stops: const [0.0, 0.42, 1.0],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: s(30),
                height: s(30),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(s(9)),
                ),
                child: Icon(item.icon, color: item.color, size: s(16)),
              ),
              const Spacer(),
              _Diamond(size: 5, color: item.color),
            ],
          ),
          const Spacer(),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _num(GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: s(25),
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            )),
          ),
          SizedBox(height: s(3)),
          Text(item.label,
              style: _labelStyle(color: item.color, size: s(8))),
        ],
      ),
    );
  }

  Widget _compactMetric(_Scale s, _MetricData item) {
    return Container(
      height: s(136),
      padding: EdgeInsets.all(s(14)),
      decoration: _surface(radius: s(_cardR)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, color: item.color, size: s(17)),
          const Spacer(),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _num(GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: s(17),
              fontWeight: FontWeight.w900,
              letterSpacing: -.6,
            )),
          ),
          SizedBox(height: s(2)),
          Text(item.label,
              style: _labelStyle(color: item.color, size: s(7.5))),
          SizedBox(height: s(3)),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: s(8.5),
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordsShowcase(_Scale s, List<_RecordItem> records) {
    final featured = records.first;
    final rest = records.skip(1).take(3).toList();

    return Column(
      children: [
        _featuredRecord(s, featured),
        if (rest.isNotEmpty) SizedBox(height: s(9)),
        ...rest.map((r) => _compactRecord(s, r)),
      ],
    );
  }

  Widget _featuredRecord(_Scale s, _RecordItem item) {
    final exercise = item.exercise;
    final record = item.record;

    return GestureDetector(
      onTap: () => _openExercise(exercise),
      child: Container(
        padding: EdgeInsets.all(s(16)),
        decoration: _surface(
          radius: s(_cardR),
          borderColor: _Zal.gold.withValues(alpha: .35),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _Zal.gold.withValues(alpha: .15),
              _Zal.gold.withValues(alpha: .04),
              _Zal.paper,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _ExerciseImage(exercise: exercise, size: s(58)),
                Positioned(
                  top: -s(7),
                  right: -s(7),
                  child: Container(
                    padding: EdgeInsets.all(s(5)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _Zal.gold,
                      border:
                      Border.all(color: _Zal.paper, width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.gold.withValues(alpha: .35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(Icons.emoji_events_rounded,
                        color: _Zal.paper, size: s(11)),
                  ),
                ),
              ],
            ),
            SizedBox(width: s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('ЛИЧНЫЙ РЕКОРД',
                      color: _Zal.gold, size: s(8)),
                  SizedBox(height: s(4)),
                  Text(
                    exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: s(15),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.3,
                    ),
                  ),
                  SizedBox(height: s(4)),
                  Text(
                    'Установлен ${_dateLong(record.date)}',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: s(10),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: s(10)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [_Zal.gold, _Zal.peach],
                  ).createShader(bounds),
                  child: Text(
                    record.estimated1RM.toStringAsFixed(0),
                    style: _num(GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: s(28),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    )),
                  ),
                ),
                _eyebrow('КГ 1RM', color: _Zal.gold, size: s(8)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactRecord(_Scale s, _RecordItem item) {
    final exercise = item.exercise;
    final record = item.record;

    return GestureDetector(
      onTap: () => _openExercise(exercise),
      child: Container(
        margin: EdgeInsets.only(bottom: s(8)),
        padding: EdgeInsets.all(s(12)),
        decoration: _surface(radius: s(15), shadow: false),
        child: Row(
          children: [
            _ExerciseImage(exercise: exercise, size: s(44)),
            SizedBox(width: s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: s(13),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: s(3)),
                  Text(
                    _dateLong(record.date),
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: s(9),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: s(8)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${record.estimated1RM.toStringAsFixed(0)} кг',
                  style: _num(GoogleFonts.manrope(
                    color: _Zal.sage,
                    fontSize: s(16),
                    fontWeight: FontWeight.w900,
                  )),
                ),
                _eyebrow('1RM', color: _Zal.muted, size: s(7.5)),
              ],
            ),
            SizedBox(width: s(6)),
            Icon(Icons.chevron_right_rounded,
                color: _Zal.muted, size: s(18)),
          ],
        ),
      ),
    );
  }

  Widget _insightFooter(_Scale s, _Snapshot snap) {
    final text = snap.active.isEmpty
        ? 'Начни тренировочную историю — здесь появится аналитика твоей формы.'
        : 'В истории ${snap.active.length} '
        '${_plural(snap.active.length, 'упражнение', 'упражнения', 'упражнений')} '
        'и ${snap.totalRecords} '
        '${_plural(snap.totalRecords, 'запись', 'записи', 'записей')}. '
        'Продолжай фиксировать результаты.';

    return Container(
      padding: EdgeInsets.all(s(16)),
      decoration: _surface(),
      child: Row(
        children: [
          Container(
            width: s(36),
            height: s(36),
            decoration: BoxDecoration(
              color: _Zal.sageSoft,
              borderRadius: BorderRadius.circular(s(11)),
              border:
              Border.all(color: _Zal.sage.withValues(alpha: .25)),
            ),
            child: Icon(Icons.insights_rounded,
                color: _Zal.sage, size: s(17)),
          ),
          SizedBox(width: s(12)),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: s(10.5),
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // УПРАЖНЕНИЯ
  // ══════════════════════════════════════════════════════════

  Widget _exercises(_Scale s, FitnessProvider p, _Snapshot snap) {
    final list = snap.active.where((e) {
      if (_query.isEmpty) return true;
      return e.name.toLowerCase().contains(_query) ||
          e.muscleGroups
              .any((m) => m.displayName.toLowerCase().contains(_query));
    }).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(6), s(18), s(32)),
      children: [
        _SectionHeader(
          title: 'Твоя база',
          subtitle: '${snap.active.length} '
              '${_plural(snap.active.length, 'упражнение', 'упражнения', 'упражнений')} '
              'с историей',
          trailing: _PillBadge(text: '${snap.active.length}'),
        ),
        SizedBox(height: s(14)),
        _searchField(s),
        SizedBox(height: s(12)),
        if (snap.active.isEmpty)
          const _EmptyState(
            title: 'История пока пуста',
            subtitle:
            'После первой тренировки здесь появятся упражнения и их прогресс.',
          )
        else if (list.isEmpty)
          const _EmptyState(
            title: 'Ничего не найдено',
            subtitle: 'Попробуй другое название или мышечную группу.',
            icon: Icons.search_off_rounded,
          )
        else
          ...list.map((e) => _exerciseRow(s, p, e, snap.of(e.id))),
      ],
    );
  }

  Widget _searchField(_Scale s) {
    return Container(
      decoration: _surface(radius: s(13), shadow: false),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(
          color: _Zal.ink,
          fontSize: s(12.5),
          fontWeight: FontWeight.w600,
        ),
        cursorColor: _Zal.sage,
        decoration: InputDecoration(
          hintText: 'Найти упражнение...',
          hintStyle:
          GoogleFonts.inter(color: _Zal.muted, fontSize: s(12)),
          prefixIcon: Icon(Icons.search_rounded,
              color: _Zal.sage, size: s(18)),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
            onPressed: () => _searchController.clear(),
            icon: Icon(Icons.close_rounded,
                color: _Zal.muted, size: s(16)),
          )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: s(14)),
        ),
      ),
    );
  }

  Widget _exerciseRow(
      _Scale s,
      FitnessProvider p,
      Exercise e,
      List<ProgressRecord> progress,
      ) {
    final summary = p.getExerciseDetailedSummary(e.id);
    final format = e.resolveFormat();
    final accent = _exerciseColor(e);
    final primary = _primaryOf(format, summary);
    final values = progress.map((r) => _recordValue(format, r)).toList();

    return GestureDetector(
      onTap: () => _openExercise(e),
      child: Container(
        margin: EdgeInsets.only(bottom: s(9)),
        child: Stack(
          children: [
            Container(
              padding:
              EdgeInsets.fromLTRB(s(15), s(13), s(13), s(13)),
              decoration: _surface(radius: s(17)),
              child: Column(
                children: [
                  Row(
                    children: [
                      _ExerciseImage(exercise: e, size: s(48)),
                      SizedBox(width: s(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: s(13),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.2,
                              ),
                            ),
                            SizedBox(height: s(5)),
                            Row(
                              children: [
                                Text(
                                  '${format.emoji} ${format.shortName}',
                                  style: GoogleFonts.inter(
                                    color: _Zal.blue,
                                    fontSize: s(9),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(width: s(7)),
                                Container(
                                  width: 3,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: _Zal.muted,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: s(7)),
                                Flexible(
                                  child: Text(
                                    '${summary.totalWorkouts} '
                                        '${_plural(summary.totalWorkouts, 'тренировка', 'тренировки', 'тренировок')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: s(9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: s(8)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _fmtPrimary(primary.value, primary.unit),
                            style: _num(GoogleFonts.manrope(
                              color: accent,
                              fontSize: s(18),
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.7,
                            )),
                          ),
                          _eyebrow(primary.unit, size: s(7.5)),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: s(12)),
                  Container(height: 1, color: _Zal.line),
                  SizedBox(height: s(10)),
                  Row(
                    children: [
                      Expanded(
                          child: _sparkline(s, values, accent)),
                      SizedBox(width: s(12)),
                      Text(
                        '${progress.length} '
                            '${_plural(progress.length, 'ЗАПИСЬ', 'ЗАПИСИ', 'ЗАПИСЕЙ')}',
                        style:
                        _labelStyle(size: s(8), spacing: .7),
                      ),
                      SizedBox(width: s(5)),
                      Icon(Icons.arrow_forward_rounded,
                          color: _Zal.muted, size: s(14)),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: s(13),
              bottom: s(13),
              width: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .75),
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sparkline(_Scale s, List<double> values, Color color) {
    if (values.length < 2) {
      return Row(
        children: [
          Container(
            width: s(5),
            height: s(5),
            decoration:
            BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: s(6)),
          Flexible(
            child: Text(
              'Мало точек для графика',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: s(9)),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      height: s(30),
      child: CustomPaint(
        painter: _SparklinePainter(values: values, color: color),
        size: Size.infinite,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ОБЪЁМ
  // ══════════════════════════════════════════════════════════

  double _metricValue(ExerciseTonnageInfo info) {
    switch (_volumeMetric) {
      case 'km':
        return info.byMetric['km'] ?? 0;
      case 'rounds':
        return info.byMetric['rounds'] ?? 0;
      case 'sec':
        return info.byMetric['sec'] ?? 0;
      case 'reps':
        return info.byMetric['reps'] ?? 0;
      default:
        return info.totalVolume;
    }
  }

  String get _metricLabel => switch (_volumeMetric) {
    'km' => 'КИЛОМЕТРЫ',
    'rounds' => 'РАУНДЫ',
    'sec' => 'ВРЕМЯ',
    'reps' => 'ПОВТОРЕНИЯ',
    _ => 'КИЛОГРАММЫ',
  };

  Widget _volume(_Scale s, FitnessProvider p, _Snapshot snap) {
    final entries = snap.tonnage.entries
        .where((e) => _metricValue(e.value) > 0)
        .toList()
      ..sort((a, b) =>
          _metricValue(b.value).compareTo(_metricValue(a.value)));

    final total =
    entries.fold<double>(0, (sum, e) => sum + _metricValue(e.value));

    Exercise findExercise(String id) => p.exercises.firstWhere(
          (e) => e.id == id,
      orElse: () => Exercise(id: '', name: 'Удалено'),
    );

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(6), s(18), s(32)),
      children: [
        const _SectionHeader(
          title: 'Тренировочный объём',
          subtitle: 'Распределение выполненной работы',
        ),
        SizedBox(height: s(14)),
        _volumeHero(s, total, entries.length),
        SizedBox(height: s(18)),
        _eyebrow('ВЫБЕРИ МЕТРИКУ'),
        SizedBox(height: s(9)),
        _metricSelector(s),
        SizedBox(height: s(20)),
        if (entries.isEmpty)
          const _EmptyState(
            title: 'Нет данных по этой метрике',
            subtitle:
            'Выбери другую метрику или добавь результаты тренировок.',
          )
        else ...[
          _podium(s, entries.take(3).toList(), findExercise),
          if (entries.length > 3) ...[
            SizedBox(height: s(20)),
            _SectionHeader(
              title: 'Остальные',
              trailing: _PillBadge(text: _metricLabel),
            ),
            SizedBox(height: s(12)),
            ...entries.skip(3).toList().asMap().entries.map((indexed) {
              final entry = indexed.value;
              final value = _metricValue(entry.value);
              final maxValue = _metricValue(entries.first.value);
              return _volumeRow(
                s,
                indexed.key + 4,
                findExercise(entry.key),
                value,
                maxValue > 0 ? value / maxValue : 0,
              );
            }),
          ],
        ],
      ],
    );
  }

  Widget _volumeHero(_Scale s, double total, int count) {
    return Container(
      padding: EdgeInsets.all(s(18)),
      decoration: _surface(
        radius: s(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Zal.paper, _Zal.sageSoft],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _eyebrow('СУММАРНАЯ РАБОТА'),
              const Spacer(),
              _PillBadge(
                text:
                '$count ${_plural(count, 'УПР.', 'УПР.', 'УПР.')}',
              ),
            ],
          ),
          SizedBox(height: s(12)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                colors: [_Zal.forest, _Zal.sage],
              ).createShader(bounds),
              child: Text(
                _fmtCompact(total),
                style: _num(GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: s(44),
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2.2,
                  height: 1,
                )),
              ),
            ),
          ),
          SizedBox(height: s(6)),
          _Ornament(
              width: s(40), color: _Zal.sage.withValues(alpha: .45)),
          SizedBox(height: s(8)),
          _eyebrow(_metricLabel, color: _Zal.muted, size: s(9)),
        ],
      ),
    );
  }

  Widget _metricSelector(_Scale s) {
    const options = [
      ('tonnage', 'КГ'),
      ('km', 'КМ'),
      ('rounds', 'РАУНДЫ'),
      ('sec', 'ВРЕМЯ'),
      ('reps', 'ПОВТ.'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: options.map((option) {
          final selected = _volumeMetric == option.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _volumeMetric = option.$1);
            },
            child: AnimatedContainer(
              duration:
              Duration(milliseconds: _reduceMotion ? 0 : 200),
              margin: EdgeInsets.only(right: s(7)),
              padding: EdgeInsets.symmetric(
                  horizontal: s(14), vertical: s(10)),
              decoration: BoxDecoration(
                color: selected ? _Zal.lime : _Zal.paper,
                borderRadius: BorderRadius.circular(s(_chipR)),
                border: Border.all(
                  color: selected
                      ? _Zal.sage.withValues(alpha: .45)
                      : _Zal.line,
                ),
                boxShadow: selected
                    ? [
                  BoxShadow(
                    color:
                    _Zal.lime.withValues(alpha: .55),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
                    : null,
              ),
              child: Text(
                option.$2,
                style: _labelStyle(
                  color:
                  selected ? _Zal.forest : _Zal.muted,
                  size: s(9),
                  spacing: .5,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _podium(
      _Scale s,
      List<MapEntry<String, ExerciseTonnageInfo>> top,
      Exercise Function(String) findExercise,
      ) {
    final first = top.isNotEmpty ? top[0] : null;
    final second = top.length > 1 ? top[1] : null;
    final third = top.length > 2 ? top[2] : null;
    final maxValue =
    first != null ? _metricValue(first.value) : 0.0;

    return SizedBox(
      height: s(255),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(
              child: _podiumColumn(
                s,
                2,
                findExercise(second.key),
                _metricValue(second.value),
                .70,
                _Zal.silver,
              ),
            ),
          SizedBox(width: s(6)),
          if (first != null)
            Expanded(
              child: _podiumColumn(
                s,
                1,
                findExercise(first.key),
                maxValue,
                1.0,
                _Zal.gold,
              ),
            ),
          SizedBox(width: s(6)),
          if (third != null)
            Expanded(
              child: _podiumColumn(
                s,
                3,
                findExercise(third.key),
                _metricValue(third.value),
                .55,
                _Zal.bronze,
              ),
            ),
        ],
      ),
    );
  }

  Widget _podiumColumn(
      _Scale s,
      int rank,
      Exercise exercise,
      double value,
      double heightFactor,
      Color medal,
      ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (rank == 1)
          Icon(Icons.emoji_events_rounded,
              color: medal, size: s(18)),
        SizedBox(height: s(6)),
        _ExerciseImage(exercise: exercise, size: s(42)),
        SizedBox(height: s(8)),
        SizedBox(
          height: s(28),
          child: Text(
            exercise.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: s(10),
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
        ),
        SizedBox(height: s(4)),
        Text(
          _fmtCompact(value),
          style: _num(GoogleFonts.manrope(
            color: medal,
            fontSize: s(16),
            fontWeight: FontWeight.w900,
            letterSpacing: -.5,
          )),
        ),
        SizedBox(height: s(8)),
        Container(
          width: double.infinity,
          height: s(112) * heightFactor,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                medal.withValues(alpha: .26),
                medal.withValues(alpha: .05),
              ],
            ),
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(s(12))),
            border: Border.all(
                color: medal.withValues(alpha: .45),
                width: 1.4),
          ),
          alignment: Alignment.topCenter,
          padding: EdgeInsets.only(top: s(8)),
          child: Container(
            width: s(22),
            height: s(22),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medal,
              boxShadow: [
                BoxShadow(
                  color: medal.withValues(alpha: .30),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: GoogleFonts.manrope(
                color: _onColor(medal),
                fontSize: s(11),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _volumeRow(_Scale s, int rank, Exercise exercise,
      double value, double ratio) {
    final color =
    exercise.id.isEmpty ? _Zal.muted : _exerciseColor(exercise);

    return Container(
      margin: EdgeInsets.only(bottom: s(8)),
      padding: EdgeInsets.all(s(12)),
      decoration: _surface(radius: s(15), shadow: false),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: s(22),
                child: Text(
                  rank.toString().padLeft(2, '0'),
                  style: _num(GoogleFonts.manrope(
                    color: _Zal.muted,
                    fontSize: s(12),
                    fontWeight: FontWeight.w900,
                  )),
                ),
              ),
              if (exercise.id.isNotEmpty)
                _ExerciseImage(
                    exercise: exercise, size: s(38))
              else
                Container(
                  width: s(38),
                  height: s(38),
                  decoration: BoxDecoration(
                    color: _Zal.paperAlt,
                    borderRadius:
                    BorderRadius.circular(s(10)),
                  ),
                  child: Icon(
                      Icons.fitness_center_rounded,
                      color: _Zal.muted,
                      size: 16),
                ),
              SizedBox(width: s(11)),
              Expanded(
                child: Text(
                  exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: s(12),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: s(8)),
              Text(
                _fmtCompact(value),
                style: _num(GoogleFonts.manrope(
                  color: color,
                  fontSize: s(15),
                  fontWeight: FontWeight.w900,
                )),
              ),
            ],
          ),
          SizedBox(height: s(9)),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: s(4), color: _Zal.track),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    height: s(4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // МЫШЦЫ
  // ══════════════════════════════════════════════════════════

  double _muscleScore(MuscleTonnageInfo? stats) {
    if (stats == null) return 0;
    return stats.totalVolume +
        (stats.byMetric['km'] ?? 0) * 1000 +
        (stats.byMetric['rounds'] ?? 0) * 100 +
        (stats.byMetric['sec'] ?? 0);
  }

  Widget _muscles(_Scale s, _Snapshot snap) {
    final muscleMap = snap.muscles;

    final muscles = MuscleGroup.values
        .where((m) => m != MuscleGroup.fullBody)
        .where((m) => _muscleScore(muscleMap[m]) > 0)
        .toList()
      ..sort((a, b) => _muscleScore(muscleMap[b])
          .compareTo(_muscleScore(muscleMap[a])));

    final maxScore = muscles.isEmpty
        ? 0.0
        : _muscleScore(muscleMap[muscles.first]);
    final totalWorkouts = muscles.fold<int>(
      0,
          (sum, m) => sum + (muscleMap[m]?.totalWorkouts ?? 0),
    );

    final slices = muscles
        .map((m) => _Slice(
      m.displayName,
      m.emoji,
      m.color,
      _muscleScore(muscleMap[m]),
    ))
        .toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(6), s(18), s(32)),
      children: [
        const _SectionHeader(
          title: 'Мышечный баланс',
          subtitle: 'Распределение тренировочной нагрузки',
        ),
        SizedBox(height: s(14)),
        _muscleHero(s, muscles.length, totalWorkouts),
        SizedBox(height: s(18)),
        if (muscles.isEmpty)
          const _EmptyState(
            title: 'Пока нет распределения нагрузки',
            subtitle:
            'Заверши тренировку, чтобы увидеть активность мышечных групп.',
          )
        else ...[
          Container(
            padding: EdgeInsets.fromLTRB(s(12), s(16), s(12), s(14)),
            decoration: _surface(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                  EdgeInsets.symmetric(horizontal: s(6)),
                  child: Row(
                    children: [
                      _eyebrow('ДОЛЯ НАГРУЗКИ'),
                      const Spacer(),
                      Text(
                        'нажми на сектор',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: s(9),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: s(10)),
                _BalanceDonut(
                  slices: slices,
                  caption: 'АКТИВНЫХ ГРУПП',
                  reduce: _reduceMotion,
                ),
              ],
            ),
          ),
          SizedBox(height: s(20)),
          _SectionHeader(
            title: 'Детально',
            trailing: _PillBadge(text: 'ALL TIME'),
          ),
          SizedBox(height: s(12)),
          ...muscles.asMap().entries.map((entry) {
            final muscle = entry.value;
            final stats = muscleMap[muscle]!;
            final ratio = maxScore > 0
                ? _muscleScore(stats) / maxScore
                : 0.0;
            return _muscleRow(
                s, entry.key + 1, muscle, stats, ratio);
          }),
        ],
      ],
    );
  }

  Widget _muscleHero(_Scale s, int muscleCount, int workouts) {
    return Container(
      padding: EdgeInsets.all(s(18)),
      decoration: _surface(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _eyebrow('АНАЛИЗ НАГРУЗКИ'),
          SizedBox(height: s(14)),
          Row(
            children: [
              Expanded(
                child: _heroMetric(s, '$muscleCount',
                    'АКТИВНЫХ ГРУПП', _Zal.sage),
              ),
              Container(
                  height: s(38), width: 1, color: _Zal.line),
              SizedBox(width: s(16)),
              Expanded(
                child: _heroMetric(
                    s, '$workouts', 'ЗАПИСЕЙ', _Zal.blue),
              ),
            ],
          ),
          SizedBox(height: s(14)),
          Container(height: 1, color: _Zal.line),
          SizedBox(height: s(12)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded,
                  color: _Zal.muted, size: 15),
              SizedBox(width: s(7)),
              Expanded(
                child: Text(
                  'Нагрузка учитывает доступные метрики. Разные единицы '
                      'не являются прямым сравнением силы мышц.',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: s(9),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(
      _Scale s, String value, String label, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: _num(GoogleFonts.manrope(
            color: color,
            fontSize: s(24),
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          )),
        ),
        SizedBox(height: s(3)),
        _eyebrow(label, size: s(8), spacing: .8),
      ],
    );
  }

  Widget _muscleRow(
      _Scale s,
      int rank,
      MuscleGroup muscle,
      MuscleTonnageInfo stats,
      double ratio,
      ) {
    final color = muscle.color;

    return Container(
      margin: EdgeInsets.only(bottom: s(10)),
      padding: EdgeInsets.all(s(14)),
      decoration: _surface(radius: s(18)),
      child: Row(
        children: [
          SizedBox(
            width: s(42),
            height: s(42),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(s(42), s(42)),
                  painter: _RadialRingPainter(
                    progress: ratio,
                    color: color,
                    trackColor: _Zal.track,
                    strokeWidth: s(4),
                  ),
                ),
                Text(muscle.emoji,
                    style: TextStyle(
                        fontSize: s(16), height: 1)),
              ],
            ),
          ),
          SizedBox(width: s(13)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  muscle.displayName,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: s(14),
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.3,
                  ),
                ),
                SizedBox(height: s(5)),
                Wrap(
                  spacing: s(6),
                  runSpacing: s(4),
                  children: [
                    if (stats.totalVolume > 0)
                      _muscleChip(
                          s,
                          '${_fmtCompact(stats.totalVolume)} кг',
                          _Zal.sage),
                    if ((stats.byMetric['km'] ?? 0) > 0)
                      _muscleChip(
                        s,
                        '${_fmtDecimal(stats.byMetric['km']!, 1)} км',
                        _Zal.blue,
                      ),
                    if ((stats.byMetric['rounds'] ?? 0) > 0)
                      _muscleChip(
                        s,
                        '${stats.byMetric['rounds']!.toStringAsFixed(0)} р.',
                        _Zal.yellow,
                      ),
                    if ((stats.byMetric['sec'] ?? 0) > 0)
                      _muscleChip(s,
                          _fmtDur(stats.byMetric['sec']!), _Zal.peach),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: s(10)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(ratio * 100).round()}%',
                style: _num(GoogleFonts.manrope(
                  color: color,
                  fontSize: s(18),
                  fontWeight: FontWeight.w900,
                )),
              ),
              Text(
                '${stats.totalWorkouts} '
                    '${_plural(stats.totalWorkouts, 'ЗАПИСЬ', 'ЗАПИСИ', 'ЗАПИСЕЙ')}',
                style: _labelStyle(size: s(7.5), spacing: .5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _muscleChip(_Scale s, String text, Color color) {
    return Container(
      padding:
      EdgeInsets.symmetric(horizontal: s(7), vertical: s(4)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(s(6)),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: color,
          fontSize: s(9),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // НАВИГАЦИЯ
  // ══════════════════════════════════════════════════════════

  Color _exerciseColor(Exercise exercise) =>
      exercise.muscleGroups.isNotEmpty
          ? exercise.muscleGroups.first.color
          : _Zal.sage;

  void _openExercise(Exercise exercise) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(exercise: exercise),
      ),
    );
  }

  void _showSearch() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SearchSheet(
        onSelect: (exercise) {
          Navigator.pop(ctx);
          _openExercise(exercise);
        },
      ),
    );
  }
}

// ============================================================
// МЕЛКИЕ EDITORIAL-ЭЛЕМЕНТЫ
// ============================================================

class _Diamond extends StatelessWidget {
  final double size;
  final Color color;

  const _Diamond({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color color;

  const _Ornament({required this.width, required this.color});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: width, height: 1, color: color),
      const SizedBox(width: 6),
      _Diamond(size: 4, color: color),
      const SizedBox(width: 6),
      Container(width: width * .45, height: 1, color: color),
    ],
  );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const _SectionHeader(
      {required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Container(height: 1, color: _Zal.line)),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String text;

  const _PillBadge({required this.text});

  @override
  Widget build(BuildContext context) => Container(
    padding:
    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: _Zal.sageSoft,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: _labelStyle(
          color: _Zal.sage, size: 8.5, spacing: .8),
    ),
  );
}

class _LinkBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _eyebrow(label, size: 9, spacing: 1),
        const SizedBox(width: 4),
        Icon(Icons.arrow_forward_rounded,
            color: _Zal.sage, size: 13),
      ],
    ),
  );
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final double size;
  final bool filled;
  final VoidCallback onTap;

  const _CircleBtn({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? null : _Zal.paper,
        shape: CircleBorder(
          side: BorderSide(
            color: filled
                ? _Zal.sage.withValues(alpha: .45)
                : _Zal.sage.withValues(alpha: .32),
          ),
        ),
        child: Ink(
          decoration: filled
              ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withValues(alpha: .28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          )
              : null,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                size: size * .46,
                color: filled ? _Zal.lime : _Zal.forest,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseDot extends StatelessWidget {
  final AnimationController animation;
  final bool reduce;
  final Color color;
  final double size;

  const _PulseDot({
    required this.animation,
    required this.reduce,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (_, __) {
      final t = reduce ? .5 : animation.value;
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .18 + .2 * t),
              blurRadius: 4 + 5 * t,
              spreadRadius: .5 + t,
            ),
          ],
        ),
      );
    },
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 4,
    decoration: BoxDecoration(
      color: _Zal.line,
      borderRadius: BorderRadius.circular(5),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _EmptyState({
    required this.title,
    required this.subtitle,
    this.icon = Icons.insights_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: _Zal.sage.withValues(alpha: .55),
        radius: 18,
      ),
      child: Container(
        width: double.infinity,
        padding:
        const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _Zal.sageSoft,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color: _Zal.sage.withValues(alpha: .22)),
              ),
              child: Icon(icon, color: _Zal.sage, size: 21),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 10.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ПОНЧИК БАЛАНСА
// ============================================================

class _Slice {
  final String label;
  final String emoji;
  final Color color;
  final double value;

  const _Slice(this.label, this.emoji, this.color, this.value);
}

class _Arc {
  final _Slice slice;
  final double f0;
  final double f1;

  const _Arc(this.slice, this.f0, this.f1);
}

class _DonutLabel {
  final _Slice slice;
  final int pct;
  final double angle;
  final bool right;
  final double anchorR;
  double y;

  _DonutLabel(
      this.slice, this.pct, this.angle, this.right, this.anchorR, this.y);
}

List<int> _exactPcts(List<double> values, double total) {
  if (total <= 0 || values.isEmpty) {
    return List.filled(values.length, 0);
  }
  final base = values.map((v) => (v * 100) ~/ total).toList();
  var rem = 100 - base.fold<int>(0, (a, b) => a + b);
  final order = List.generate(values.length, (i) => i)
    ..sort((a, b) {
      final ra = (values[a] * 100) % total;
      final rb = (values[b] * 100) % total;
      return rb.compareTo(ra);
    });
  for (var k = 0; k < order.length && rem > 0; k++) {
    base[order[k]]++;
    rem--;
  }
  return base;
}

List<_Slice> _prepareSlices(List<_Slice> slices,
    {int minPct = _donutMinPct}) {
  final sorted = [...slices]
    ..sort((a, b) => b.value.compareTo(a.value));
  final total = sorted.fold<double>(0, (a, b) => a + b.value);
  if (total <= 0) return sorted;

  final keep = <_Slice>[];
  var rest = 0.0;
  for (final s in sorted) {
    final pct = s.value * 100 / total;
    if (pct >= minPct || keep.length < 2) {
      keep.add(s);
    } else {
      rest += s.value;
    }
  }
  if (rest > 0) {
    final i = keep.indexWhere((e) => e.label == 'Прочее');
    if (i >= 0) {
      keep[i] = _Slice('Прочее', '✨', _Zal.muted,
          keep[i].value + rest);
    } else {
      keep.add(_Slice('Прочее', '✨', _Zal.muted, rest));
    }
  }
  return keep..sort((a, b) => b.value.compareTo(a.value));
}

List<_Arc> _arcsOf(List<_Slice> chart) {
  final total = chart.fold<double>(0, (a, b) => a + b.value);
  final denom = total == 0 ? 1.0 : total;
  final arcs = <_Arc>[];
  var acc = 0.0;
  for (final s in chart) {
    final f0 = acc / denom;
    acc += s.value;
    arcs.add(_Arc(s, f0, acc / denom));
  }
  return arcs;
}

class _BalanceDonut extends StatefulWidget {
  final List<_Slice> slices;
  final String caption;
  final bool reduce;

  const _BalanceDonut({
    required this.slices,
    required this.caption,
    this.reduce = false,
  });

  @override
  State<_BalanceDonut> createState() => _BalanceDonutState();
}

class _BalanceDonutState extends State<_BalanceDonut> {
  String? _selected;

  void _toggle(String label) {
    HapticFeedback.selectionClick();
    setState(() =>
    _selected = _selected == label ? null : label);
  }

  void _onTap(Offset local, double d, double ringW,
      List<_Arc> arcs) {
    final v = local - Offset(d / 2, d / 2);
    final r = v.distance;
    final midR = d / 2 - 2 - ringW / 2;
    if (r < midR - ringW / 2 - 4 ||
        r > midR + ringW / 2 + 8) {
      if (_selected != null) {
        setState(() => _selected = null);
      }
      return;
    }
    var deg =
        math.atan2(v.dy, v.dx) * 180 / math.pi + 90;
    var a = deg % 360;
    if (a < 0) a += 360;
    final f = a / 360;
    for (final arc in arcs) {
      if (f >= arc.f0 && f < arc.f1) {
        _toggle(arc.slice.label);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final chart = _prepareSlices(widget.slices);
    if (chart.isEmpty) return const SizedBox.shrink();

    final total =
    chart.fold<double>(0, (a, b) => a + b.value);
    final pcts =
    _exactPcts(chart.map((e) => e.value).toList(), total);
    final arcs = _arcsOf(chart);
    final sel = (_selected != null &&
        chart.any((e) => e.label == _selected))
        ? _selected
        : null;

    return LayoutBuilder(builder: (ctx, cons) {
      final w = cons.maxWidth;
      final d = math.min(
          _donutMaxD,
          math.max(
              140.0, w - 2 * (_donutLabelW + 4)));
      final ringW =
      (d * .16).clamp(18.0, 34.0);
      final outerR = d / 2 - 2;
      final midR = outerR - ringW / 2;
      final sideAvail = (w - d) / 2;
      final labelW = math.max(
          44.0, math.min(_donutLabelW, sideAvail - 6));
      final sideGap =
      math.max(2.0, sideAvail - labelW - 2);
      final boxH = math.max(d + 84,
          chart.length * _labelStep + 40)
          .toDouble();
      final cx = w / 2;
      final cy = boxH / 2;
      final edgeR = cx + outerR + sideGap;
      final edgeL = cx - outerR - sideGap;

      final labels = <_DonutLabel>[];
      for (var i = 0; i < arcs.length; i++) {
        final a = arcs[i];
        final mid = (a.f0 + a.f1) / 2;
        final rad =
            (-90 + 360 * mid) * math.pi / 180;
        final right = math.cos(rad) >= 0;
        final anchorR =
            outerR + 5 + (sel == a.slice.label ? 3 : 0);
        final y = cy +
            math.sin(rad) * (outerR + 14);
        labels.add(
          _DonutLabel(
              a.slice, pcts[i], rad, right, anchorR, y),
        );
      }

      for (final side in [true, false]) {
        final list = labels
            .where((l) => l.right == side)
            .toList()
          ..sort((a, b) => a.y.compareTo(b.y));
        var prev = -1e9;
        for (final l in list) {
          var y = l.y;
          if (y < 22) y = 22;
          if (y < prev + _labelStep) {
            y = prev + _labelStep;
          }
          l.y = y;
          prev = y;
        }
        var next = boxH - 22;
        for (var i = list.length - 1; i >= 0; i--) {
          if (list[i].y > next) list[i].y = next;
          next = list[i].y - _labelStep;
        }
      }

      final centerW = (midR - ringW / 2) * 2 * .94;
      final selIdx = sel == null
          ? -1
          : chart.indexWhere((e) => e.label == sel);
      final selSlice =
      selIdx >= 0 ? chart[selIdx] : null;
      final selPct = selIdx >= 0 ? pcts[selIdx] : null;

      return SizedBox(
        width: w,
        height: boxH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: cx - d / 2,
              top: cy - d / 2,
              width: d,
              height: d,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (det) =>
                    _onTap(det.localPosition, d, ringW, arcs),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(chart.length),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(
                      milliseconds:
                      widget.reduce ? 0 : 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, __) => CustomPaint(
                    painter: _DonutPainter(
                      arcs: arcs,
                      progress: t,
                      ringW: ringW,
                      selected: sel,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DonutLeadersPainter(
                    labels: labels,
                    cx: cx,
                    cy: cy,
                    edgeR: edgeR,
                    edgeL: edgeL,
                    selected: sel,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Center(
                child: SizedBox(
                  width: centerW,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (sel != null) {
                        HapticFeedback.selectionClick();
                        setState(() => _selected = null);
                      }
                    },
                    child: _center(selSlice, selPct),
                  ),
                ),
              ),
            ),
            for (final l in labels)
              Positioned(
                left: l.right
                    ? edgeR
                    : edgeL - labelW,
                top: l.y - 15,
                width: labelW,
                child: _labelRow(l, sel),
              ),
          ],
        ),
      );
    });
  }

  Widget _center(_Slice? s, int? pct) {
    return AnimatedSwitcher(
      duration: Duration(
          milliseconds: widget.reduce ? 0 : 220),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: .92, end: 1.0).animate(a),
          child: c,
        ),
      ),
      child: Column(
        key: ValueKey(s?.label ?? 'total'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (s != null) ...[
            Text(s.emoji,
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 3),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              s != null
                  ? '$pct%'
                  : '${widget.slices.length}',
              style: _num(GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: s != null ? 30 : 34,
                fontWeight: FontWeight.w900,
                height: 1,
                letterSpacing: -1.4,
              )),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s != null
                ? s.label.toUpperCase()
                : widget.caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: _labelStyle(size: 9, spacing: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _labelRow(_DonutLabel l, String? sel) {
    final selected = sel == l.slice.label;
    final dim = sel != null && !selected;

    final dot = Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: l.slice.color,
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: _Zal.ink, width: 1.5)
            : null,
      ),
    );

    final text = Expanded(
      child: Column(
        crossAxisAlignment: l.right
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            l.slice.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.ink,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '${l.pct}%',
            maxLines: 1,
            style: _num(GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            )),
          ),
        ],
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(l.slice.label),
      child: AnimatedOpacity(
        duration: Duration(
            milliseconds: widget.reduce ? 0 : 200),
        opacity: dim ? .40 : 1,
        child: Row(
          children: [
            if (l.right) dot,
            if (l.right) const SizedBox(width: 6),
            text,
            if (!l.right) const SizedBox(width: 6),
            if (!l.right) dot,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PAINTERS
// ============================================================

class _PaperWashPainter extends CustomPainter {
  final bool isDark;
  _PaperWashPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    _wash(
        canvas,
        Offset(size.width * .92, -size.height * .04),
        size.width * .62,
        _Zal.lime.withValues(alpha: .16));
    _wash(
        canvas,
        Offset(-size.width * .12, size.height * .38),
        size.width * .66,
        _Zal.sage.withValues(alpha: .05));
    _wash(
        canvas,
        Offset(size.width * .95, size.height * .92),
        size.width * .55,
        _Zal.blue.withValues(alpha: .04));
  }

  void _wash(
      Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(
            Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _PaperWashPainter old) =>
      old.isDark != isDark;
}

class _HeroSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _HeroSparklinePainter(
      {required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxValue = values.reduce(math.max);
    if (maxValue <= 0) return;

    final path = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height -
          (values[i] / maxValue) * (size.height * .85);
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: .14),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: .30)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroSparklinePainter old) =>
      old.color != color || !identical(old.values, values);
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _SparklinePainter(
      {required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = maxValue - minValue;

    double yOf(double v) {
      final n = range == 0 ? .5 : (v - minValue) / range;
      return size.height - 4 - n * (size.height - 8);
    }

    final path = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = yOf(values[i]);
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: .16),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    final last = Offset(size.width, yOf(values.last));
    canvas.drawCircle(
      last,
      3.4,
      Paint()
        ..color = color.withValues(alpha: .22)
        ..maskFilter =
        const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(last, 3, Paint()..color = color);
    canvas.drawCircle(
      last,
      3,
      Paint()
        ..color = _Zal.paper
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.color != color || !identical(old.values, values);
}

class _RadialRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  _RadialRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect =
    Rect.fromCircle(center: center, radius: radius);
    final sweep =
        2 * math.pi * progress.clamp(0.0, 1.0);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (sweep <= 0) return;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: .18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.7
        ..strokeCap = StrokeCap.round
        ..maskFilter =
        const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter old) =>
      old.progress != progress ||
          old.color != color ||
          old.trackColor != trackColor ||
          old.strokeWidth != strokeWidth;
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dash;
  final double gap;

  _DashedLinePainter(
      {required this.color, this.dash = 5, this.gap = 4});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
          Offset(x, .5), Offset(x + dash, .5), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) =>
      old.color != color;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
    this.dash = 6,
    this.gap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length =
        math.min(dash, metric.length - distance);
        canvas.drawPath(
            metric.extractPath(
                distance, distance + length),
            paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(
      covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

class _DonutPainter extends CustomPainter {
  final List<_Arc> arcs;
  final double progress;
  final double ringW;
  final String? selected;

  _DonutPainter({
    required this.arcs,
    required this.progress,
    required this.ringW,
    required this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outerR = size.width / 2 - 2;
    final midR = outerR - ringW / 2;
    if (midR <= 0) return;
    final rect =
    Rect.fromCircle(center: c, radius: midR);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = _Zal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringW,
    );

    if (arcs.isEmpty || progress <= 0) return;

    final gap = arcs.length > 1 ? -4.0 : 0.0;
    final limit = 360 * progress;

    for (final a in arcs) {
      final a0 = a.slice == null ? 0.0 : a.f0 * 360;
      var a1 = a.f1 * 360;
      if (a0 >= limit) continue;
      a1 = math.min(a1, limit);
      var sweep = a1 - a0;
      var start = a0;
      if (sweep > gap + .4) {
        start += gap / 2;
        sweep -= gap;
      }
      if (sweep <= 0) continue;

      final isSel = selected == a.slice.label;
      final w = isSel ? ringW + 6 : ringW;
      final alpha =
      (selected != null && !isSel) ? .34 : 1.0;

      canvas.drawArc(
        rect,
        (start - 90) * math.pi / 180,
        sweep * math.pi / 180,
        false,
        Paint()
          ..color =
          a.slice.color.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
          old.ringW != ringW ||
          old.selected != selected ||
          !identical(old.arcs, arcs);
}

class _DonutLeadersPainter extends CustomPainter {
  final List<_DonutLabel> labels;
  final double cx;
  final double cy;
  final double edgeR;
  final double edgeL;
  final String? selected;

  _DonutLeadersPainter({
    required this.labels,
    required this.cx,
    required this.cy,
    required this.edgeR,
    required this.edgeL,
    required this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in labels) {
      final dim =
          selected != null && selected != l.slice.label;
      final col = l.slice.color
          .withValues(alpha: dim ? .18 : .60);
      final p1 = Offset(
        cx + math.cos(l.angle) * (l.anchorR - 3),
        cy + math.sin(l.angle) * (l.anchorR - 3),
      );
      final p2 = Offset(
        cx + math.cos(l.angle) * (l.anchorR + 7),
        cy + math.sin(l.angle) * (l.anchorR + 7),
      );
      final p3 = Offset(
          l.right ? edgeR - 5 : edgeL + 5, l.y);

      canvas.drawPath(
        Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy),
        Paint()
          ..color = col
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(
        p1,
        2.3,
        Paint()
          ..color = l.slice.color
              .withValues(alpha: dim ? .30 : 1),
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _DonutLeadersPainter old) =>
      !identical(old.labels, labels) ||
          old.cx != cx ||
          old.cy != cy ||
          old.edgeR != edgeR ||
          old.edgeL != edgeL ||
          old.selected != selected;
}

// ============================================================
// ШТОРКА ПОИСКА
// ============================================================

class _SearchSheet extends StatefulWidget {
  final ValueChanged<Exercise> onSelect;

  const _SearchSheet({required this.onSelect});

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final TextEditingController _controller =
  TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.read<FitnessProvider>();
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final sheetH = math.min(
        screenH * .78,
        math.max(320.0, screenH - insets - 8));

    final results = provider.exercises.where((e) {
      if (_query.isEmpty) return false;
      return e.name.toLowerCase().contains(_query) ||
          e.description.toLowerCase().contains(_query) ||
          e.muscleGroups.any((m) =>
              m.displayName.toLowerCase().contains(_query));
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        height: sheetH,
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(30)),
        ),
        padding:
        const EdgeInsets.fromLTRB(19, 12, 19, 14),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: _SheetHandle()),
              const SizedBox(height: 17),
              Text(
                'Найти упражнение',
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Название, описание или мышечная группа',
                style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 10.5),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _Zal.line),
                ),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  style: GoogleFonts.inter(
                      color: _Zal.ink, fontSize: 13),
                  cursorColor: _Zal.sage,
                  onChanged: (v) => setState(() =>
                  _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                        Icons.search_rounded,
                        color: _Zal.sage,
                        size: 19),
                    hintText: 'Например: жим лёжа',
                    hintStyle: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 11.5),
                    border: InputBorder.none,
                    contentPadding:
                    const EdgeInsets.symmetric(
                        vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _query.isEmpty
                    ? _hint(
                    'Начни вводить название упражнения')
                    : results.isEmpty
                    ? _hint('Ничего не найдено')
                    : ListView.builder(
                  physics:
                  const BouncingScrollPhysics(),
                  itemCount: results.length,
                  itemBuilder:
                      (context, index) {
                    final exercise =
                    results[index];
                    return Padding(
                      padding:
                      const EdgeInsets
                          .only(
                          bottom: 8),
                      child: Material(
                        color: _Zal.paper,
                        borderRadius:
                        BorderRadius
                            .circular(
                            15),
                        child: InkWell(
                          borderRadius:
                          BorderRadius
                              .circular(
                              15),
                          onTap: () =>
                              widget
                                  .onSelect(
                                  exercise),
                          child: Container(
                            padding:
                            const EdgeInsets
                                .all(
                                11),
                            decoration:
                            BoxDecoration(
                              borderRadius:
                              BorderRadius.circular(15),
                              border: Border.all(color: _Zal.line),
                            ),
                            child: Row(
                              children: [
                                _ExerciseImage(
                                    exercise:
                                    exercise,
                                    size:
                                    42),
                                const SizedBox(
                                    width:
                                    12),
                                Expanded(
                                  child:
                                  Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        exercise.name,
                                        maxLines:
                                        1,
                                        overflow:
                                        TextOverflow.ellipsis,
                                        style: GoogleFonts.manrope(
                                          color:
                                          _Zal.ink,
                                          fontSize:
                                          13,
                                          fontWeight:
                                          FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(
                                          height:
                                          3),
                                      Text(
                                        exercise
                                            .muscleGroups
                                            .map((m) =>
                                        m.displayName)
                                            .join(', '),
                                        maxLines:
                                        1,
                                        overflow:
                                        TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          color:
                                          _Zal.muted,
                                          fontSize:
                                          10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(
                                    width:
                                    8),
                                Icon(
                                  Icons
                                      .chevron_right_rounded,
                                  color:
                                  _Zal.muted,
                                  size:
                                  18,
                                ),
                              ],
                            ),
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
    );
  }

  Widget _hint(String text) => Center(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 11.5,
        height: 1.4,
      ),
    ),
  );
}

// ============================================================
// КАРТИНКА УПРАЖНЕНИЯ
// ============================================================

class _ExerciseImage extends StatelessWidget {
  final Exercise exercise;
  final double size;

  const _ExerciseImage(
      {required this.exercise, required this.size});

  @override
  Widget build(BuildContext context) {
    final path = exercise.imageUrl;
    final color = exercise.muscleGroups.isNotEmpty
        ? exercise.muscleGroups.first.color
        : _Zal.sage;
    final px =
    (size * 3).round().clamp(48, 420);

    Widget fallback() => Center(
      child: Text(
        exercise.exerciseType.emoji,
        style: TextStyle(
            fontSize: size * .43, height: 1),
      ),
    );

    Widget image;
    if (path == null || path.isEmpty) {
      image = fallback();
    } else if (path.startsWith('assets/')) {
      image = Image.asset(
        path,
        fit: BoxFit.cover,
        cacheWidth: px,
        errorBuilder: (_, __, ___) => fallback(),
      );
    } else if (path.startsWith('http://') ||
        path.startsWith('https://')) {
      image = CachedNetworkImage(
        imageUrl: path,
        fit: BoxFit.cover,
        memCacheWidth: px,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      );
    } else {
      image = Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: px,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius:
        BorderRadius.circular(size * .28),
        border: Border.all(
            color: color.withValues(alpha: .28)),
      ),
      child: image,
    );
  }
}

// ============================================================
// МОДЕЛИ / СНИМОК
// ============================================================

class _MetricData {
  final String label;
  final String value;
  final String description;
  final IconData icon;
  final Color color;

  const _MetricData(this.label, this.value,
      this.description, this.icon, this.color);
}

class _RecordItem {
  final Exercise exercise;
  final ProgressRecord record;

  const _RecordItem(this.exercise, this.record);
}

({double value, String unit}) _primaryOf(
    ExerciseFormat f, ExerciseDetailedSummary s) {
  switch (f) {
    case ExerciseFormat.setsReps:
      return (value: s.maxWeight, unit: 'КГ');
    case ExerciseFormat.continuous:
    case ExerciseFormat.intervals:
      return (
      value: (s.bestDistance ?? 0).toDouble(),
      unit: 'КМ'
      );
    case ExerciseFormat.rounds:
      return (
      value: (s.bestRounds ?? 0).toDouble(),
      unit: 'РАУНДОВ'
      );
    case ExerciseFormat.hold:
      return (
      value: (s.bestHoldSeconds ?? 0).toDouble(),
      unit: 'СЕК'
      );
    case ExerciseFormat.timedSets:
    case ExerciseFormat.freeform:
      return (
      value: (s.bestDuration ?? 0).toDouble(),
      unit: 'СЕК'
      );
  }
}

double _recordValue(ExerciseFormat f, ProgressRecord r) {
  switch (f) {
    case ExerciseFormat.setsReps:
      return r.estimated1RM;
    case ExerciseFormat.continuous:
    case ExerciseFormat.intervals:
      return (r.bestDistance ?? 0).toDouble();
    case ExerciseFormat.rounds:
      return (r.bestRounds ?? 0).toDouble();
    case ExerciseFormat.hold:
      return (r.bestHoldSeconds ?? 0).toDouble();
    case ExerciseFormat.timedSets:
    case ExerciseFormat.freeform:
      return (r.bestDuration ?? 0).toDouble();
  }
}

class _Snapshot {
  final Map<String, List<ProgressRecord>> progress;
  final List<Exercise> active;
  final List<MapEntry<DateTime, double>> daily;
  final Map<String, ExerciseTonnageInfo> tonnage;
  final Map<MuscleGroup, MuscleTonnageInfo> muscles;
  final List<_RecordItem> records;
  final double totalVolume;
  final double maxOneRm;
  final int totalRecords;
  final int streak;

  const _Snapshot({
    required this.progress,
    required this.active,
    required this.daily,
    required this.tonnage,
    required this.muscles,
    required this.records,
    required this.totalVolume,
    required this.maxOneRm,
    required this.totalRecords,
    required this.streak,
  });

  List<ProgressRecord> of(String id) =>
      progress[id] ?? const [];

  factory _Snapshot.of(FitnessProvider p) {
    final progress = <String, List<ProgressRecord>>{};
    final active = <Exercise>[];
    final daily = <DateTime, double>{};
    final records = <_RecordItem>[];
    var maxRm = 0.0;
    var totalRecords = 0;

    for (final e in p.exercises) {
      final list = p.getExerciseProgress(e.id);
      progress[e.id] = list;
      if (list.isEmpty) continue;

      active.add(e);
      totalRecords += list.length;
      if (e.resolveFormat() !=
          ExerciseFormat.setsReps) {
        continue;
      }

      ProgressRecord? best;
      for (final r in list) {
        final key = DateTime(
            r.date.year, r.date.month, r.date.day);
        daily[key] =
            (daily[key] ?? 0) + r.totalVolume;
        if (r.estimated1RM > maxRm) {
          maxRm = r.estimated1RM;
        }
        if (best == null ||
            r.estimated1RM > best.estimated1RM) {
          best = r;
        }
      }
      if (best != null) {
        records.add(_RecordItem(e, best));
      }
    }

    active.sort((a, b) => progress[b.id]!.length
        .compareTo(progress[a.id]!.length));
    records.sort((a, b) => b.record.estimated1RM
        .compareTo(a.record.estimated1RM));

    final dailySorted = daily.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final tonnage = p.getTonnageByExercise();
    final totalVolume = tonnage.values
        .fold<double>(0, (sum, i) => sum + i.totalVolume);

    var streak = 0;
    if (daily.isNotEmpty) {
      final now = DateTime.now();
      var cursor =
      DateTime(now.year, now.month, now.day);
      if (!daily.containsKey(cursor)) {
        cursor =
            cursor.subtract(const Duration(days: 1));
      }
      while (daily.containsKey(cursor)) {
        streak++;
        cursor = cursor
            .subtract(const Duration(days: 1));
      }
    }

    return _Snapshot(
      progress: progress,
      active: active,
      daily: dailySorted,
      tonnage: tonnage,
      muscles: p.getTonnageByMuscle(),
      records: records,
      totalVolume: totalVolume,
      maxOneRm: maxRm,
      totalRecords: totalRecords,
      streak: streak,
    );
  }
}
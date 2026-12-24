// features/fitness/ui/widgets/fitness_home_analytics.dart
//
// ZAL LIFE — PERFORMANCE LAB
// КАСКАД СИЛЫ / ТАБЛО СИЛЫ / ДНК ТРЕНИРОВОК
//
// Фон: тёмная — sport13.jpg, светлая — sport12.jpg.
// Фото закреплено сверху фиксированной полосой и НЕ зависит от высоты
// карточки — при выборе столбца/сектора ничего не масштабируется и не дёргается.
// Затемнения нет: читаемость на фото дают контактные тени/ореолы текста.
// Диаграмма — толстое кольцо; выбранный сектор горит ярко, остальные гаснут.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/features/fitness/providers/fitness_provider.dart';
import 'package:zal_life/features/fitness/models/fitness_models.dart';
import 'package:zal_life/features/fitness/models/enums.dart';
import 'package:zal_life/theme/zal_theme.dart';

enum _LabPeriod { week, month, all }

enum _LabSection { cascade, scoreboard, dna }

class FitnessHomeAnalytics extends StatefulWidget {
  final FitnessProvider provider;
  final VoidCallback onOpenLog;
  final VoidCallback onOpenProgress;

  const FitnessHomeAnalytics({
    super.key,
    required this.provider,
    required this.onOpenLog,
    required this.onOpenProgress,
  });

  @override
  State<FitnessHomeAnalytics> createState() => _FitnessHomeAnalyticsState();
}

class _FitnessHomeAnalyticsState extends State<FitnessHomeAnalytics>
    with TickerProviderStateMixin {
  _LabPeriod _period = _LabPeriod.week;
  _LabSection _section = _LabSection.cascade;
  String? _selectedMuscle;
  int _selectedDnaBucket = -1;

  static const String _bgDarkAsset = 'assets/images/sport10.jpg';
  static const String _bgLightAsset = 'assets/images/sport11.jpg';

  /// Фото — фиксированная полоса сверху. Высота карточки на него не влияет.
  static const double _bgPhotoH = 320.0;
  static const double _bgFadeH = 110.0;

  static const Color _orange = Color(0xFFFF633D);
  static const Color _orangeSoft = Color(0xFFFF8A65);
  static const Color _lime = Color(0xFFD4FF83);
  static const List<Color> _muscleColors = [
    Color(0xFFFF633D),
    Color(0xFFFFA45B),
    Color(0xFFE6C46A),
    Color(0xFF9FCB82),
    Color(0xFF63B8A7),
    Color(0xFF6FA6D8),
    Color(0xFF9A8BD8),
    Color(0xFFD18AB7),
    Color(0xFFB7A58B),
    Color(0xFF8F9BA8),
  ];

  bool get _dark => Zal.isDark;
  Color get _bg => _dark ? const Color(0xFF090C0B) : const Color(0xFFF5F5F0);
  Color get _surface => _dark ? const Color(0xFF141A17) : Colors.white;
  Color get _ink => _dark ? const Color(0xFFF2F5EF) : const Color(0xFF17211B);
  Color get _muted => _dark ? const Color(0xFF87918A) : const Color(0xFF7B877F);
  Color get _line => _dark ? const Color(0xFF29322D) : const Color(0xFFE3E8E1);
  Color get _accent => _dark ? _orange : const Color(0xFFC94D31);

  /// Вместо затемнения фото — контактная тень (тёмная тема)
  /// или светлый ореол (светлая тема) у текста, который лежит на фото.
  List<Shadow> get _photoHalo => _dark
      ? [
    Shadow(
        color: Colors.black.withOpacity(.60),
        blurRadius: 10,
        offset: const Offset(0, 1)),
    Shadow(color: Colors.black.withOpacity(.38), blurRadius: 3),
  ]
      : [
    Shadow(color: Colors.white.withOpacity(.88), blurRadius: 10),
    Shadow(color: Colors.white.withOpacity(.62), blurRadius: 3),
  ];

  DateTime get _now => DateTime.now();
  DateTime get _periodStart {
    switch (_period) {
      case _LabPeriod.week:
        final today = DateTime(_now.year, _now.month, _now.day);
        return today.subtract(Duration(days: today.weekday - 1));
      case _LabPeriod.month:
        return DateTime(_now.year, _now.month, 1);
      case _LabPeriod.all:
        return DateTime(2000, 1, 1);
    }
  }

  List<WorkoutLog> get _logs => widget.provider.logs
      .where((log) => log.status.name == 'completed')
      .toList(growable: false);

  List<WorkoutLog> get _periodLogs => _logs
      .where((log) =>
  !log.date.isBefore(_periodStart) &&
      !log.date.isAfter(
          DateTime(_now.year, _now.month, _now.day, 23, 59, 59)))
      .toList(growable: false);

  List<WorkoutLog> get _previousPeriodLogs {
    if (_period == _LabPeriod.all) return const [];
    final start = _period == _LabPeriod.week
        ? _periodStart.subtract(const Duration(days: 7))
        : DateTime(_now.year, _now.month - 1, 1);
    return _logs
        .where((log) =>
    !log.date.isBefore(start) && log.date.isBefore(_periodStart))
        .toList(growable: false);
  }

  List<_MuscleStat> _buildMuscleStats(List<WorkoutLog> logs) {
    final Map<String, _MuscleStat> result = {};
    final exercises = {for (final e in widget.provider.exercises) e.id: e};

    for (final log in logs) {
      for (final exerciseLog in log.exercisesLog) {
        final exercise = exercises[exerciseLog.exerciseId];
        if (exercise == null || exercise.muscleGroups.isEmpty) continue;
        final completed = exerciseLog.sets
            .where((s) => s.status.name == 'completed' && !s.isWarmup)
            .toList(growable: false);
        if (completed.isEmpty) continue;

        final volume = completed.fold<double>(
          0,
              (sum, set) => sum +
              (set.weight > 0 && set.reps > 0 ? set.weight * set.reps : 0),
        );
        final groupNames = exercise.muscleGroups.map((m) => m.name).toSet();
        for (final groupName in groupNames) {
          final group =
          exercise.muscleGroups.firstWhere((m) => m.name == groupName);
          final stat = result.putIfAbsent(
            groupName,
                () => _MuscleStat(
              key: groupName,
              name: group.displayName,
              color: _muscleColors[result.length % _muscleColors.length],
            ),
          );
          stat.volume += volume;
          stat.sets += completed.length;
          stat.exerciseIds.add(exercise.id);
          stat.workoutDates
              .add(DateTime(log.date.year, log.date.month, log.date.day));
        }
      }
    }

    final stats = result.values.toList()
      ..sort((a, b) => b.volume.compareTo(a.volume));
    return stats;
  }

  double _volumeOf(List<WorkoutLog> logs) {
    return logs.fold<double>(0, (sum, log) {
      if (log.totalVolume != null) return sum + log.totalVolume!;
      double local = 0;
      for (final ex in log.exercisesLog) {
        for (final set in ex.sets) {
          if (set.status.name == 'completed' && !set.isWarmup) {
            local += set.weight * set.reps;
          }
        }
      }
      return sum + local;
    });
  }

  List<ProgressRecord> get _periodRecords => widget.provider.progressRecords
      .where((r) =>
  !r.date.isBefore(_periodStart) &&
      !r.date.isAfter(
          DateTime(_now.year, _now.month, _now.day, 23, 59, 59)))
      .toList(growable: false);

  String _formatVolume(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(2)} млн';
    if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)} т';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(2)} т';
    return '${value.toStringAsFixed(0)} кг';
  }

  String get _periodLabel {
    switch (_period) {
      case _LabPeriod.week:
        return 'ТЕКУЩАЯ НЕДЕЛЯ';
      case _LabPeriod.month:
        return 'ТЕКУЩИЙ МЕСЯЦ';
      case _LabPeriod.all:
        return 'ЗА ВСЁ ВРЕМЯ';
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();

    final logs = _periodLogs;
    final stats = _buildMuscleStats(logs);
    final totalVolume = _volumeOf(logs);
    final previousVolume = _volumeOf(_previousPeriodLogs);
    final sessions = logs.length;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          // Фото закреплено сверху фиксированной полосой: масштаб постоянный,
          // изменение высоты карточки (выбор столбца, смена секции) его не трогает.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _bgPhotoH,
            child: IgnorePointer(
              child: Image.asset(
                _dark ? _bgDarkAsset : _bgLightAsset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: _dark
                          ? [const Color(0xFF1A201C), _bg]
                          : [const Color(0xFFF2F1EC), _bg],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Растворение нижнего края фото в фон карточки (не затемнение).
          Positioned(
            top: _bgPhotoH - _bgFadeH,
            left: 0,
            right: 0,
            height: _bgFadeH,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _bg.withOpacity(0),
                      _bg.withOpacity(.45),
                      _bg.withOpacity(.85),
                      _bg,
                    ],
                    stops: const [0, .45, .78, 1],
                  ),
                ),
              ),
            ),
          ),
          // Лёгкая лабораторная текстура поверх фото.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _LabBackdropPainter(dark: _dark, accent: _accent),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(totalVolume, sessions, previousVolume),
                const SizedBox(height: 20),
                _buildSectionNavigation(),
                const SizedBox(height: 18),
                if (_section != _LabSection.cascade) ...[
                  _buildPeriodSwitch(),
                  const SizedBox(height: 16),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 360),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _section == _LabSection.cascade
                      ? _buildCascade(stats, key: const ValueKey('cascade'))
                      : _section == _LabSection.scoreboard
                      ? _buildScoreboard(key: const ValueKey('scoreboard'))
                      : _buildTrainingDna(stats,
                      key: const ValueKey('dna')),
                ),
                const SizedBox(height: 18),
                _buildFooterActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(double volume, int sessions, double previousVolume) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration:
              BoxDecoration(color: _accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text('ZAL / ЛАБОРАТОРИЯ ТРЕНИРОВОК',
                style: _labelStyle(
                    color: _muted,
                    size: 10,
                    spacing: 1.8,
                    shadows: _photoHalo)),
            const Spacer(),
            Text(_periodLabel,
                style: _labelStyle(
                    color: _muted,
                    size: 9,
                    spacing: 1.1,
                    shadows: _photoHalo)),
          ],
        ),
        const SizedBox(height: 16),
        Text('АНАЛИТИКА\nТРЕНИРОВОК',
            style: GoogleFonts.manrope(
              color: _ink,
              fontSize: 30,
              height: .98,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.5,
              shadows: _photoHalo,
            )),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ОБЩИЙ ТРЕНИРОВОЧНЫЙ ОБЪЁМ',
                        style: _labelStyle(
                            color: _muted,
                            size: 9,
                            spacing: 1.1,
                            shadows: _photoHalo)),
                    const SizedBox(height: 4),
                    Text(_formatVolume(volume),
                        style: GoogleFonts.manrope(
                          color: _ink,
                          fontSize: 34,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.3,
                          shadows: _photoHalo,
                        )),
                  ]),
            ),
            Container(width: 1, height: 42, color: _line,
                margin: const EdgeInsets.only(right: 18, left: 8)),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('СЕССИИ',
                  style: _labelStyle(
                      color: _muted,
                      size: 9,
                      spacing: 1,
                      shadows: _photoHalo)),
              const SizedBox(height: 5),
              Text('$sessions',
                  style: GoogleFonts.manrope(
                      color: _accent,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      shadows: _photoHalo)),
            ]),
          ],
        ),
        if (_period != _LabPeriod.all) ...[
          const SizedBox(height: 9),
          _buildVolumeComparison(volume, previousVolume),
        ],
        const SizedBox(height: 16),
        Container(height: 1, color: _line),
      ],
    );
  }

  Widget _buildVolumeComparison(double current, double previous) {
    final delta = current - previous;
    final percent = previous > 0 ? delta / previous * 100 : 0.0;
    final label = previous <= 0
        ? 'Нет данных для сравнения с прошлым периодом'
        : '${delta >= 0 ? '+' : ''}${percent.toStringAsFixed(1)}% к предыдущему периоду';
    final color = previous <= 0
        ? _muted
        : (delta >= 0 ? const Color(0xFF75B889) : _orangeSoft);
    return Row(children: [
      Icon(
          previous <= 0
              ? Icons.remove_rounded
              : (delta >= 0
              ? Icons.trending_up_rounded
              : Icons.trending_down_rounded),
          color: color,
          size: 14),
      const SizedBox(width: 5),
      Text(label,
          style: GoogleFonts.inter(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              shadows: _photoHalo)),
    ]);
  }

  Widget _buildPeriodSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: _surface, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        _periodButton(_LabPeriod.week, 'Неделя'),
        _periodButton(_LabPeriod.month, 'Месяц'),
        _periodButton(_LabPeriod.all, 'Всё время'),
      ]),
    );
  }

  Widget _buildCompactPeriodSwitch() {
    const items = [
      (_LabPeriod.week, 'НЕД'),
      (_LabPeriod.month, 'МЕС'),
      (_LabPeriod.all, 'ВСЁ'),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _dark ? const Color(0x99080D0A) : const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line.withOpacity(.8)),
      ),
      child: Row(
          mainAxisSize: MainAxisSize.min,
          children: items.map((item) {
            final active = _period == item.$1;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _period = item.$1;
                  _selectedDnaBucket = -1;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? _accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(item.$2,
                    style: GoogleFonts.inter(
                      color: active ? Colors.white : _muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .35,
                    )),
              ),
            );
          }).toList()),
    );
  }

  Widget _periodButton(_LabPeriod value, String label) {
    final selected = _period == value;
    return Expanded(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _period = value;
              _selectedDnaBucket = -1;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? _accent : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
                child: Text(label,
                    style: GoogleFonts.inter(
                      color: selected ? Colors.white : _muted,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ))),
          ),
        ));
  }

  Widget _buildSectionNavigation() {
    final items = [
      (_LabSection.cascade, '01', 'КАСКАД СИЛЫ'),
      (_LabSection.scoreboard, '02', 'ТАБЛО СИЛЫ'),
      (_LabSection.dna, '03', 'ДНК ТРЕНИРОВОК'),
    ];
    return Row(
        children: items.map((item) {
          final selected = _section == item.$1;
          return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _section = item.$1);
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.$2,
                        style: _labelStyle(
                            color: selected ? _accent : _muted,
                            size: 9,
                            spacing: 1.1,
                            shadows: _photoHalo)),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(item.$3,
                          maxLines: 1,
                          style: GoogleFonts.manrope(
                            color: selected ? _ink : _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.2,
                            shadows: _photoHalo,
                          )),
                    ),
                    const SizedBox(height: 9),
                    AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 3,
                        decoration: BoxDecoration(
                            color: selected ? _accent : _line,
                            borderRadius: BorderRadius.circular(3))),
                  ]),
                ),
              ));
        }).toList());
  }

  Widget _buildCascade(List<_MuscleStat> stats, {Key? key}) {
    final ranked = stats.take(8).toList(growable: false);
    final distributionTotal =
    ranked.fold<double>(0, (sum, stat) => sum + stat.volume);
    final selected = ranked.any((s) => s.key == _selectedMuscle)
        ? ranked.firstWhere((s) => s.key == _selectedMuscle)
        : (ranked.isNotEmpty ? ranked.first : null);
    if (_selectedMuscle == null && selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedMuscle == null) {
          setState(() => _selectedMuscle = selected.key);
        }
      });
    }
    final selectedShare = selected != null && distributionTotal > 0
        ? selected.volume / distributionTotal * 100
        : 0.0;

    return Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('КАСКАД СИЛЫ / 01', 'Карта мышечной нагрузки'),
          const SizedBox(height: 5),
          Text('РАСПРЕДЕЛЕНИЕ ОБЪЁМА ПО МЫШЕЧНЫМ ГРУППАМ',
              style: _labelStyle(
                  color: _muted,
                  size: 8,
                  spacing: 1.0,
                  shadows: _photoHalo)),
          const SizedBox(height: 13),
          if (ranked.isEmpty)
            _emptyState('Пока нет силовой нагрузки',
                'Завершённые силовые подходы появятся здесь.')
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
              decoration: BoxDecoration(
                color:
                _dark ? const Color(0xB90D1511) : const Color(0xDFFFFFFF),
                borderRadius: BorderRadius.circular(23),
                border: Border.all(
                    color: _dark
                        ? Colors.white.withOpacity(.10)
                        : const Color(0xFFDCE3D9)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(_dark ? .20 : .035),
                      blurRadius: 24,
                      offset: const Offset(0, 10))
                ],
              ),
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('РАСПРЕДЕЛЕНИЕ НАГРУЗКИ',
                                style: _labelStyle(
                                    color: _muted, size: 8, spacing: 1.25)),
                            const SizedBox(height: 3),
                            Text('Мышечные группы',
                                style: GoogleFonts.manrope(
                                    color: _ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800)),
                          ])),
                  _buildCompactPeriodSwitch(),
                ]),
                const SizedBox(height: 7),
                SizedBox(
                  width: double.infinity,
                  height: 324,
                  child: LayoutBuilder(builder: (context, constraints) {
                    final chartSize =
                    Size(constraints.maxWidth, constraints.maxHeight);
                    final center =
                    Offset(chartSize.width / 2, chartSize.height / 2);
                    final donutRadius =
                    _MuscleDonutPainter.radiusFor(chartSize);
                    final donutStroke =
                    _MuscleDonutPainter.strokeFor(donutRadius);
                    final diameter = donutRadius * 2;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final point = details.localPosition - center;
                        final radius = point.distance;
                        if (radius < donutRadius - donutStroke * .65 ||
                            radius >
                                donutRadius + donutStroke * .65 + 34) {
                          return;
                        }
                        var angle =
                            math.atan2(point.dy, point.dx) + math.pi / 2;
                        if (angle < 0) angle += math.pi * 2;
                        var cursor = 0.0;
                        for (final stat in ranked) {
                          final sweep = stat.volume /
                              distributionTotal *
                              math.pi *
                              2;
                          if (angle >= cursor && angle < cursor + sweep) {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedMuscle = stat.key);
                            break;
                          }
                          cursor += sweep;
                        }
                      },
                      child: Stack(alignment: Alignment.center, children: [
                        Positioned.fill(
                            child: CustomPaint(
                                painter: _MuscleDonutPainter(
                                  stats: ranked,
                                  selectedKey: selected?.key,
                                  total: distributionTotal,
                                  track: _dark
                                      ? const Color(0xFF29362F)
                                      : const Color(0xFFDCE4DA),
                                  muted: _muted,
                                  accent: _accent,
                                  dark: _dark,
                                ))),
                        IgnorePointer(
                            child: SizedBox(
                              width: diameter * .40,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('ОБЪЁМ',
                                        style: _labelStyle(
                                            color: _muted,
                                            size: 8,
                                            spacing: 1.5)),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                            _formatVolume(distributionTotal),
                                            style: GoogleFonts.manrope(
                                                color: _ink,
                                                fontSize: 25,
                                                height: 1,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: -1.4))),
                                    const SizedBox(height: 8),
                                    Container(
                                        width: 28,
                                        height: 2,
                                        decoration: BoxDecoration(
                                            color:
                                            selected?.color ?? _accent,
                                            borderRadius:
                                            BorderRadius.circular(2))),
                                    const SizedBox(height: 7),
                                    Text(
                                        selected?.name.toUpperCase() ??
                                            'НЕТ ДАННЫХ',
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: _labelStyle(
                                            color: selected?.color ?? _muted,
                                            size: 8,
                                            spacing: .55)),
                                    const SizedBox(height: 3),
                                    Text(
                                        '${selectedShare.toStringAsFixed(1)}% нагрузки',
                                        style: GoogleFonts.inter(
                                            color: _muted,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w500)),
                                  ]),
                            )),
                      ]),
                    );
                  }),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.touch_app_rounded,
                      color: _muted.withOpacity(.8), size: 12),
                  const SizedBox(width: 5),
                  Text('ВЫБЕРИ СЕКТОР ИЛИ ПОДПИСЬ НА ДИАГРАММЕ',
                      style:
                      _labelStyle(color: _muted, size: 7, spacing: .55)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            if (selected != null)
              _selectedMuscleDetail(selected, distributionTotal),
          ],
          const SizedBox(height: 20),
          _buildMiniLinks(),
        ]);
  }

  Widget _selectedMuscleDetail(_MuscleStat stat, double total) {
    final share = total > 0 ? stat.volume / total * 100 : 0.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: stat.color.withOpacity(.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 8,
              height: 28,
              decoration: BoxDecoration(
                  color: stat.color,
                  borderRadius: BorderRadius.circular(5))),
          const SizedBox(width: 10),
          Expanded(
              child: Text(stat.name.toUpperCase(),
                  style: GoogleFonts.manrope(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .2))),
          Text('${share.toStringAsFixed(1)}%',
              style: GoogleFonts.manrope(
                  color: _accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 13),
        Text(_formatVolume(stat.volume),
            style: GoogleFonts.manrope(
                color: _ink,
                fontSize: 29,
                fontWeight: FontWeight.w800,
                letterSpacing: -1)),
        const SizedBox(height: 14),
        Row(children: [
          _detailMetric('РАБОЧИЕ ПОДХОДЫ', '${stat.sets}'),
          const SizedBox(width: 20),
          _detailMetric('УПРАЖНЕНИЯ', '${stat.exerciseIds.length}'),
          const SizedBox(width: 20),
          _detailMetric('ТРЕНИРОВКИ', '${stat.workoutDates.length}'),
        ]),
      ]),
    );
  }

  Widget _detailMetric(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: GoogleFonts.manrope(
                  color: _ink, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(label,
              maxLines: 2,
              style: _labelStyle(color: _muted, size: 8, spacing: .5)),
        ],
      ));

  Widget _buildScoreboard({Key? key}) {
    final records = _periodRecords.where((r) => r.bestWeight > 0).toList();
    final byExercise = <String, ProgressRecord>{};
    for (final record in records) {
      final old = byExercise[record.exerciseId];
      if (old == null ||
          record.bestWeight > old.bestWeight ||
          (record.bestWeight == old.bestWeight &&
              record.date.isAfter(old.date))) {
        byExercise[record.exerciseId] = record;
      }
    }
    final names = {for (final e in widget.provider.exercises) e.id: e.name};
    final ranked = byExercise.values.toList()
      ..sort((a, b) => b.bestWeight.compareTo(a.bestWeight));
    final top = ranked.take(8).toList();
    final best = top.isNotEmpty ? top.first : null;

    return Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('ИНДЕКС СИЛЫ / 02', 'Табло силы'),
          const SizedBox(height: 15),
          if (best != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _line),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ЛУЧШИЙ ЗАФИКСИРОВАННЫЙ РЕЗУЛЬТАТ',
                        style:
                        _labelStyle(color: _muted, size: 9, spacing: 1)),
                    const SizedBox(height: 12),
                    Text(names[best.exerciseId] ?? 'Упражнение',
                        style: GoogleFonts.manrope(
                            color: _ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(
                          best.bestWeight.toStringAsFixed(
                              best.bestWeight % 1 == 0 ? 0 : 1),
                          style: GoogleFonts.manrope(
                              color: _accent,
                              fontSize: 52,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2)),
                      Padding(
                          padding:
                          const EdgeInsets.only(left: 7, bottom: 7),
                          child: Text('КГ × ${best.bestReps}',
                              style: _labelStyle(
                                  color: _muted, size: 11, spacing: .8))),
                    ]),
                    const SizedBox(height: 10),
                    Text('Фактический рабочий подход · ${_date(best.date)}',
                        style:
                        GoogleFonts.inter(color: _muted, fontSize: 10)),
                  ]),
            ),
          if (best == null)
            _emptyState('Нет силовых рекордов за период',
                'Здесь появятся лучшие рабочие веса из журнала прогресса.'),
          const SizedBox(height: 21),
          Row(children: [
            Expanded(
                child: Text('РЕЙТИНГ УПРАЖНЕНИЙ',
                    style:
                    _labelStyle(color: _muted, size: 9, spacing: 1.2))),
            Text('${ranked.length} ПОЗИЦИЙ',
                style: _labelStyle(color: _muted, size: 8, spacing: .8)),
          ]),
          const SizedBox(height: 10),
          if (top.isNotEmpty)
            ...top.asMap().entries.map((entry) {
              final index = entry.key;
              final record = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  SizedBox(
                      width: 27,
                      child: Text(
                          (index + 1).toString().padLeft(2, '0'),
                          style: GoogleFonts.manrope(
                              color: index == 0 ? _accent : _muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800))),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(names[record.exerciseId] ?? 'Упражнение',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                    color: _ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                                '${record.bestReps} повторений · ${_date(record.date)}',
                                style: GoogleFonts.inter(
                                    color: _muted, fontSize: 9)),
                          ])),
                  Text(
                      '${record.bestWeight.toStringAsFixed(record.bestWeight % 1 == 0 ? 0 : 1)} кг',
                      style: GoogleFonts.manrope(
                          color: _ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ]),
              );
            })
          else
            Text('Пока нет записей с рабочим весом.',
                style: GoogleFonts.inter(color: _muted, fontSize: 11)),
          const SizedBox(height: 8),
          Text(
              'Расчётный разовый максимум намеренно не смешивается с фактическим весом.',
              style:
              GoogleFonts.inter(color: _muted, fontSize: 10, height: 1.4)),
          const SizedBox(height: 24),
          _buildMiniLinks(),
        ]);
  }

  Widget _buildTrainingDna(List<_MuscleStat> ignored, {Key? key}) {
    final logs = _periodLogs;
    final allGroups = <String, String>{};
    for (final exercise in widget.provider.exercises) {
      for (final muscle in exercise.muscleGroups) {
        allGroups[muscle.name] = muscle.displayName;
      }
    }
    final groupKeys = allGroups.keys.toList();
    final buckets = _buildDnaBuckets(logs, groupKeys);
    final totals = List<double>.filled(groupKeys.length, 0);
    for (final bucket in buckets) {
      for (int i = 0; i < groupKeys.length; i++) {
        totals[i] += bucket.values[i];
      }
    }
    final activeGroups = groupKeys
        .asMap()
        .entries
        .where((e) => totals[e.key] > 0)
        .toList()
      ..sort((a, b) => totals[b.key].compareTo(totals[a.key]));
    final displayKeys = activeGroups.take(8).map((e) => e.value).toList();

    final highlightIndex = _period == _LabPeriod.week
        ? _now.weekday - 1
        : _period == _LabPeriod.month
        ? math.min(4, (_now.day - 1) ~/ 7)
        : buckets.length - 1;

    return Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading('ТРЕНИРОВОЧНЫЙ ПОЧЕРК / 03', 'Рисунок тренировок'),
          const SizedBox(height: 6),
          Text('НАКОПЛЕНИЕ НАГРУЗКИ ПО ВРЕМЕНИ',
              style: _labelStyle(color: _muted, size: 9, spacing: 1)),
          const SizedBox(height: 17),
          if (logs.isEmpty || displayKeys.isEmpty)
            _emptyState('История пока пустая',
                'Завершённые тренировки сформируют твою тренировочную ДНК.')
          else ...[
            TweenAnimationBuilder<double>(
              key: ValueKey('dna-anim-$_period'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => SizedBox(
                height: 240,
                width: double.infinity,
                child: CustomPaint(
                  painter: _TrainingDnaPainter(
                    buckets: buckets,
                    groupKeys: displayKeys,
                    allGroupKeys: groupKeys,
                    selectedBucket: _selectedDnaBucket,
                    highlightIndex: highlightIndex,
                    colors: _muscleColors,
                    line: _line,
                    muted: _muted,
                    accent: _accent,
                    period: _period,
                    progress: t,
                  ),
                  child: child,
                ),
              ),
              child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: List.generate(
                        buckets.length,
                            (index) => Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                        () => _selectedDnaBucket = index);
                              },
                              child: const SizedBox.expand(),
                            ))),
                  )),
            ),
            const SizedBox(height: 14),
            Wrap(
                spacing: 8,
                runSpacing: 8,
                children: displayKeys.map((keyName) {
                  final color = _muscleColors[
                  groupKeys.indexOf(keyName) % _muscleColors.length];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withOpacity(.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withOpacity(.35)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 5),
                      Text(allGroups[keyName] ?? keyName,
                          style: GoogleFonts.inter(
                              color: _ink.withOpacity(.85),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700)),
                    ]),
                  );
                }).toList()),
            if (_selectedDnaBucket >= 0 &&
                _selectedDnaBucket < buckets.length) ...[
              const SizedBox(height: 16),
              Container(height: 1, color: _line),
              const SizedBox(height: 13),
              Builder(builder: (context) {
                final bucket = buckets[_selectedDnaBucket];
                final bucketTotal = displayKeys.fold<double>(0, (sum, k) {
                  final i = groupKeys.indexOf(k);
                  return sum + (i >= 0 ? bucket.values[i] : 0);
                });
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(bucket.label.toUpperCase(),
                                style: _labelStyle(
                                    color: _accent, size: 9, spacing: 1))),
                        Text(_formatVolume(bucketTotal),
                            style: GoogleFonts.manrope(
                                color: _ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w900)),
                      ]),
                      const SizedBox(height: 10),
                      if (bucketTotal <= 0)
                        Text('В этот день нагрузки не было.',
                            style: GoogleFonts.inter(
                                color: _muted, fontSize: 10)),
                      ...displayKeys.where((k) {
                        final i = groupKeys.indexOf(k);
                        return i >= 0 && bucket.values[i] > 0;
                      }).map((k) {
                        final i = groupKeys.indexOf(k);
                        final value = bucket.values[i];
                        final color =
                        _muscleColors[i % _muscleColors.length];
                        final share =
                        bucketTotal > 0 ? value / bucketTotal : 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(children: [
                            Row(children: [
                              Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Expanded(
                                  child: Text(allGroups[k] ?? k,
                                      style: GoogleFonts.inter(
                                          color: _ink, fontSize: 11))),
                              Text(_formatVolume(value),
                                  style: GoogleFonts.inter(
                                      color: _muted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Stack(children: [
                                Container(height: 3, color: _line),
                                FractionallySizedBox(
                                  widthFactor: share.clamp(0.0, 1.0),
                                  child:
                                  Container(height: 3, color: color),
                                ),
                              ]),
                            ),
                          ]),
                        );
                      }),
                    ]);
              }),
            ],
          ],
          const SizedBox(height: 24),
          _buildMiniLinks(),
        ]);
  }

  List<_DnaBucket> _buildDnaBuckets(
      List<WorkoutLog> logs, List<String> groupKeys) {
    final now = _now;
    int count;
    DateTime start;
    switch (_period) {
      case _LabPeriod.week:
        count = 7;
        start = _periodStart;
        break;
      case _LabPeriod.month:
        count = 5;
        start = _periodStart;
        break;
      case _LabPeriod.all:
        final first = logs.isEmpty
            ? DateTime(now.year, now.month, 1)
            : logs.map((l) => l.date).reduce((a, b) => a.isBefore(b) ? a : b);
        start = DateTime(first.year, first.month, 1);
        final monthSpan =
            (now.year - start.year) * 12 + now.month - start.month + 1;
        count = math.min(12, math.max(1, monthSpan)).toInt();
        break;
    }
    final buckets = List.generate(count, (i) {
      DateTime from;
      DateTime to;
      String label;
      if (_period == _LabPeriod.week) {
        from = start.add(Duration(days: i));
        to = from.add(const Duration(days: 1));
        label = const ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'][i];
      } else if (_period == _LabPeriod.month) {
        from = start.add(Duration(days: i * 7));
        to = from.add(const Duration(days: 7));
        label = 'НЕД ${i + 1}';
      } else {
        final monthSpan =
            (now.year - start.year) * 12 + now.month - start.month + 1;
        final fromOffset = (monthSpan * i / count).floor();
        final toOffset = (monthSpan * (i + 1) / count).floor();
        from = DateTime(start.year, start.month + fromOffset, 1);
        to = DateTime(start.year,
            start.month + math.max(fromOffset + 1, toOffset).toInt(), 1);
        label = _monthShort(from.month);
      }
      return _DnaBucket(
          label: label,
          from: from,
          to: to,
          values: List<double>.filled(groupKeys.length, 0));
    });

    final exercises = {for (final e in widget.provider.exercises) e.id: e};
    for (final log in logs) {
      final bucketIndex = buckets.indexWhere(
              (b) => !log.date.isBefore(b.from) && log.date.isBefore(b.to));
      if (bucketIndex < 0) continue;
      for (final exerciseLog in log.exercisesLog) {
        final exercise = exercises[exerciseLog.exerciseId];
        if (exercise == null) continue;
        final volume = exerciseLog.sets
            .where((s) => s.status.name == 'completed' && !s.isWarmup)
            .fold<double>(
            0,
                (sum, s) =>
            sum +
                (s.weight > 0 && s.reps > 0 ? s.weight * s.reps : 0));
        for (final muscle in exercise.muscleGroups) {
          final index = groupKeys.indexOf(muscle.name);
          if (index >= 0) buckets[bucketIndex].values[index] += volume;
        }
      }
    }
    return buckets;
  }

  Widget _sectionHeading(String eyebrow, String title) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(eyebrow,
          style: _labelStyle(
              color: _accent,
              size: 9,
              spacing: 1.5,
              shadows: _photoHalo)),
      const SizedBox(height: 5),
      Text(title,
          style: GoogleFonts.manrope(
              color: _ink,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
              shadows: _photoHalo)),
    ],
  );

  Widget _buildMiniLinks() => Row(children: [
    Expanded(child: _miniLink('ЖУРНАЛ ТРЕНИРОВОК', widget.onOpenLog)),
    const SizedBox(width: 10),
    Expanded(child: _miniLink('ПРОГРЕСС И ЗАМЕРЫ', widget.onOpenProgress)),
  ]);

  Widget _miniLink(String label, VoidCallback action) => GestureDetector(
    onTap: action,
    child: Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
      decoration: BoxDecoration(
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                _labelStyle(color: _muted, size: 8, spacing: .45))),
        Icon(Icons.arrow_outward_rounded, color: _accent, size: 14),
      ]),
    ),
  );

  Widget _buildFooterActions() => Row(children: [
    Icon(Icons.insights_rounded, color: _accent, size: 15),
    const SizedBox(width: 7),
    Expanded(
        child: Text(
            'Данные рассчитаны по завершённым тренировкам и рабочим подходам.',
            style: GoogleFonts.inter(
                color: _muted, fontSize: 9, height: 1.35))),
  ]);

  Widget _emptyState(String title, String subtitle) => Container(
    width: double.infinity,
    padding:
    const EdgeInsets.symmetric(vertical: 30, horizontal: 18),
    decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line)),
    child: Column(children: [
      Icon(Icons.query_stats_rounded, color: _muted, size: 25),
      const SizedBox(height: 10),
      Text(title,
          textAlign: TextAlign.center,
          style: GoogleFonts.manrope(
              color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(subtitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              color: _muted, fontSize: 10, height: 1.4)),
    ]),
  );

  TextStyle _labelStyle({
    required Color color,
    required double size,
    required double spacing,
    List<Shadow>? shadows,
  }) =>
      GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: spacing,
        shadows: shadows,
      );

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  String _monthShort(int month) => const [
    'ЯНВ', 'ФЕВ', 'МАР', 'АПР', 'МАЙ', 'ИЮН',
    'ИЮЛ', 'АВГ', 'СЕН', 'ОКТ', 'НОЯ', 'ДЕК'
  ][month - 1];
}

class _MuscleStat {
  final String key;
  final String name;
  final Color color;
  double volume = 0;
  int sets = 0;
  final Set<String> exerciseIds = {};
  final Set<DateTime> workoutDates = {};

  _MuscleStat({required this.key, required this.name, required this.color});
}

class _DnaBucket {
  final String label;
  final DateTime from;
  final DateTime to;
  final List<double> values;
  _DnaBucket({
    required this.label,
    required this.from,
    required this.to,
    required this.values,
  });
}

class _MuscleDonutPainter extends CustomPainter {
  final List<_MuscleStat> stats;
  final String? selectedKey;
  final double total;
  final Color track;
  final Color muted;
  final Color accent;
  final bool dark;

  _MuscleDonutPainter({
    required this.stats,
    required this.selectedKey,
    required this.total,
    required this.track,
    required this.muted,
    required this.accent,
    required this.dark,
  });

  /// Единая геометрия кольца для рисования и хит-теста.
  static double radiusFor(Size size) => math.min(size.width * .30, 108.0);
  static double strokeFor(double radius) => math.max(34.0, radius * .40);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = radiusFor(size);
    final stroke = strokeFor(radius);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final halo = Paint()
      ..shader = RadialGradient(colors: [
        accent.withOpacity(dark ? .14 : .08),
        accent.withOpacity(0)
      ]).createShader(Rect.fromCircle(center: center, radius: radius + 50));
    canvas.drawCircle(center, radius + 50, halo);
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = track.withOpacity(.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    if (total <= 0 || stats.isEmpty) return;

    final hasSelection = selectedKey != null;
    const gap = .045;
    var cursor = -math.pi / 2;
    for (final stat in stats) {
      final rawSweep = stat.volume / total * math.pi * 2;
      final sweep = math.max(.006, rawSweep - gap).toDouble();
      final selected = stat.key == selectedKey;
      final color = stat.color;

      // Выбранный сектор: чуть выдвинут наружу, толще, с ярким свечением
      // и светлым ядром. Остальные заметно гаснут.
      final arcRadius = selected ? radius + 3 : radius;
      final arcRect = Rect.fromCircle(center: center, radius: arcRadius);
      final width = selected ? stroke + 6 : stroke;
      final opacity = selected
          ? 1.0
          : hasSelection
          ? (dark ? .34 : .42)
          : (dark ? .88 : .95);

      if (selected) {
        canvas.drawArc(
            arcRect,
            cursor,
            sweep,
            false,
            Paint()
              ..color = color.withOpacity(.62)
              ..style = PaintingStyle.stroke
              ..strokeWidth = width + 18
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
      }
      canvas.drawArc(
          arcRect,
          cursor,
          sweep,
          false,
          Paint()
            ..color = color.withOpacity(opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.butt);
      if (selected) {
        // Светлое ядро сегмента — эффект подсветки изнутри.
        canvas.drawArc(
            arcRect,
            cursor,
            sweep,
            false,
            Paint()
              ..color = Colors.white.withOpacity(.26)
              ..style = PaintingStyle.stroke
              ..strokeWidth = width * .34
              ..strokeCap = StrokeCap.butt);
      }

      final middle = cursor + rawSweep / 2;
      final labelRadius = radius + stroke * .62 + 18;
      final anchor = Offset(center.dx + math.cos(middle) * labelRadius,
          center.dy + math.sin(middle) * labelRadius);
      final share = stat.volume / total * 100;
      final label = '${stat.name}  ${share.toStringAsFixed(0)}%';
      final labelColor = selected
          ? color
          : (dark ? const Color(0xFFE0E7DF) : const Color(0xFF354139))
          .withOpacity(hasSelection ? .55 : 1);
      final style = TextStyle(
          color: labelColor,
          fontSize: size.width < 350 ? 8 : (selected ? 9.5 : 9),
          fontWeight: selected ? FontWeight.w900 : FontWeight.w600);
      final tp = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…')
        ..layout(maxWidth: math.min(104.0, size.width * .31));
      final left = (anchor.dx - tp.width / 2)
          .clamp(2.0, size.width - tp.width - 2.0)
          .toDouble();
      final top = (anchor.dy - tp.height / 2)
          .clamp(2.0, size.height - tp.height - 2.0)
          .toDouble();
      if (selected) {
        final dot = Offset(left - 5, top + tp.height / 2);
        canvas.drawCircle(dot, 2.6, Paint()..color = color);
      }
      tp.paint(canvas, Offset(left, top));
      cursor += rawSweep;
    }

    // Чистая внутренняя кромка — настоящий профиль бублика.
    canvas.drawCircle(
        center,
        radius - stroke / 2 - 2,
        Paint()
          ..color = dark
              ? const Color(0xFF101713).withOpacity(.90)
              : Colors.white.withOpacity(.94));
    canvas.drawCircle(
        center,
        radius - stroke / 2 - 2,
        Paint()
          ..color = muted.withOpacity(.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _MuscleDonutPainter old) =>
      old.stats != stats ||
          old.selectedKey != selectedKey ||
          old.total != total ||
          old.track != track ||
          old.muted != muted ||
          old.accent != accent ||
          old.dark != dark;
}

class _LabBackdropPainter extends CustomPainter {
  final bool dark;
  final Color accent;
  _LabBackdropPainter({required this.dark, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final glowRect = Rect.fromLTWH(size.width * .12, 0, size.width * .9, 440);
    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(.55, -.1),
        radius: 1.0,
        colors: [
          accent.withOpacity(dark ? .075 : .055),
          accent.withOpacity(0)
        ],
      ).createShader(glowRect);
    canvas.drawRect(Offset.zero & size, glow);

    final gridPaint = Paint()
      ..color = (dark ? Colors.white : const Color(0xFF26362B))
          .withOpacity(dark ? .025 : .035)
      ..strokeWidth = .65;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final arcPaint = Paint()
      ..color = accent.withOpacity(dark ? .10 : .075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    final center = Offset(size.width * .82, 190);
    for (int i = 0; i < 5; i++) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: 85 + i * 18),
          math.pi * .78, math.pi * .68, false, arcPaint);
    }
    final cross = Paint()
      ..color = accent.withOpacity(dark ? .15 : .1)
      ..strokeWidth = .8;
    canvas.drawLine(
        Offset(size.width - 22, 126), Offset(size.width - 8, 126), cross);
    canvas.drawLine(
        Offset(size.width - 15, 119), Offset(size.width - 15, 133), cross);
  }

  @override
  bool shouldRepaint(covariant _LabBackdropPainter old) =>
      old.dark != dark || old.accent != accent;
}

class _TrainingDnaPainter extends CustomPainter {
  final List<_DnaBucket> buckets;
  final List<String> groupKeys;
  final List<String> allGroupKeys;
  final int selectedBucket;
  final int highlightIndex;
  final List<Color> colors;
  final Color line;
  final Color muted;
  final Color accent;
  final _LabPeriod period;
  final double progress;

  _TrainingDnaPainter({
    required this.buckets,
    required this.groupKeys,
    required this.allGroupKeys,
    required this.selectedBucket,
    required this.highlightIndex,
    required this.colors,
    required this.line,
    required this.muted,
    required this.accent,
    required this.period,
    required this.progress,
  });

  static double _niceMax(double value) {
    if (value <= 0) return 1;
    final exp = (math.log(value) / math.ln10).floor();
    final base = math.pow(10, exp).toDouble();
    final norm = value / base;
    double nice;
    if (norm <= 1) {
      nice = 1;
    } else if (norm <= 2) {
      nice = 2;
    } else if (norm <= 2.5) {
      nice = 2.5;
    } else if (norm <= 5) {
      nice = 5;
    } else {
      nice = 10;
    }
    return nice * base;
  }

  static String _short(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}м';
    if (v >= 1000) {
      return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}т';
    }
    return v.round().toString();
  }

  void _dash(Canvas canvas, Offset a, Offset b, Paint paint,
      {double dash = 4, double gap = 4}) {
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final end = math.min(d + dash, total);
      canvas.drawLine(a + dir * d, a + dir * end, paint);
      d += dash + gap;
    }
  }

  void _axisLabel(Canvas canvas, String text, double gutter, double y) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            color: muted.withOpacity(.85),
            fontSize: 7,
            fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(canvas, Offset(gutter - 6 - tp.width, y - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const gutter = 30.0;
    const top = 20.0;
    const bottom = 30.0;
    final chartHeight = size.height - top - bottom;
    final chartWidth = size.width - gutter - 4;
    final baseY = top + chartHeight;
    if (chartHeight <= 0 || chartWidth <= 0 || buckets.isEmpty) return;

    double bucketTotal(_DnaBucket b) {
      var sum = 0.0;
      for (final k in groupKeys) {
        final i = allGroupKeys.indexOf(k);
        if (i >= 0 && i < b.values.length) sum += b.values[i];
      }
      return sum;
    }

    final totals = buckets.map(bucketTotal).toList();
    final maxTotal = totals.fold<double>(0, (a, b) => a > b ? a : b);
    final niceMax = _niceMax(maxTotal);
    final slot = chartWidth / buckets.length;
    final barWidth = math.max(4.0, math.min(34.0, slot * .62));
    final hasSelection = selectedBucket >= 0;

    // Пунктирная сетка с подписями объёма слева.
    final gridPaint = Paint()
      ..color = line.withOpacity(.7)
      ..strokeWidth = 1;
    for (final f in const [1.0, .5]) {
      final y = top + chartHeight * (1 - f);
      _dash(canvas, Offset(gutter, y), Offset(size.width, y), gridPaint);
      _axisLabel(canvas, _short(niceMax * f), gutter, y);
    }
    canvas.drawLine(
        Offset(gutter, baseY),
        Offset(size.width, baseY),
        Paint()
          ..color = line
          ..strokeWidth = 1);
    _axisLabel(canvas, '0', gutter, baseY);

    for (int i = 0; i < buckets.length; i++) {
      final total = totals[i];
      final x = gutter + i * slot + (slot - barWidth) / 2;
      final selected = selectedBucket == i;
      final columnRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 4, top - 4, barWidth + 8, chartHeight + 8),
          const Radius.circular(8));

      if (selected) {
        canvas.drawRRect(
            columnRect,
            Paint()
              ..color = accent.withOpacity(.12)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      }

      if (total <= 0) {
        // День без нагрузки — тихая точка на базовой линии.
        canvas.drawCircle(Offset(x + barWidth / 2, baseY - 2), 1.8,
            Paint()..color = muted.withOpacity(.45));
      } else {
        final heights = <double>[];
        var lastVisible = -1;
        for (int k = 0; k < groupKeys.length; k++) {
          final si = allGroupKeys.indexOf(groupKeys[k]);
          final v = (si >= 0 && si < buckets[i].values.length)
              ? buckets[i].values[si]
              : 0.0;
          final h = v <= 0
              ? 0.0
              : math.max(2.0, chartHeight * v / niceMax) * progress;
          heights.add(h);
          if (h > 0) lastVisible = k;
        }

        // Выбранный столбец горит полностью, остальные гаснут.
        final barOpacity = selected
            ? 1.0
            : hasSelection
            ? .42
            : .82;

        var accumulated = 0.0;
        var topY = baseY;
        for (int k = 0; k < groupKeys.length; k++) {
          final h = heights[k];
          if (h <= 0) continue;
          final si = allGroupKeys.indexOf(groupKeys[k]);
          final color = colors[si % colors.length];
          final gapPx = (k != lastVisible && h > 3.5) ? 1.5 : 0.0;
          final y = baseY - accumulated - h;
          final rect = Rect.fromLTWH(x, y, barWidth, h - gapPx);
          final paint = Paint()..color = color.withOpacity(barOpacity);
          if (k == lastVisible) {
            final r = math.min(5.0, barWidth / 2);
            canvas.drawRRect(
                RRect.fromRectAndCorners(rect,
                    topLeft: Radius.circular(r),
                    topRight: Radius.circular(r)),
                paint);
          } else {
            canvas.drawRect(rect, paint);
          }
          accumulated += h;
          topY = y;
        }

        // Подпись суммарного объёма над стеком.
        if (slot >= 24 && progress > .35) {
          final tp = TextPainter(
            text: TextSpan(
              text: _short(total),
              style: TextStyle(
                color: (selected ? accent : muted).withOpacity(
                    progress * (hasSelection && !selected ? .55 : 1)),
                fontSize: 7.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          tp.paint(canvas,
              Offset(x + (barWidth - tp.width) / 2, topY - 12));
        }
      }

      if (selected) {
        canvas.drawRRect(
            columnRect,
            Paint()
              ..color = accent.withOpacity(.9)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3);
      }

      final labelTp = TextPainter(
        text: TextSpan(
          text: buckets[i].label,
          style: TextStyle(
            color: selected ? accent : muted,
            fontSize: period == _LabPeriod.all ? 7.5 : 8,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: slot + 6);
      labelTp.paint(
          canvas,
          Offset(gutter + i * slot + (slot - labelTp.width) / 2,
              size.height - 20));

      // Акцентная точка под текущим днём / неделей / месяцем.
      if (i == highlightIndex) {
        canvas.drawCircle(
            Offset(gutter + i * slot + slot / 2, size.height - 7),
            1.8,
            Paint()..color = accent);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrainingDnaPainter old) =>
      old.buckets != buckets ||
          old.selectedBucket != selectedBucket ||
          old.highlightIndex != highlightIndex ||
          old.groupKeys != groupKeys ||
          old.allGroupKeys != allGroupKeys ||
          old.line != line ||
          old.muted != muted ||
          old.accent != accent ||
          old.period != period ||
          old.progress != progress;
}
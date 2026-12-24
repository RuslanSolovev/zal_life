// features/fitness/database/ui/screens/completed_programs_screen.dart
//
// ZAL LIFE — COMPLETED PROGRAMS
// История программ с поддержкой глобальной темы.

import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../providers/fitness_provider.dart';
import 'program_summary_screen.dart';
import 'package:zal_life/theme/zal_theme.dart';

/// Стили теперь — геттеры, чтобы цвета брались из фасада Zal на каждый build.
class _T {
  static TextStyle get title => GoogleFonts.manrope(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.25,
    height: 1.05,
    color: Zal.ink,
  );

  static TextStyle get title2 => GoogleFonts.manrope(
    fontSize: 21,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
    color: Zal.ink,
  );

  static TextStyle get headline => GoogleFonts.manrope(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: Zal.ink,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Zal.muted,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Zal.muted,
  );

  static TextStyle get overline => GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.35,
    color: Zal.muted,
  );

  static TextStyle num(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

class CompletedProgramsScreen extends StatefulWidget {
  final bool isDark;

  const CompletedProgramsScreen({super.key, this.isDark = false});

  @override
  State<CompletedProgramsScreen> createState() =>
      _CompletedProgramsScreenState();
}

class _CompletedProgramsScreenState extends State<CompletedProgramsScreen> {
  String _filter = 'all';

  ({IconData icon, String label, Color color, Color soft}) _statusInfo(
      ProgramSessionStatus status,
      ) {
    switch (status) {
      case ProgramSessionStatus.completed:
        return (
        icon: Icons.check_rounded,
        label: 'ЗАВЕРШЕНА',
        color: Zal.sage,
        soft: Zal.sageSoft
        );
      case ProgramSessionStatus.abandoned:
        return (
        icon: Icons.flag_rounded,
        label: 'БРОШЕНА',
        color: Zal.rose,
        soft: Zal.roseSoft
        );
      case ProgramSessionStatus.paused:
        return (
        icon: Icons.pause_rounded,
        label: 'ПАУЗА',
        color: Zal.yellow,
        soft: Zal.yellowSoft
        );
      case ProgramSessionStatus.active:
        return (
        icon: Icons.play_arrow_rounded,
        label: 'АКТИВНА',
        color: Zal.sage,
        soft: Zal.sageSoft
        );
    }
  }

  IconData _iconForMetric(String key) {
    switch (key) {
      case 'kg':
        return Icons.scale_rounded;
      case 'km':
        return Icons.route_rounded;
      case 'rounds':
        return Icons.sports_mma_rounded;
      case 'sec':
        return Icons.schedule_rounded;
      case 'punches':
        return Icons.front_hand_rounded;
      case 'kcal':
        return Icons.local_fire_department_rounded;
      default:
        return Icons.insights_rounded;
    }
  }

  Color _colorForMetric(String key) {
    switch (key) {
      case 'kg':
        return Zal.sage;
      case 'km':
        return Zal.blue;
      case 'rounds':
        return Zal.yellow;
      case 'sec':
        return Zal.forest;
      case 'punches':
        return Zal.rose;
      case 'kcal':
        return Zal.peach;
      default:
        return Zal.muted;
    }
  }

  String _formatMetricValue(String key, double v) {
    switch (key) {
      case 'kg':
        return v >= 1000
            ? '${(v / 1000).toStringAsFixed(1)} т'
            : '${v.toStringAsFixed(0)} кг';
      case 'km':
        return '${v.toStringAsFixed(v >= 10 ? 1 : 2)} км';
      case 'rounds':
        return '${v.toStringAsFixed(0)} р.';
      case 'sec':
        if (v >= 3600) {
          final h = (v / 3600).floor();
          final m = ((v % 3600) / 60).round();
          return '${h}ч ${m}м';
        }
        return '${(v / 60).toStringAsFixed(0)} мин';
      case 'punches':
        return v.toStringAsFixed(0);
      case 'kcal':
        return '${v.toStringAsFixed(0)} ккал';
      default:
        return v.toStringAsFixed(0);
    }
  }

  ({String value, String label, String key}) _dominantOfTotals(
      Map<String, double> m,
      ) {
    if ((m['km'] ?? 0) > 0) {
      return (
      value: m['km']!.toStringAsFixed(m['km']! >= 10 ? 1 : 2),
      label: 'КМ',
      key: 'km'
      );
    }
    if ((m['rounds'] ?? 0) > 0) {
      return (
      value: m['rounds']!.toStringAsFixed(0),
      label: 'РАУНДЫ',
      key: 'rounds'
      );
    }
    if ((m['kg'] ?? 0) > 0) {
      final kg = m['kg']!;
      return (
      value: kg >= 1000
          ? '${(kg / 1000).toStringAsFixed(1)} т'
          : kg.toStringAsFixed(0),
      label: kg >= 1000 ? 'ТОННАЖ' : 'КГ',
      key: 'kg'
      );
    }
    if ((m['sec'] ?? 0) > 0) {
      final sec = m['sec']!;
      return (
      value: sec >= 3600
          ? (sec / 3600).toStringAsFixed(1)
          : (sec / 60).toStringAsFixed(0),
      label: sec >= 3600 ? 'ЧАСЫ' : 'МИН',
      key: 'sec'
      );
    }
    return (value: '—', label: '—', key: 'other');
  }

  ({String value, String label, String key}) _dominantOfSession(
      ProgramSession session,
      ) {
    var m = session.totalByMetricCompleted;
    if (m.isEmpty && session.totalVolumeCompleted > 0) {
      m = {'kg': session.totalVolumeCompleted};
    }
    return _dominantOfTotals(m);
  }

  Map<String, double> _totalMetricAcrossSessions(
      List<ProgramSession> sessions,
      ) {
    final result = <String, double>{};
    for (final s in sessions) {
      final m = s.totalByMetricCompleted;
      if (m.isNotEmpty) {
        m.forEach((k, v) => result[k] = (result[k] ?? 0) + v);
      } else if (s.totalVolumeCompleted > 0) {
        result['kg'] = (result['kg'] ?? 0) + s.totalVolumeCompleted;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();
    final allSessions = provider.sessions
        .where((s) => s.status != ProgramSessionStatus.active)
        .toList();

    final filtered = allSessions.where((s) {
      switch (_filter) {
        case 'completed':
          return s.status == ProgramSessionStatus.completed;
        case 'abandoned':
          return s.status == ProgramSessionStatus.abandoned;
        case 'paused':
          return s.status == ProgramSessionStatus.paused;
        default:
          return true;
      }
    }).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));

    return Scaffold(
      backgroundColor: Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildIntro(allSessions)),
          SliverToBoxAdapter(child: _buildStatsStrip(allSessions)),
          SliverToBoxAdapter(child: _buildFilters(allSessions)),
          const SliverToBoxAdapter(child: SizedBox(height: 22)),
          if (filtered.isEmpty)
            SliverFillRemaining(
                hasScrollBody: false, child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                      _buildSessionCard(filtered[index], provider),
                  childCount: filtered.length,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 34)),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      backgroundColor: Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 68,
      leading: Padding(
        padding: const EdgeInsets.only(left: 18, top: 7, bottom: 7),
        child: _circleButton(
          Icons.arrow_back_rounded,
              () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
        ),
      ),
      title: Text(
        'История',
        style: GoogleFonts.manrope(
          color: Zal.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      centerTitle: false,
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Zal.paper,
          shape: BoxShape.circle,
          border: Border.all(color: Zal.line),
        ),
        child: Icon(icon, color: Zal.ink, size: 19),
      ),
    );
  }

  Widget _buildIntro(List<ProgramSession> sessions) {
    final completed = sessions
        .where((s) => s.status == ProgramSessionStatus.completed)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            completed == 0
                ? 'Здесь собраны твои тренировочные циклы.'
                : '$completed завершённых ${_getProgramsWord(completed)}. Каждый цикл — часть прогресса.',
            style: _T.body.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  String _getProgramsWord(int n) {
    final n10 = n % 10, n100 = n % 100;
    if (n100 >= 11 && n100 <= 14) return 'программ';
    if (n10 == 1) return 'программа';
    if (n10 >= 2 && n10 <= 4) return 'программы';
    return 'программ';
  }

  Widget _buildStatsStrip(List<ProgramSession> sessions) {
    final completed = sessions
        .where((s) => s.status == ProgramSessionStatus.completed)
        .length;
    final workouts = sessions.fold<int>(
        0, (sum, s) => sum + s.totalWorkoutsCompleted);
    final dominant = _dominantOfTotals(_totalMetricAcrossSessions(sessions));

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Zal.line),
          bottom: BorderSide(color: Zal.line),
        ),
      ),
      child: Row(
        children: [
          _buildStatCell('$completed', 'ЗАВЕРШЕНО'),
          _vDivider(),
          _buildStatCell('$workouts', 'ТРЕНИРОВОК'),
          _vDivider(),
          _buildStatCell(dominant.value, dominant.label),
        ],
      ),
    );
  }

  Widget _buildStatCell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _T.num(GoogleFonts.manrope(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: Zal.ink,
            )),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _T.overline.copyWith(fontSize: 8, letterSpacing: 1),
          ),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(width: 1, height: 31, color: Zal.line);

  Widget _buildFilters(List<ProgramSession> sessions) {
    int countOf(String id) {
      switch (id) {
        case 'completed':
          return sessions
              .where((s) => s.status == ProgramSessionStatus.completed)
              .length;
        case 'abandoned':
          return sessions
              .where((s) => s.status == ProgramSessionStatus.abandoned)
              .length;
        case 'paused':
          return sessions
              .where((s) => s.status == ProgramSessionStatus.paused)
              .length;
        default:
          return sessions.length;
      }
    }

    const filters = [
      ('all', 'Все'),
      ('completed', 'Завершено'),
      ('abandoned', 'Брошено'),
      ('paused', 'Пауза'),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final f = filters[index];
          final selected = _filter == f.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _filter = f.$1);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: selected ? Zal.forest : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: selected ? Zal.forest : Zal.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f.$2,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : Zal.ink,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${countOf(f.$1)}',
                    style: _T.num(GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white.withOpacity(.7)
                          : Zal.muted,
                    )),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSessionCard(
      ProgramSession session, FitnessProvider provider) {
    WorkoutProgram? program;
    try {
      program = provider.programs.firstWhere((p) => p.id == session.programId);
    } catch (_) {
      program = null;
    }

    final name = program?.name ?? 'Удалённая программа';
    final status = _statusInfo(session.status);
    final duration = session.endDate != null
        ? session.endDate!.difference(session.startDate).inDays
        : DateTime.now().difference(session.startDate).inDays;
    final completedDays = session.daySessions
        .where((d) => d.status == DaySessionStatus.completed)
        .length;
    final totalDays = session.daySessions.length;
    final dominant = _dominantOfSession(session);
    final cover = program?.backgroundImage;
    final hasCover = cover != null && cover.isNotEmpty;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        if (session.status == ProgramSessionStatus.completed &&
            program != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider.value(
                value: provider,
                child: ProgramSummaryScreen(
                    session: session, program: program!, isDark: false),
              ),
            ),
          );
        } else {
          _showSessionDetails(session, program);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Zal.paper,
          borderRadius: BorderRadius.circular(23),
          boxShadow: [
            BoxShadow(
              color: Zal.forest.withOpacity(.06),
              blurRadius: 22,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 174,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(program, hasCover),
                  if (hasCover)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x08000000),
                            const Color(0xB8000000),
                          ],
                        ),
                      ),
                    )
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Zal.paperAlt, Zal.sageSoft],
                        ),
                      ),
                    ),
                  Positioned(
                    top: 14,
                    left: 15,
                    child:
                    _buildStatusBadge(session.status, onCover: hasCover),
                  ),
                  if (!hasCover &&
                      program?.emoji != null &&
                      program!.emoji!.isNotEmpty)
                    Positioned(
                      right: 20,
                      top: 18,
                      child: Text(
                        program.emoji!,
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 17,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _T.title2.copyWith(
                            color: hasCover ? Colors.white : Zal.ink,
                            fontSize: 21,
                            height: 1.12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${_formatDate(session.startDate)}  —  '
                              '${session.endDate != null ? _formatDate(session.endDate!) : 'сейчас'}',
                          style: _T.caption.copyWith(
                            color: hasCover
                                ? Colors.white.withOpacity(.78)
                                : Zal.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (session.status == ProgramSessionStatus.completed) ...[
                    Row(
                      children: [
                        Text(
                          'ВЫПОЛНЕНО',
                          style:
                          _T.overline.copyWith(fontSize: 9, letterSpacing: 1.1),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$completedDays / $totalDays',
                          style: _T.num(_T.caption.copyWith(
                              fontWeight: FontWeight.w800, color: Zal.ink)),
                        ),
                        const Spacer(),
                        Text(
                          '${(session.progressPercent * 100).toInt()}%',
                          style: _T.num(GoogleFonts.manrope(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: status.color)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: session.progressPercent.clamp(0.0, 1.0),
                        backgroundColor: Zal.paperAlt,
                        valueColor: AlwaysStoppedAnimation(status.color),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 17),
                  ],
                  Row(
                    children: [
                      _buildInlineStat(Icons.calendar_today_rounded,
                          '$duration', 'дн.'),
                      const SizedBox(width: 17),
                      _buildInlineStat(Icons.fitness_center_rounded,
                          '${session.totalWorkoutsCompleted}', 'трен.'),
                      if (dominant.key != 'other') ...[
                        const SizedBox(width: 17),
                        Flexible(
                            child: _buildInlineStat(
                                _iconForMetric(dominant.key),
                                dominant.value,
                                dominant.label.toLowerCase())),
                      ],
                      const Spacer(),
                      Icon(Icons.arrow_forward_rounded,
                          size: 17, color: Zal.muted),
                    ],
                  ),
                  if (session.totalByMetricCompleted.length > 1 ||
                      session.totalVolumeCompleted > 0) ...[
                    const SizedBox(height: 15),
                    Container(height: 1, color: Zal.line),
                    const SizedBox(height: 13),
                    _buildMetricChips(session),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverImage(WorkoutProgram? program, bool hasCover) {
    if (hasCover) {
      return _AppImage(
        path: program!.backgroundImage,
        fit: BoxFit.cover,
        fallback: ColoredBox(color: Zal.paperAlt),
      );
    }
    final emoji = program?.emoji;
    final hasEmoji = emoji != null && emoji.isNotEmpty;
    final initial = (program?.name.isNotEmpty ?? false)
        ? program!.name.trim()[0].toUpperCase()
        : '?';
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Zal.paperAlt),
        Positioned(
          right: -14,
          bottom: -62,
          child: Text(
            hasEmoji ? emoji! : initial,
            style: TextStyle(
              fontSize: 190,
              fontWeight: FontWeight.w900,
              color: Zal.forest.withOpacity(.055),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgramThumb(WorkoutProgram? program) {
    final bg = program?.backgroundImage;
    final hasBg = bg != null && bg.isNotEmpty;
    final emoji = program?.emoji;
    final hasEmoji = emoji != null && emoji.isNotEmpty;
    final initial = (program?.name.isNotEmpty ?? false)
        ? program!.name.trim()[0].toUpperCase()
        : '?';
    Widget content;
    if (hasBg) {
      content = _AppImage(
          path: bg, fit: BoxFit.cover, fallback: _thumbFallback(initial));
    } else if (hasEmoji) {
      content = Container(
        color: Zal.paperAlt,
        alignment: Alignment.center,
        child: Text(emoji, style: const TextStyle(fontSize: 19)),
      );
    } else {
      content = _thumbFallback(initial);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(width: 48, height: 48, child: content),
    );
  }

  Widget _thumbFallback(String initial) => Container(
    color: Zal.paperAlt,
    alignment: Alignment.center,
    child: Text(initial, style: _T.title2.copyWith(color: Zal.sage)),
  );

  Widget _buildStatusBadge(ProgramSessionStatus status,
      {bool onCover = false}) {
    final s = _statusInfo(status);
    final foreground = onCover ? Colors.white : s.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: onCover ? Colors.black.withOpacity(.34) : s.soft,
        borderRadius: BorderRadius.circular(20),
        border: onCover
            ? Border.all(color: Colors.white.withOpacity(.18))
            : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(s.icon, size: 12, color: foreground),
        const SizedBox(width: 5),
        Text(
          s.label,
          style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: .65,
              color: foreground),
        ),
      ]),
    );
  }

  Widget _buildInlineStat(IconData icon, String value, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: Zal.muted),
      const SizedBox(width: 5),
      Text(
        value,
        style: _T.num(
            _T.caption.copyWith(fontWeight: FontWeight.w800, color: Zal.ink)),
      ),
      const SizedBox(width: 3),
      Text(label, style: _T.caption.copyWith(fontSize: 10)),
    ]);
  }

  Widget _buildMetricChips(ProgramSession session) {
    var metrics = session.totalByMetricCompleted;
    if (metrics.isEmpty && session.totalVolumeCompleted > 0) {
      metrics = {'kg': session.totalVolumeCompleted};
    }
    if (metrics.isEmpty) return const SizedBox.shrink();

    final chips = <Widget>[];
    void add(String key) {
      final value = metrics[key] ?? 0;
      if (value <= 0) return;
      final color = _colorForMetric(key);
      chips.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Zal.canvas,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_iconForMetric(key), size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            _formatMetricValue(key, value),
            style: _T.num(_T.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Zal.ink)),
          ),
        ]),
      ));
    }

    for (final key in ['kg', 'km', 'rounds', 'sec', 'punches', 'kcal']) {
      add(key);
    }
    return Wrap(spacing: 7, runSpacing: 7, children: chips);
  }

  void _showSessionDetails(ProgramSession session, WorkoutProgram? program) {
    final status = _statusInfo(session.status);
    var metrics = session.totalByMetricCompleted;
    if (metrics.isEmpty && session.totalVolumeCompleted > 0) {
      metrics = {'kg': session.totalVolumeCompleted};
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * .88),
        decoration: BoxDecoration(
          color: Zal.canvas,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Zal.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(children: [
                  _buildProgramThumb(program),
                  const SizedBox(width: 12),
                  _buildStatusBadge(session.status),
                ]),
                const SizedBox(height: 17),
                Text(
                  program?.name ?? 'Удалённая программа',
                  style: _T.title2.copyWith(fontSize: 25),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatDate(session.startDate)} — '
                      '${session.endDate != null ? _formatDate(session.endDate!) : 'сейчас'}',
                  style: _T.caption,
                ),
                const SizedBox(height: 27),
                _sectionLabel('ДЕТАЛИ'),
                const SizedBox(height: 9),
                _detailGroup([
                  _detailData(Icons.calendar_today_rounded, 'Дата начала',
                      _formatDate(session.startDate)),
                  _detailData(
                      Icons.flag_rounded,
                      'Дата конца',
                      session.endDate != null
                          ? _formatDate(session.endDate!)
                          : '—'),
                  _detailData(Icons.schedule_rounded, 'Длительность',
                      '${session.durationDays} дн.'),
                  _detailData(Icons.fitness_center_rounded, 'Тренировок',
                      '${session.totalWorkoutsCompleted}'),
                  _detailData(Icons.remove_circle_outline_rounded,
                      'Пропущено', '${session.totalWorkoutsSkipped}'),
                  _detailData(
                      Icons.speed_rounded,
                      'Средний RPE',
                      session.averageRpe > 0
                          ? session.averageRpe.toStringAsFixed(1)
                          : '—'),
                  _detailData(Icons.local_fire_department_rounded,
                      'Макс. серия', '${session.longestStreak} дн.'),
                ]),
                if (metrics.isNotEmpty) ...[
                  const SizedBox(height: 23),
                  _sectionLabel('МЕТРИКИ'),
                  const SizedBox(height: 9),
                  _detailGroup(metrics.entries
                      .map((e) => _detailData(
                    _iconForMetric(e.key),
                    _metricLabel(e.key),
                    _formatMetricValue(e.key, e.value),
                  ))
                      .toList()),
                ],
                const SizedBox(height: 22),
                if (session.status == ProgramSessionStatus.paused)
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(ctx);
                        await context
                            .read<FitnessProvider>()
                            .resumeProgramSession(session.id);
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Zal.forest,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17))),
                      child: Text(
                        'ВОЗОБНОВИТЬ',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1),
                      ),
                    ),
                  ),
                if (session.status == ProgramSessionStatus.abandoned)
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: status.soft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(children: [
                      Icon(Icons.info_outline_rounded,
                          color: status.color, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(
                              'Программа была брошена. Начните новую, чтобы продолжить.',
                              style: _T.caption.copyWith(
                                  height: 1.45, color: Zal.ink))),
                    ]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String value) =>
      Text(value, style: _T.overline.copyWith(color: Zal.sage));

  ({IconData icon, String label, String value}) _detailData(
      IconData icon, String label, String value) =>
      (icon: icon, label: label, value: value);

  Widget _detailGroup(
      List<({IconData icon, String label, String value})> rows,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Zal.paper,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            _buildDetailRow(rows[i].icon, rows[i].label, rows[i].value),
            if (i != rows.length - 1) Container(height: 1, color: Zal.line),
          ],
        ],
      ),
    );
  }

  String _metricLabel(String key) {
    switch (key) {
      case 'kg':
        return 'Тоннаж';
      case 'km':
        return 'Дистанция';
      case 'rounds':
        return 'Раунды';
      case 'sec':
        return 'Время';
      case 'punches':
        return 'Удары';
      case 'kcal':
        return 'Калории';
      default:
        return key;
    }
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        Icon(icon, size: 16, color: Zal.sage),
        const SizedBox(width: 11),
        Expanded(
            child: Text(label,
                style: _T.caption.copyWith(
                    color: Zal.muted, fontWeight: FontWeight.w600))),
        Text(
          value,
          style: _T.num(_T.caption.copyWith(
              fontSize: 13, fontWeight: FontWeight.w800, color: Zal.ink)),
        ),
      ]),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(38, 45, 38, 50),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
                color: Zal.paperAlt, shape: BoxShape.circle),
            child: Icon(Icons.auto_graph_rounded,
                size: 30, color: Zal.sage),
          ),
          const SizedBox(height: 22),
          Text(
            'История начнётся здесь',
            textAlign: TextAlign.center,
            style: _T.title2.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            'Завершённые и приостановленные программы появятся здесь.',
            textAlign: TextAlign.center,
            style: _T.body.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'май',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  final double? width;
  final double? height;

  const _AppImage({
    this.path,
    this.fit = BoxFit.cover,
    this.fallback,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final p = path;
    final fb = fallback ?? const SizedBox.shrink();
    if (p == null || p.isEmpty) return fb;
    if (p.startsWith('assets/')) {
      return Image.asset(p,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, __, ___) => fb);
    }
    if (p.startsWith('http')) {
      return CachedNetworkImage(
          imageUrl: p,
          fit: fit,
          width: width,
          height: height,
          placeholder: (_, __) => fb,
          errorWidget: (_, __, ___) => fb);
    }
    return Image.file(File(p),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => fb);
  }
}
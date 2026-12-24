// features/fitness/database/ui/screens/active_program_screen.dart
// ZAL LIFE — Active Program / Light Editorial Performance
// 🆕 Адаптировано под глобальную тему ZalThemeProvider.

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/theme/zal_theme.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';
import 'workout_execution_screen.dart';
import 'program_summary_screen.dart';
import 'program_builder_screen.dart';

// 🆕 Proxy to Global Theme
class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;

  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;

  static Color get forest => Zal.forest;
  static Color get lime => Zal.lime;
  static Color get limeDark => Zal.limeDark;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;

  static Color get rose => Zal.rose;
  static Color get roseSoft => Zal.roseSoft;

  static Color get peach => Zal.peach;
  static Color get peachSoft => Zal.peachSoft;

  static Color get blue => Zal.blue;
  static Color get blueSoft => Zal.blueSoft;

  static Color get track => Zal.track;
}

class ActiveProgramScreen extends StatefulWidget {
  final WorkoutProgram program;
  final bool isDark;

  const ActiveProgramScreen({
    super.key,
    required this.program,
    required this.isDark,
  });

  @override
  State<ActiveProgramScreen> createState() => _ActiveProgramScreenState();
}

class _ActiveProgramScreenState extends State<ActiveProgramScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressAnimController;
  Animation<double>? _progressAnimation;

  @override
  void initState() {
    super.initState();

    _progressAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _progressAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(
        parent: _progressAnimController,
        curve: Curves.easeOutCubic,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkIfCompleted();
      _animateProgress();
    });
  }

  @override
  void dispose() {
    _progressAnimController.dispose();
    super.dispose();
  }

  void _animateProgress() {
    if (!mounted) return;

    final provider = context.read<FitnessProvider>();

    final session = provider.sessions.where((s) =>
    s.programId == widget.program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.completed ||
            s.status == ProgramSessionStatus.paused)).firstOrNull;

    if (session == null) return;

    _progressAnimation = Tween<double>(
      begin: 0,
      end: session.progressPercent.clamp(0.0, 1.0).toDouble(),
    ).animate(
      CurvedAnimation(
        parent: _progressAnimController,
        curve: Curves.easeOutCubic,
      ),
    );

    _progressAnimController
      ..reset()
      ..forward();

    if (mounted) setState(() {});
  }

  void _checkIfCompleted() {
    if (!mounted) return;

    final session = context
        .read<FitnessProvider>()
        .sessions
        .where((s) => s.programId == widget.program.id)
        .firstOrNull;

    if (session?.status == ProgramSessionStatus.completed) {
      _showCompletionScreen(session!);
    }
  }

  ({IconData icon, String value, String unit, String label, Color color, Color soft})
  _dominantOfSession(ProgramSession session) {
    var m = session.totalByMetricCompleted;

    if (m.isEmpty && session.totalVolumeCompleted > 0) {
      m = {'kg': session.totalVolumeCompleted};
    }

    final km = m['km'] ?? 0;
    final rounds = m['rounds'] ?? 0;
    final kg = m['kg'] ?? 0;
    final sec = m['sec'] ?? 0;

    if (km > 0) {
      return (
      icon: Icons.directions_run_rounded,
      value: km.toStringAsFixed(km >= 10 ? 1 : 2),
      unit: 'км',
      label: 'ДИСТАНЦИЯ',
      color: _Zal.blue,
      soft: _Zal.blueSoft,
      );
    }

    if (rounds > 0) {
      return (
      icon: Icons.sports_mma_rounded,
      value: rounds.toStringAsFixed(0),
      unit: 'р.',
      label: 'РАУНДЫ',
      color: _Zal.peach,
      soft: _Zal.peachSoft,
      );
    }

    if (kg > 0) {
      return (
      icon: Icons.fitness_center_rounded,
      value: kg >= 1000
          ? '${(kg / 1000).toStringAsFixed(1)}k'
          : kg.toStringAsFixed(0),
      unit: 'кг',
      label: 'ТОННАЖ',
      color: _Zal.rose,
      soft: _Zal.roseSoft,
      );
    }

    if (sec > 0) {
      return (
      icon: Icons.timer_rounded,
      value: sec >= 3600
          ? (sec / 3600).toStringAsFixed(1)
          : (sec / 60).toStringAsFixed(0),
      unit: sec >= 3600 ? 'ч' : 'м',
      label: 'ВРЕМЯ',
      color: _Zal.limeDark,
      soft: _Zal.sageSoft,
      );
    }

    return (
    icon: Icons.analytics_rounded,
    value: '0',
    unit: '',
    label: 'ОБЪЁМ',
    color: _Zal.muted,
    soft: _Zal.paperAlt,
    );
  }

  ({String value, String unit, Color color}) _dominantOfLog(WorkoutLog log) {
    final m = log.totalByMetric ?? {};

    if ((m['km'] ?? 0) > 0) {
      final v = m['km']!;
      return (
      value: v.toStringAsFixed(v >= 10 ? 1 : 2),
      unit: 'км',
      color: _Zal.blue,
      );
    }

    if ((m['rounds'] ?? 0) > 0) {
      return (
      value: m['rounds']!.toStringAsFixed(0),
      unit: 'р.',
      color: _Zal.peach,
      );
    }

    if ((m['kg'] ?? 0) > 0) {
      final v = m['kg']!;
      return (
      value: v >= 1000
          ? '${(v / 1000).toStringAsFixed(1)}k'
          : v.toStringAsFixed(0),
      unit: 'кг',
      color: _Zal.rose,
      );
    }

    if ((m['sec'] ?? 0) > 0) {
      final sec = m['sec']!;
      return (
      value: sec >= 3600
          ? (sec / 3600).toStringAsFixed(1)
          : sec >= 60
          ? (sec / 60).toStringAsFixed(0)
          : sec.toStringAsFixed(0),
      unit: sec >= 3600
          ? 'ч'
          : sec >= 60
          ? 'м'
          : 'с',
      color: _Zal.limeDark,
      );
    }

    return (value: '—', unit: '', color: _Zal.muted);
  }

  WorkoutLog? _findLogForDay(
      ProgramSession session,
      DaySession daySession,
      FitnessProvider provider,
      ) {
    if (daySession.status != DaySessionStatus.completed ||
        daySession.completedAt == null) {
      return null;
    }

    final target = daySession.completedAt!;
    WorkoutLog? best;
    var bestDiffSec = 60;

    for (final log in provider.logs) {
      if (log.status != WorkoutDayStatus.completed ||
          log.programId != session.programId) {
        continue;
      }

      final diff =
      (log.endTime ?? log.date).difference(target).inSeconds.abs();

      if (diff < bestDiffSec) {
        best = log;
        bestDiffSec = diff;
      }
    }

    return best;
  }

  @override
  Widget build(BuildContext context) {
    // 🆕 Подписка на глобальную тему — пересборка при переключении.
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();

    final session = provider.sessions.where((s) =>
    s.programId == widget.program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.completed ||
            s.status == ProgramSessionStatus.paused)).firstOrNull;

    if (session == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });

      return Scaffold(
        backgroundColor: _Zal.canvas,
        body: Center(
          child: CircularProgressIndicator(color: _Zal.limeDark),
        ),
      );
    }

    if (session.status == ProgramSessionStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionScreen(session);
      });
    }

    final index = session.currentDayIndex;

    final currentDay = index >= 0 && index < widget.program.days.length
        ? widget.program.days[index]
        : null;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBarWithHero(widget.program, session),

          SliverToBoxAdapter(
            child: _buildProgressOverview(session, widget.program),
          ),

          if (session.status == ProgramSessionStatus.paused)
            SliverToBoxAdapter(
              child: _buildPausedBanner(session),
            ),

          if (currentDay != null &&
              session.status == ProgramSessionStatus.active)
            SliverToBoxAdapter(
              child: _buildCurrentDaySection(
                currentDay,
                session,
                provider,
              ),
            ),

          SliverToBoxAdapter(
            child: _buildDayMapSection(
              session,
              widget.program,
              provider,
            ),
          ),

          SliverToBoxAdapter(
            child: _buildActionButtons(session),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 44),
          ),
        ],
      ),
    );
  }

  // HERO — фотография программы сохранена (из program.backgroundImage).
  Widget _buildSliverAppBarWithHero(
      WorkoutProgram program,
      ProgramSession session,
      ) {
    final hasBg = program.backgroundImage != null &&
        program.backgroundImage!.isNotEmpty;

    return SliverAppBar(
      expandedHeight: 258,
      pinned: true,
      floating: false,
      backgroundColor: _Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Padding(
        padding: const EdgeInsets.only(
          left: 16,
          top: 10,
          bottom: 10,
        ),
        child: _heroCircleButton(
          Icons.chevron_left_rounded,
              () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _heroCircleButton(
            Icons.edit_rounded,
                () {
              HapticFeedback.selectionClick();
              _showEditDialog(context, program);
            },
            color: Colors.white,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: PopupMenuButton<String>(
            tooltip: 'Действия программы',
            icon: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.38),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.more_horiz_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            color: _Zal.paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onSelected: (v) => _handleMenuAction(v, session, program),
            itemBuilder: (_) => [
              _menuItem(
                'pause',
                session.status == ProgramSessionStatus.paused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_circle_outline_rounded,
                session.status == ProgramSessionStatus.paused
                    ? 'Возобновить'
                    : 'Приостановить',
                _Zal.peach,
              ),
              _menuItem(
                'edit',
                Icons.edit_outlined,
                'Редактировать',
                _Zal.muted,
              ),
              _menuItem(
                'abandon',
                Icons.flag_outlined,
                'Завершить программу',
                _Zal.rose,
              ),
            ],
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 13,
        ),
        title: Text(
          program.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: Colors.black.withOpacity(.7),
                blurRadius: 9,
              ),
            ],
          ),
        ),
        centerTitle: false,
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hasBg)
              Positioned.fill(
                child: _AppImage(
                  path: program.backgroundImage,
                  fit: BoxFit.cover,
                  fallback: ColoredBox(color: _Zal.forest),
                ),
              )
            else
              ColoredBox(color: _Zal.forest),

            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(.16),
                      Colors.black.withOpacity(.30),
                      Colors.black.withOpacity(.82),
                    ],
                    stops: const [0, .48, 1],
                  ),
                ),
              ),
            ),

            Positioned(
              left: 20,
              right: 20,
              bottom: 66,
              child: _heroEyebrow(session),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 38,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _Zal.canvas.withOpacity(0),
                        _Zal.canvas,
                      ],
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

  Widget _heroEyebrow(ProgramSession session) {
    final paused = session.status == ProgramSessionStatus.paused;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(.38),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withOpacity(.16),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: paused ? _Zal.peach : _Zal.lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                paused ? 'НА ПАУЗЕ' : 'ПРОГРАММА АКТИВНА',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          '${(session.progressPercent * 100).round()}%',
          style: GoogleFonts.manrope(
            color: _Zal.lime,
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }

  Widget _heroCircleButton(
      IconData icon,
      VoidCallback onTap, {
        Color color = Colors.white,
        Color background = const Color(0x66000000),
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(.16),
          ),
        ),
        child: Icon(
          icon,
          color: color,
          size: 19,
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
      String value,
      IconData icon,
      String label,
      Color color,
      ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 11),
          Text(
            label,
            style: GoogleFonts.inter(
              color: value == 'abandon' ? _Zal.rose : _Zal.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // PROGRESS — крупная типографика вместо тяжёлой карточки.
  Widget _buildProgressOverview(
      ProgramSession session,
      WorkoutProgram program,
      ) {
    final metric = _dominantOfSession(session);
    final percent = session.progressPercent.clamp(0.0, 1.0).toDouble();

    final done = session.daySessions
        .where((d) => d.status == DaySessionStatus.completed)
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _eyebrow('ТВОЙ РЕЗУЛЬТАТ'),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${(percent * 100).round()}',
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 55,
                            height: .95,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -3,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 3,
                            top: 5,
                          ),
                          child: Text(
                            '%',
                            style: GoogleFonts.manrope(
                              color: _Zal.limeDark,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _metricPill(
                metric.icon,
                metric.value,
                metric.unit,
                metric.color,
              ),
            ],
          ),

          const SizedBox(height: 18),

          AnimatedBuilder(
            animation: _progressAnimation ?? const AlwaysStoppedAnimation(0),
            builder: (_, __) {
              final v = (_progressAnimation?.value ?? percent)
                  .clamp(0.0, 1.0)
                  .toDouble();

              return ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: _Zal.line),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: v,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [
                                _Zal.sage,
                                _Zal.limeDark,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              _miniStat('$done', 'выполнено'),
              _vDivider(),
              _miniStat('${program.days.length}', 'всего дней'),
              _vDivider(),
              _miniStat('${session.streak}', 'серия'),
              _vDivider(),
              _miniStat('${session.durationDays}', 'дней'),
            ],
          ),

          const SizedBox(height: 19),
          Container(height: 1, color: _Zal.line),
        ],
      ),
    );
  }

  Widget _metricPill(
      IconData icon,
      String value,
      String unit,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 7),
          Text(
            value,
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (unit.isNotEmpty) ...[
            const SizedBox(width: 3),
            Text(
              unit,
              style: GoogleFonts.inter(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 8,
              letterSpacing: .45,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _vDivider() {
    return Container(
      width: 1,
      height: 29,
      margin: const EdgeInsets.symmetric(horizontal: 9),
      color: _Zal.line,
    );
  }

  Widget _eyebrow(
      String text, {
        Color color = const Color(0xFF788278),
      }) {
    // 🆕 Fallback цвет берём из темы
    final resolved = color == const Color(0xFF788279) ? _Zal.muted : color;
    return Text(
      text,
      style: GoogleFonts.inter(
        color: resolved,
        fontSize: 9,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  // PAUSE.
  Widget _buildPausedBanner(ProgramSession session) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _Zal.peachSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              Icons.pause_circle_filled_rounded,
              color: _Zal.peach,
              size: 25,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('ПАУЗА', color: _Zal.peach),
                  const SizedBox(height: 4),
                  Text(
                    'Программа ждёт твоего возвращения',
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                HapticFeedback.selectionClick();
                await context
                    .read<FitnessProvider>()
                    .resumeProgramSession(session.id);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _Zal.peach,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                'Продолжить',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // CURRENT DAY.
  Widget _buildCurrentDaySection(
      WorkoutDay day,
      ProgramSession session,
      FitnessProvider provider,
      ) {
    if (day.isRestDay) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 19, 22, 0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 21, 20, 19),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: _Zal.blueSoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.nights_stay_rounded,
                      color: _Zal.blue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _eyebrow(
                          'ВОССТАНОВЛЕНИЕ',
                          color: _Zal.blue,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'День отдыха',
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${session.currentDayIndex + 1}/${widget.program.days.length}',
                    style: GoogleFonts.manrope(
                      color: _Zal.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                'Восстановление — часть тренировочного плана. '
                    'Дай организму время адаптироваться.',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              _primaryButton(
                'ПЕРЕЙТИ К СЛЕДУЮЩЕМУ ДНЮ',
                Icons.arrow_forward_rounded,
                    () async {
                  HapticFeedback.mediumImpact();
                  await provider.skipCurrentDay(reason: 'День отдыха');
                  if (mounted) {
                    _animateProgress();
                    setState(() {});
                  }
                },
                color: _Zal.blue,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 19, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _Zal.sageSoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color: _Zal.sage,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _eyebrow(
                      'СЕГОДНЯ · ТВОЯ ТРЕНИРОВКА',
                      color: _Zal.sage,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'День ${session.currentDayIndex + 1}',
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _tinyTag('${day.exercises.length} упражн.'),
            ],
          ),

          const SizedBox(height: 23),

          Row(
            children: [
              _eyebrow('ПЛАН ТРЕНИРОВКИ', color: _Zal.muted),
              const Spacer(),
              Text(
                _getEstimatedTime(day),
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          ...day.exercises.take(4).toList().asMap().entries.map((entry) {
            final i = entry.key;
            final ex = entry.value;

            final data = provider.exercises.firstWhere(
                  (e) => e.id == ex.exerciseId,
              orElse: () => Exercise(
                id: '',
                name: 'Упражнение',
              ),
            );

            return Padding(
              padding: EdgeInsets.only(
                bottom: i == day.exercises.take(4).length - 1 ? 0 : 13,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${(i + 1).toString().padLeft(2, '0')}',
                      style: GoogleFonts.manrope(
                        color: _Zal.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _buildExThumb(
                    data.imageUrl,
                    size: 46,
                    radius: 14,
                    accent: _Zal.sage,
                    fallbackEmoji: data.exerciseType.emoji,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${ex.sets.length} подхода',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: _Zal.muted,
                    size: 15,
                  ),
                ],
              ),
            );
          }),

          if (day.exercises.length > 4) ...[
            const SizedBox(height: 12),
            Text(
              '+ ещё ${day.exercises.length - 4} упражнений в тренировке',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 21),

          _primaryButton(
            'НАЧАТЬ ТРЕНИРОВКУ',
            Icons.play_arrow_rounded,
                () => _startTodayWorkout(context, day),
          ),
        ],
      ),
    );
  }

  Widget _tinyTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: _Zal.sageSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: _Zal.sage,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _primaryButton(
      String label,
      IconData icon,
      VoidCallback onTap, {
        Color color = const Color(0xFF24382B),
      }) {
    // 🆕 fallback forest из темы
    final resolved = color == const Color(0xFF24382B) ? _Zal.forest : color;
    final foreground = Colors.white;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: resolved,
          foregroundColor: foreground,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19),
            const SizedBox(width: 9),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                letterSpacing: .65,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExThumb(
      String? url, {
        required double size,
        required double radius,
        required Color accent,
        required String fallbackEmoji,
      }) {
    final hasImage = url != null && url.isNotEmpty;

    final fallback = Text(
      fallbackEmoji,
      style: TextStyle(fontSize: size * .48),
    );

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: accent.withOpacity(.10),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: !hasImage
          ? fallback
          : url!.startsWith('assets/')
          ? Image.asset(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      )
          : url.startsWith('http')
          ? CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            ColoredBox(color: accent.withOpacity(.08)),
        errorWidget: (_, __, ___) => fallback,
      )
          : Image.file(
        File(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  String _getEstimatedTime(WorkoutDay day) {
    var sets = 0;

    for (final ex in day.exercises) {
      sets += ex.sets.length;
    }

    final minutes = sets * 3;

    return minutes < 60
        ? '~$minutes мин'
        : '~${(minutes / 60).toStringAsFixed(1)} ч';
  }

  // PROGRAM ROUTE.
  Widget _buildDayMapSection(
      ProgramSession session,
      WorkoutProgram program,
      FitnessProvider provider,
      ) {
    final completed = session.daySessions
        .where((d) => d.status == DaySessionStatus.completed)
        .length;

    final total = program.days.length;

    final ratio = total == 0
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _eyebrow('ТВОЙ МАРШРУТ', color: _Zal.muted),
                    const SizedBox(height: 5),
                    Text(
                      'Путь программы',
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.8,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$completed',
                style: GoogleFonts.manrope(
                  color: _Zal.sage,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: 4,
                  bottom: 5,
                ),
                child: Text(
                  '/ $total',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: _Zal.line,
              valueColor: AlwaysStoppedAnimation(_Zal.sage),
            ),
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              _legendDot(_Zal.sage, 'Готово'),
              const SizedBox(width: 15),
              _legendDot(_Zal.peach, 'Сейчас'),
              const SizedBox(width: 15),
              _legendDot(_Zal.muted, 'Далее'),
              const Spacer(),
              Text(
                'НЕДЕЛИ И ДНИ',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 8,
                  letterSpacing: .8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Column(
            children: program.days.asMap().entries.map((entry) {
              final i = entry.key;

              final daySession = i < session.daySessions.length
                  ? session.daySessions[i]
                  : null;

              return _buildDayTile(
                entry.value,
                daySession,
                i,
                session.currentDayIndex,
                session,
                provider,
                isLast: i == program.days.length - 1,
              );
            }).toList(),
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
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildDayTile(
      WorkoutDay day,
      DaySession? daySession,
      int index,
      int currentIndex,
      ProgramSession session,
      FitnessProvider provider, {
        required bool isLast,
      }) {
    final current = index == currentIndex &&
        daySession?.status == DaySessionStatus.current;

    var accent = _Zal.muted;
    var icon = Icons.lock_outline_rounded;
    var status = 'Ожидает';
    var statusColor = _Zal.muted;
    var completed = false;

    if (daySession != null) {
      switch (daySession.status) {
        case DaySessionStatus.completed:
          accent = _Zal.sage;
          icon = Icons.check_rounded;
          completed = true;

          final log = _findLogForDay(
            session,
            daySession,
            provider,
          );

          if (log != null && (log.totalByMetric?.isNotEmpty ?? false)) {
            final metric = _dominantOfLog(log);

            status = metric.unit.isNotEmpty
                ? '${metric.value} ${metric.unit}'
                : metric.value;

            statusColor = metric.color;
          } else if (daySession.volumeDone != null &&
              daySession.volumeDone! > 0) {
            status = '${daySession.volumeDone!.toStringAsFixed(0)} кг';
            statusColor = _Zal.sage;
          } else {
            status = 'Выполнено';
            statusColor = _Zal.sage;
          }
          break;

        case DaySessionStatus.current:
          accent = _Zal.peach;
          icon = Icons.bolt_rounded;
          status = 'Текущий день';
          statusColor = _Zal.peach;
          break;

        case DaySessionStatus.skipped:
          accent = _Zal.rose;
          icon = Icons.remove_rounded;
          status = 'Пропущен';
          statusColor = _Zal.rose;
          break;

        default:
          accent = _Zal.muted;
          icon = Icons.lock_outline_rounded;
          status = 'Ожидает';
          statusColor = _Zal.muted;
      }
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: current ? 30 : 27,
                  height: current ? 30 : 27,
                  decoration: BoxDecoration(
                    color: current
                        ? _Zal.peachSoft
                        : accent.withOpacity(.11),
                    shape: BoxShape.circle,
                    border: current
                        ? Border.all(
                      color: _Zal.peach.withOpacity(.45),
                      width: 1,
                    )
                        : null,
                  ),
                  child: Icon(
                    icon,
                    color: accent,
                    size: 14,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: completed
                            ? _Zal.sage.withOpacity(.55)
                            : _Zal.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Container(
              margin: EdgeInsets.only(
                bottom: isLast ? 7 : 13,
              ),
              padding: const EdgeInsets.fromLTRB(12, 9, 10, 10),
              decoration: BoxDecoration(
                color: current ? _Zal.peachSoft.withOpacity(.65) : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ДЕНЬ ${(index + 1).toString().padLeft(2, '0')}'
                              '${day.isRestDay ? '  ·  ОТДЫХ' : ''}',
                          style: GoogleFonts.inter(
                            color: current ? _Zal.peach : _Zal.muted,
                            fontSize: 8,
                            letterSpacing: .85,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day.isRestDay
                              ? 'Восстановление'
                              : '${day.exercises.length} упражнений',
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: statusColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (daySession?.completedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(daySession!.completedAt!),
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}';
  }

  Widget _buildActionButtons(ProgramSession session) {
    if (session.status != ProgramSessionStatus.active) {
      return const SizedBox.shrink();
    }

    final i = session.currentDayIndex;

    final day = i >= 0 && i < widget.program.days.length
        ? widget.program.days[i]
        : null;

    if (day == null || day.isRestDay) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 19, 18, 0),
      child: Center(
        child: TextButton.icon(
          onPressed: () {
            HapticFeedback.selectionClick();
            _confirmSkipDay(context, session);
          },
          icon: Icon(
            Icons.skip_next_rounded,
            size: 17,
          ),
          label: Text(
            'Пропустить сегодняшний день',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: TextButton.styleFrom(
            foregroundColor: _Zal.muted,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
          ),
        ),
      ),
    );
  }

  // NAVIGATION.
  void _startTodayWorkout(
      BuildContext context,
      WorkoutDay day,
      ) {
    HapticFeedback.mediumImpact();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<FitnessProvider>(),
          child: WorkoutExecutionScreen(
            day: day,
          ),
        ),
      ),
    ).then((_) {
      if (mounted) {
        _checkIfCompleted();
        _animateProgress();
      }
    });
  }

  void _showEditDialog(
      BuildContext context,
      WorkoutProgram program,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<FitnessProvider>(),
          child: ProgramBuilderScreen(existingProgram: program),
        ),
      ),
    );
  }

  Future<void> _handleMenuAction(
      String action,
      ProgramSession session,
      WorkoutProgram program,
      ) async {
    final provider = context.read<FitnessProvider>();

    switch (action) {
      case 'pause':
        HapticFeedback.selectionClick();

        if (session.status == ProgramSessionStatus.paused) {
          await provider.resumeProgramSession(session.id);
        } else {
          await provider.pauseProgramSession();
        }
        break;

      case 'edit':
        _showEditDialog(context, program);
        break;

      case 'abandon':
        _confirmAbandonProgram(context, session, program);
        break;
    }
  }

  // BOTTOM SHEETS.
  void _confirmSkipDay(
      BuildContext context,
      ProgramSession session,
      ) {
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: _bottomSheetShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetHandle(),
              const SizedBox(height: 23),
              _eyebrow(
                'ИЗМЕНЕНИЕ ПЛАНА',
                color: _Zal.peach,
              ),
              const SizedBox(height: 8),
              Text(
                'Пропустить день?',
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Текущая серия — ${session.streak} '
                    '${_getDaysWord(session.streak)}. '
                    'Можно указать причину, чтобы сохранить контекст.',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 17),
              TextField(
                controller: controller,
                maxLines: 2,
                cursorColor: _Zal.sage,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 13,
                ),
                decoration: _inputDecoration(
                  'Причина (необязательно)',
                ),
              ),
              const SizedBox(height: 19),
              Row(
                children: [
                  Expanded(
                    child: _secondaryButton(
                      'Отмена',
                          () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _primaryButton(
                      'ПРОПУСТИТЬ ДЕНЬ',
                      Icons.skip_next_rounded,
                          () async {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(ctx);

                        await context
                            .read<FitnessProvider>()
                            .skipCurrentDay(reason: controller.text);

                        if (mounted) {
                          _animateProgress();
                          setState(() {});
                        }
                      },
                      color: _Zal.peach,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  void _confirmAbandonProgram(
      BuildContext context,
      ProgramSession session,
      WorkoutProgram program,
      ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _bottomSheetShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHandle(),
            const SizedBox(height: 23),
            _eyebrow(
              'ЗАВЕРШЕНИЕ',
              color: _Zal.rose,
            ),
            const SizedBox(height: 8),
            Text(
              'Остановить программу?',
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Текущий прогресс останется в истории, '
                  'но активное прохождение будет остановлено.',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 21),
            Row(
              children: [
                Expanded(
                  child: _secondaryButton(
                    'Остаться',
                        () => Navigator.pop(ctx),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _primaryButton(
                    'ОСТАНОВИТЬ',
                    Icons.stop_rounded,
                        () async {
                      HapticFeedback.mediumImpact();
                      Navigator.pop(ctx);

                      await context
                          .read<FitnessProvider>()
                          .abandonProgramSession(session.id);

                      if (mounted && Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                    color: _Zal.rose,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomSheetShell({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: false,
        child: child,
      ),
    );
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: _Zal.line,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 12,
      ),
      filled: true,
      fillColor: _Zal.paper,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _Zal.sage,
          width: 1,
        ),
      ),
    );
  }

  Widget _secondaryButton(
      String label,
      VoidCallback onTap,
      ) {
    return SizedBox(
      height: 49,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: _Zal.muted,
          backgroundColor: _Zal.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  void _showCompletionScreen(ProgramSession session) {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<FitnessProvider>(),
          child: ProgramSummaryScreen(
            session: session,
            program: widget.program,
            isDark: false,
          ),
        ),
      ),
    );
  }

  String _getDaysWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) {
      return 'день';
    }

    if ([2, 3, 4].contains(count % 10) &&
        ![12, 13, 14].contains(count % 100)) {
      return 'дня';
    }

    return 'дней';
  }
}

// Image loader — assets / network / local file.
class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const _AppImage({
    this.path,
    this.fit = BoxFit.cover,
    this.fallback,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final p = path;
    final fb = fallback ?? const SizedBox.shrink();

    Widget child;

    if (p == null || p.isEmpty) {
      child = fb;
    } else if (p.startsWith('assets/')) {
      child = Image.asset(
        p,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => fb,
      );
    } else if (p.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: p,
        fit: fit,
        width: width,
        height: height,
        placeholder: (_, __) => fb,
        errorWidget: (_, __, ___) => fb,
      );
    } else {
      child = Image.file(
        File(p),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => fb,
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }

    return child;
  }
}
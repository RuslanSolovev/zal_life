// features/fitness/database/ui/screens/active_program_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки,
//   тёмные листы и диалоги.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';
import 'workout_execution_screen.dart';
import 'program_summary_screen.dart';
import 'program_builder_screen.dart';

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — эталон HomeScreen / FitnessDashboard
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const forest2 = Color(0xFF202B22);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const sage = Color(0xFF8CD9B4);
  static const sageSoft = Color(0xFF17231D);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
  static const dark = Color(0xFF202923);
}

// ═══════════════════════════════════════════════════════════════════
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
  late AnimationController _progressAnimController;
  Animation<double>? _progressAnimation;

  @override
  void initState() {
    super.initState();
    _progressAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _progressAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(
          parent: _progressAnimController, curve: Curves.easeOutCubic),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkIfCompleted();
      _animateProgress();
    });
  }

  void _animateProgress() {
    if (!mounted) return;
    final provider = context.read<FitnessProvider>();
    final session = provider.sessions
        .where((s) =>
    s.programId == widget.program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.completed ||
            s.status == ProgramSessionStatus.paused))
        .firstOrNull;
    if (session != null) {
      _progressAnimation = Tween<double>(
          begin: 0, end: session.progressPercent)
          .animate(CurvedAnimation(
          parent: _progressAnimController,
          curve: Curves.easeOutCubic));
      _progressAnimController.reset();
      _progressAnimController.forward();
      if (mounted) setState(() {});
    }
  }

  void _checkIfCompleted() {
    if (!mounted) return;
    final provider = context.read<FitnessProvider>();
    final session = provider.sessions
        .where((s) => s.programId == widget.program.id)
        .firstOrNull;
    if (session != null &&
        session.status == ProgramSessionStatus.completed) {
      _showCompletionScreen(session);
    }
  }

  @override
  void dispose() {
    _progressAnimController.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════
  //  Metric helpers
  // ══════════════════════════════════════════════════════════
  ({IconData icon, String value, String unit, String label, Color color,
  Color soft}) _dominantOfSession(ProgramSession session) {
    var m = session.totalByMetricCompleted;
    if (m.isEmpty && session.totalVolumeCompleted > 0) {
      m = {'kg': session.totalVolumeCompleted};
    }
    final km = m['km'] ?? 0;
    final rounds = m['rounds'] ?? 0;
    final kg = m['kg'] ?? 0;
    final sec = m['sec'] ?? 0;
    if (km > 0)
      return (
      icon: Icons.directions_run_rounded,
      value: km.toStringAsFixed(km >= 10 ? 1 : 2),
      unit: 'км',
      label: 'ДИСТАНЦИЯ',
      color: _Zal.blue,
      soft: _Zal.blue.withOpacity(0.14)
      );
    if (rounds > 0)
      return (
      icon: Icons.sports_mma_rounded,
      value: rounds.toStringAsFixed(0),
      unit: 'р.',
      label: 'РАУНДЫ',
      color: _Zal.peach,
      soft: _Zal.peachSoft
      );
    if (kg > 0)
      return (
      icon: Icons.fitness_center_rounded,
      value: kg >= 1000
          ? '${(kg / 1000).toStringAsFixed(1)}k'
          : kg.toStringAsFixed(0),
      unit: 'кг',
      label: 'ТОННАЖ',
      color: _Zal.rose,
      soft: _Zal.roseSoft
      );
    if (sec > 0) {
      if (sec >= 3600)
        return (
        icon: Icons.timer_rounded,
        value: (sec / 3600).toStringAsFixed(1),
        unit: 'ч',
        label: 'ВРЕМЯ',
        color: _Zal.limeDark,
        soft: _Zal.lime.withOpacity(0.14)
        );
      return (
      icon: Icons.timer_rounded,
      value: (sec / 60).toStringAsFixed(0),
      unit: 'м',
      label: 'ВРЕМЯ',
      color: _Zal.limeDark,
      soft: _Zal.lime.withOpacity(0.14)
      );
    }
    return (
    icon: Icons.analytics_rounded,
    value: '0',
    unit: '',
    label: 'ОБЪЁМ',
    color: _Zal.muted,
    soft: _Zal.forest2
    );
  }

  ({String value, String unit, Color color}) _dominantOfLog(WorkoutLog log) {
    final m = log.totalByMetric ?? {};
    if ((m['km'] ?? 0) > 0)
      return (
      value: m['km']!.toStringAsFixed(m['km']! >= 10 ? 1 : 2),
      unit: 'км',
      color: _Zal.blue
      );
    if ((m['rounds'] ?? 0) > 0)
      return (
      value: m['rounds']!.toStringAsFixed(0),
      unit: 'р.',
      color: _Zal.peach
      );
    if ((m['kg'] ?? 0) > 0)
      return (
      value: m['kg']! >= 1000
          ? '${(m['kg']! / 1000).toStringAsFixed(1)}k'
          : m['kg']!.toStringAsFixed(0),
      unit: 'кг',
      color: _Zal.rose
      );
    if ((m['sec'] ?? 0) > 0) {
      final sec = m['sec']!;
      if (sec >= 3600)
        return (
        value: (sec / 3600).toStringAsFixed(1),
        unit: 'ч',
        color: _Zal.limeDark);
      if (sec >= 60)
        return (
        value: (sec / 60).toStringAsFixed(0),
        unit: 'м',
        color: _Zal.limeDark);
      return (
      value: sec.toStringAsFixed(0), unit: 'с', color: _Zal.limeDark);
    }
    return (value: '—', unit: '', color: _Zal.muted);
  }

  WorkoutLog? _findLogForDay(ProgramSession session, DaySession daySession,
      FitnessProvider provider) {
    if (daySession.status != DaySessionStatus.completed ||
        daySession.completedAt == null) return null;
    final target = daySession.completedAt!;
    WorkoutLog? best;
    int bestDiffSec = 60;
    for (final log in provider.logs) {
      if (log.status != WorkoutDayStatus.completed ||
          log.programId != session.programId) continue;
      final ref = log.endTime ?? log.date;
      final diffSec = ref.difference(target).inSeconds.abs();
      if (diffSec < bestDiffSec) {
        best = log;
        bestDiffSec = diffSec;
      }
    }
    return best;
  }

  // ══════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final session = provider.sessions
        .where((s) =>
    s.programId == widget.program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.completed ||
            s.status == ProgramSessionStatus.paused))
        .firstOrNull;

    if (session == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      });
      return const Scaffold(
          backgroundColor: _Zal.canvas,
          body: Center(
              child: CircularProgressIndicator(color: _Zal.limeDark)));
    }

    if (session.status == ProgramSessionStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionScreen(session);
      });
    }

    final program = widget.program;
    final currentDayIndex = session.currentDayIndex;
    final currentDay = currentDayIndex < program.days.length
        ? program.days[currentDayIndex]
        : null;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBarWithHero(program, session),
          SliverToBoxAdapter(child: _buildStatsRow(session)),
          if (session.status == ProgramSessionStatus.paused)
            SliverToBoxAdapter(child: _buildPausedBanner()),
          if (currentDay != null &&
              session.status == ProgramSessionStatus.active)
            SliverToBoxAdapter(
                child: _buildCurrentDaySection(
                    currentDay, session, provider)),
          SliverToBoxAdapter(
              child: _buildDayMapSection(session, program, provider)),
          SliverToBoxAdapter(
              child: _buildActionButtons(session, provider)),
          const SliverToBoxAdapter(child: SizedBox(height: 60)),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  //  SLIVER APP BAR WITH HERO
  // ══════════════════════════════════════════════════════════
  Widget _buildSliverAppBarWithHero(
      WorkoutProgram program, ProgramSession session) {
    final hasBg = program.backgroundImage != null &&
        program.backgroundImage!.isNotEmpty;

    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      floating: false,
      backgroundColor: _Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Padding(
        padding:
        const EdgeInsets.only(left: 16, top: 10, bottom: 10),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              shape: BoxShape.circle,
              border:
              Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: const Icon(Icons.chevron_left_rounded,
                color: Colors.white, size: 22),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              _showEditDialog(context, program);
            },
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: _Zal.peach.withOpacity(0.3))),
              child: const Icon(Icons.edit_rounded,
                  color: _Zal.peach, size: 17),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: PopupMenuButton<String>(
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                shape: BoxShape.circle,
                border:
                Border.all(color: Colors.white.withOpacity(0.15)),
              ),
              child: const Icon(Icons.more_horiz_rounded,
                  color: Colors.white, size: 19),
            ),
            color: _Zal.paper,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: _Zal.line)),
            onSelected: (value) =>
                _handleMenuAction(value, session, program),
            itemBuilder: (ctx) => [
              PopupMenuItem(
                  value: 'pause',
                  child: Row(children: [
                    Icon(
                        session.status == ProgramSessionStatus.paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_circle_outline_rounded,
                        color: _Zal.peach,
                        size: 20),
                    const SizedBox(width: 12),
                    Text(
                        session.status == ProgramSessionStatus.paused
                            ? 'Возобновить'
                            : 'Приостановить',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                  ])),
              PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    const Icon(Icons.edit_outlined,
                        color: _Zal.peach, size: 20),
                    const SizedBox(width: 12),
                    Text('Редактировать',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                  ])),
              PopupMenuItem(
                  value: 'abandon',
                  child: Row(children: [
                    const Icon(Icons.flag_outlined,
                        color: _Zal.rose, size: 20),
                    const SizedBox(width: 12),
                    Text('Бросить',
                        style: GoogleFonts.inter(
                            color: _Zal.rose,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
                  ])),
            ],
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        title: Text(
          program.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                  color: Colors.black.withOpacity(0.6), blurRadius: 6)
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
                  fallback: const ColoredBox(color: _Zal.forest),
                ),
              )
            else
              const ColoredBox(color: _Zal.forest),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.2),
                      Colors.black.withOpacity(0.5),
                      Colors.black.withOpacity(0.85),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 40,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _Zal.canvas.withOpacity(0.0),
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

  // ══════════════════════════════════════════════════════════
  //  STATS ROW
  // ══════════════════════════════════════════════════════════
  Widget _buildStatsRow(ProgramSession session) {
    final dominant = _dominantOfSession(session);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(
        children: [
          Expanded(
              child: _buildStatBox(
                  icon: dominant.icon,
                  label: dominant.label,
                  value: dominant.value,
                  unit: dominant.unit,
                  color: dominant.color,
                  soft: dominant.soft)),
          const SizedBox(width: 8),
          Expanded(
              child: _buildStatBox(
                  icon: Icons.speed_rounded,
                  label: 'СР. RPE',
                  value: session.averageRpe > 0
                      ? session.averageRpe.toStringAsFixed(1)
                      : '—',
                  unit: '',
                  color: _Zal.rose,
                  soft: _Zal.roseSoft)),
          const SizedBox(width: 8),
          Expanded(
              child: _buildStatBox(
                  icon: Icons.local_fire_department_rounded,
                  label: 'РЕКОРД',
                  value: '${session.longestStreak}',
                  unit: 'дн.',
                  color: _Zal.peach,
                  soft: _Zal.peachSoft)),
          const SizedBox(width: 8),
          Expanded(
              child: _buildStatBox(
                  icon: Icons.calendar_today_rounded,
                  label: 'ДНЕЙ',
                  value: '${session.durationDays}',
                  unit: '',
                  color: _Zal.blue,
                  soft: _Zal.blue.withOpacity(0.14))),
        ],
      ),
    );
  }

  Widget _buildStatBox({
    required IconData icon,
    required String label,
    required String value,
    required String unit,
    required Color color,
    required Color soft,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Zal.line)),
      child: Column(
        children: [
          Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(9),
                  border:
                  Border.all(color: color.withOpacity(0.25))),
              child: Icon(icon, color: color, size: 15)),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                  child: Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          fontSize: 17,
                          color: _Zal.ink,
                          fontWeight: FontWeight.w800))),
              if (unit.isNotEmpty)
                Padding(
                    padding:
                    const EdgeInsets.only(left: 2, bottom: 1),
                    child: Text(unit,
                        style: GoogleFonts.inter(
                            fontSize: 9, color: _Zal.muted))),
            ],
          ),
          const SizedBox(height: 4),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  fontSize: 8,
                  color: _Zal.muted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4)),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  //  PAUSED BANNER
  // ══════════════════════════════════════════════════════════
  Widget _buildPausedBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: _Zal.peachSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _Zal.peach.withOpacity(0.3))),
        child: Row(
          children: [
            Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: _Zal.canvas,
                    borderRadius: BorderRadius.circular(11)),
                child: const Icon(
                    Icons.pause_circle_filled_rounded,
                    color: _Zal.peach,
                    size: 20)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ПРОГРАММА НА ПАУЗЕ',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('Нажми «Продолжить»',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 11)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                context
                    .read<FitnessProvider>()
                    .resumeProgramSession(
                    context.read<FitnessProvider>().activeSession!.id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                    color: _Zal.peach,
                    borderRadius: BorderRadius.circular(9)),
                child: Text('Продолжить',
                    style: GoogleFonts.inter(
                        color: _Zal.forest,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  //  CURRENT DAY SECTION
  // ══════════════════════════════════════════════════════════
  Widget _buildCurrentDaySection(WorkoutDay day, ProgramSession session,
      FitnessProvider provider) {
    if (day.isRestDay) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _Zal.line)),
          child: Column(
            children: [
              Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                      color: _Zal.blue.withOpacity(0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _Zal.blue.withOpacity(0.25))),
                  child: const Icon(Icons.bedtime_rounded,
                      size: 30, color: _Zal.blue)),
              const SizedBox(height: 14),
              Text('ДЕНЬ ОТДЫХА',
                  style: GoogleFonts.inter(
                      fontSize: 10,
                      color: _Zal.blue,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2)),
              const SizedBox(height: 4),
              Text('Восстановление важно',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Мышцы растут, пока вы отдыхаете',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 12)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await provider.skipCurrentDay(
                        reason: 'День отдыха');
                    if (mounted) {
                      _animateProgress();
                      setState(() {});
                    }
                  },
                  style: FilledButton.styleFrom(
                      backgroundColor: _Zal.blue,
                      foregroundColor: _Zal.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(13))),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.skip_next_rounded,
                            size: 18),
                        const SizedBox(width: 7),
                        Text('К СЛЕДУЮЩЕМУ ДНЮ',
                            style: GoogleFonts.inter(
                                color: _Zal.forest,
                                fontSize: 13,
                                fontWeight: FontWeight.w800))
                      ]),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.paper]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _Zal.limeDark.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: _Zal.lime.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _Zal.lime.withOpacity(0.3))),
                    child: const Icon(
                        Icons.play_circle_filled_rounded,
                        color: _Zal.lime,
                        size: 22)),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('СЕГОДНЯ',
                          style: GoogleFonts.inter(
                              fontSize: 9,
                              color: _Zal.limeDark,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 2),
                      Text('День ${session.currentDayIndex + 1}',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                          '${day.exercises.length} упражнений · ${_getEstimatedTime(day)}',
                          style: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: _Zal.canvas,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _Zal.line)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('ПЛАН НА СЕГОДНЯ',
                          style: GoogleFonts.inter(
                              fontSize: 9,
                              color: _Zal.muted,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const Spacer(),
                      if (day.exercises.length > 3)
                        Text('+ ${day.exercises.length - 3}',
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ...day.exercises
                      .take(3)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                    final idx = entry.key;
                    final ex = entry.value;
                    final exData = provider.exercises.firstWhere(
                            (e) => e.id == ex.exerciseId,
                        orElse: () =>
                            Exercise(id: '', name: '???'));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        children: [
                          Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                  color:
                                  _Zal.lime.withOpacity(0.14),
                                  borderRadius:
                                  BorderRadius.circular(7)),
                              alignment: Alignment.center,
                              child: Text('${idx + 1}',
                                  style: GoogleFonts.manrope(
                                      fontSize: 10,
                                      color: _Zal.limeDark,
                                      fontWeight: FontWeight.w800))),
                          const SizedBox(width: 9),
                          _buildExThumb(exData.imageUrl,
                              size: 24,
                              radius: 7,
                              accent: _Zal.limeDark,
                              fallbackEmoji:
                              exData.exerciseType.emoji),
                          const SizedBox(width: 7),
                          Expanded(
                              child: Text(exData.name,
                                  style: GoogleFonts.inter(
                                      color: _Zal.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                          Text('${ex.sets.length}×',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => _startTodayWorkout(context, day),
                style: FilledButton.styleFrom(
                    backgroundColor: _Zal.lime,
                    foregroundColor: _Zal.forest,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13))),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.play_arrow_rounded,
                          size: 22),
                      const SizedBox(width: 7),
                      Text('НАЧАТЬ ТРЕНИРОВКУ',
                          style: GoogleFonts.inter(
                              color: _Zal.forest,
                              fontSize: 13,
                              fontWeight: FontWeight.w900))
                    ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExThumb(String? url,
      {required double size,
        required double radius,
        required Color accent,
        required String fallbackEmoji}) {
    final hasImage = url != null && url.isNotEmpty;
    final Widget fallback = Text(fallbackEmoji,
        style: TextStyle(fontSize: size * 0.55));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(radius),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? (url!.startsWith('assets/')
          ? Image.asset(url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback)
          : url.startsWith('http')
          ? CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
              color: accent.withOpacity(0.12)),
          errorWidget: (_, __, ___) => fallback)
          : Image.file(File(url),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback))
          : fallback,
    );
  }

  String _getEstimatedTime(WorkoutDay day) {
    int totalSets = 0;
    for (final ex in day.exercises) {
      totalSets += ex.sets.length;
    }
    final minutes = totalSets * 3;
    if (minutes < 60) return '~$minutes мин';
    return '~${(minutes / 60).toStringAsFixed(1)} ч';
  }

  // ══════════════════════════════════════════════════════════
  //  DAY MAP
  // ══════════════════════════════════════════════════════════
  Widget _buildDayMapSection(ProgramSession session, WorkoutProgram program,
      FitnessProvider provider) {
    final completedCount = session.daySessions
        .where((d) => d.status == DaySessionStatus.completed)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _Zal.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: _Zal.peachSoft,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                            color: _Zal.peach.withOpacity(0.3))),
                    child: const Icon(Icons.map_rounded,
                        color: _Zal.peach, size: 18)),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('КАРТА ПРОГРАММЫ',
                          style: GoogleFonts.inter(
                              fontSize: 9,
                              color: _Zal.muted,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 2),
                      Text('Прогресс по дням',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                      color: _Zal.peachSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: _Zal.peach.withOpacity(0.3))),
                  child: Text('$completedCount/${program.days.length}',
                      style: GoogleFonts.inter(
                          color: _Zal.peach,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _buildLegendItem(Icons.check_circle_rounded,
                    'Выполнено', _Zal.limeDark),
                _buildLegendItem(
                    Icons.local_fire_department_rounded,
                    'Текущий',
                    _Zal.peach),
                _buildLegendItem(
                    Icons.cancel_rounded, 'Пропущен', _Zal.rose),
                _buildLegendItem(
                    Icons.lock_rounded, 'Закрыто', _Zal.muted),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 12),
            ...program.days.asMap().entries.map((entry) {
              final index = entry.key;
              final day = entry.value;
              final daySession = index < session.daySessions.length
                  ? session.daySessions[index]
                  : null;
              return _buildDayTile(day, daySession, index,
                  session.currentDayIndex, session, provider);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(IconData icon, String label, Color color) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 4),
      Text(label,
          style: GoogleFonts.inter(
              fontSize: 10, color: _Zal.muted)),
    ]);
  }

  Widget _buildDayTile(
      WorkoutDay day,
      DaySession? daySession,
      int index,
      int currentIndex,
      ProgramSession session,
      FitnessProvider provider) {
    Color accent, soft;
    IconData icon;
    String statusText;
    Color statusColor;
    bool isCurrent = index == currentIndex &&
        daySession?.status == DaySessionStatus.current;
    if (daySession == null) {
      accent = _Zal.muted;
      soft = _Zal.forest2;
      icon = Icons.lock_rounded;
      statusText = 'Заблокировано';
      statusColor = _Zal.muted;
    } else {
      switch (daySession.status) {
        case DaySessionStatus.completed:
          accent = _Zal.limeDark;
          soft = _Zal.lime.withOpacity(0.14);
          icon = Icons.check_circle_rounded;
          final log =
          _findLogForDay(session, daySession, provider);
          if (log != null &&
              (log.totalByMetric?.isNotEmpty ?? false)) {
            final dominant = _dominantOfLog(log);
            statusText = dominant.unit.isNotEmpty
                ? '${dominant.value} ${dominant.unit}'
                : dominant.value;
            statusColor = dominant.color;
          } else if (daySession.volumeDone != null &&
              daySession.volumeDone! > 0) {
            statusText =
            '${daySession.volumeDone!.toStringAsFixed(0)} кг';
            statusColor = _Zal.limeDark;
          } else {
            statusText = 'Выполнено';
            statusColor = _Zal.limeDark;
          }
          break;
        case DaySessionStatus.current:
          accent = _Zal.peach;
          soft = _Zal.peachSoft;
          icon = Icons.local_fire_department_rounded;
          statusText = 'Текущий';
          statusColor = _Zal.peach;
          break;
        case DaySessionStatus.skipped:
          accent = _Zal.rose;
          soft = _Zal.roseSoft;
          icon = Icons.cancel_rounded;
          statusText = 'Пропущен';
          statusColor = _Zal.rose;
          break;
        default:
          accent = _Zal.muted;
          soft = _Zal.forest2;
          icon = Icons.lock_rounded;
          statusText = 'Ожидает';
          statusColor = _Zal.muted;
          break;
      }
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isCurrent ? _Zal.peachSoft : soft,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
            color: isCurrent
                ? _Zal.peach.withOpacity(0.5)
                : accent.withOpacity(0.25),
            width: isCurrent ? 1.2 : 0.8),
      ),
      child: Row(
        children: [
          Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: _Zal.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border:
                  Border.all(color: accent.withOpacity(0.25))),
              child: Icon(icon, color: accent, size: 18)),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('День ${index + 1}${day.isRestDay ? " 😴" : ""}',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                    day.isRestDay
                        ? 'День отдыха'
                        : '${day.exercises.length} упражнений',
                    style: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(statusText,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.w700)),
              if (daySession?.completedAt != null)
                Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                        _formatDate(daySession!.completedAt!),
                        style: GoogleFonts.inter(
                            fontSize: 9, color: _Zal.muted))),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';

  // ══════════════════════════════════════════════════════════
  //  ACTION BUTTONS
  // ══════════════════════════════════════════════════════════
  Widget _buildActionButtons(
      ProgramSession session, FitnessProvider provider) {
    if (session.status != ProgramSessionStatus.active) {
      return const SizedBox.shrink();
    }
    final currentDay = session.currentDayIndex < widget.program.days.length
        ? widget.program.days[session.currentDayIndex]
        : null;
    if (currentDay == null || currentDay.isRestDay) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          _confirmSkipDay(context, session);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: _Zal.line)),
          child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.skip_next_rounded,
                    size: 16, color: _Zal.muted),
                const SizedBox(width: 6),
                Text('ПРОПУСТИТЬ ДЕНЬ',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _Zal.muted,
                        fontWeight: FontWeight.w700)),
              ]),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  //  DIALOGS
  // ══════════════════════════════════════════════════════════
  void _startTodayWorkout(BuildContext context, WorkoutDay day) {
    HapticFeedback.mediumImpact();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
                value: context.read<FitnessProvider>(),
                child: WorkoutExecutionScreen(
                    day: day, isDark: true)))).then((_) {
      if (mounted) {
        _checkIfCompleted();
        _animateProgress();
      }
    });
  }

  void _confirmSkipDay(
      BuildContext context, ProgramSession session) {
    final reasonController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: _Zal.line))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                        color: _Zal.line,
                        borderRadius:
                        BorderRadius.circular(3)))),
            const SizedBox(height: 20),
            Text('Пропустить день?',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                'Серия из ${session.streak} ${_getDaysWord(session.streak)} сбросится',
                style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 13)),
            const SizedBox(height: 14),
            TextField(
                controller: reasonController,
                maxLines: 2,
                cursorColor: _Zal.limeDark,
                style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                    hintText: 'Причина (необязательно)',
                    hintStyle: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 13),
                    filled: true,
                    fillColor: _Zal.paper,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: _Zal.line)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: _Zal.limeDark, width: 1.3)))),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: _Zal.muted,
                            side:
                            const BorderSide(color: _Zal.line),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(13))),
                        child: Text('Отмена',
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontWeight: FontWeight.w600)))),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      Navigator.pop(ctx);
                      await context
                          .read<FitnessProvider>()
                          .skipCurrentDay(
                          reason: reasonController.text);
                      if (mounted) _animateProgress();
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: _Zal.peach,
                        foregroundColor: _Zal.forest,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(13))),
                    child: Text('ПРОПУСТИТЬ',
                        style: GoogleFonts.inter(
                            color: _Zal.forest,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, WorkoutProgram program) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
                value: context.read<FitnessProvider>(),
                child: ProgramBuilderScreen(
                    existingProgram: program, isDark: true))));
  }

  void _handleMenuAction(String action, ProgramSession session,
      WorkoutProgram program) async {
    final provider = context.read<FitnessProvider>();
    switch (action) {
      case 'pause':
        HapticFeedback.selectionClick();
        if (session.status == ProgramSessionStatus.paused)
          await provider.resumeProgramSession(session.id);
        else
          await provider.pauseProgramSession();
        break;
      case 'edit':
        _showEditDialog(context, program);
        break;
      case 'abandon':
        _confirmAbandonProgram(context, session, program);
        break;
    }
  }

  void _confirmAbandonProgram(BuildContext context,
      ProgramSession session, WorkoutProgram program) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: _Zal.line))),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                          color: _Zal.line,
                          borderRadius:
                          BorderRadius.circular(3)))),
              const SizedBox(height: 20),
              Text('Бросить программу?',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Весь прогресс будет остановлен.',
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 13)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: _Zal.muted,
                              side:
                              const BorderSide(color: _Zal.line),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(13))),
                          child: Text('Отмена',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontWeight: FontWeight.w600)))),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(ctx);
                        await context
                            .read<FitnessProvider>()
                            .abandonProgramSession(session.id);
                        if (mounted && Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                      style: FilledButton.styleFrom(
                          backgroundColor: _Zal.rose,
                          foregroundColor: _Zal.forest,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(13))),
                      child: Text('БРОСИТЬ',
                          style: GoogleFonts.inter(
                              color: _Zal.forest,
                              fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ],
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
                    isDark: true))));
  }

  String _getDaysWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'день';
    if ([2, 3, 4].contains(count % 10) &&
        ![12, 13, 14].contains(count % 100)) return 'дня';
    return 'дней';
  }
}

// ═══════════════════════════════════════════════════════════════════
//  UNIFIED IMAGE HELPER
// ═══════════════════════════════════════════════════════════════════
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
      child = Image.asset(p,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, __, ___) => fb);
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
      child = Image.file(File(p),
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, __, ___) => fb);
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }
}
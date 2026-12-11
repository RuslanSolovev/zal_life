// features/fitness/database/ui/screens/active_program_screen.dart
// ZAL LIFE — Active Program / Editorial Performance
// Сохранена логика экрана; изображение программы в hero оставлено.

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

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const paper2 = Color(0xFF1A221D);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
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
      CurvedAnimation(parent: _progressAnimController, curve: Curves.easeOutCubic),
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
    ).animate(CurvedAnimation(
      parent: _progressAnimController,
      curve: Curves.easeOutCubic,
    ));
    _progressAnimController..reset()..forward();
    if (mounted) setState(() {});
  }

  void _checkIfCompleted() {
    if (!mounted) return;
    final session = context.read<FitnessProvider>().sessions
        .where((s) => s.programId == widget.program.id).firstOrNull;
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
      return (icon: Icons.directions_run_rounded,
      value: km.toStringAsFixed(km >= 10 ? 1 : 2), unit: 'км',
      label: 'ДИСТАНЦИЯ', color: _Zal.blue, soft: _Zal.blue.withOpacity(.12));
    }
    if (rounds > 0) {
      return (icon: Icons.sports_mma_rounded, value: rounds.toStringAsFixed(0),
      unit: 'р.', label: 'РАУНДЫ', color: _Zal.peach, soft: _Zal.peachSoft);
    }
    if (kg > 0) {
      return (icon: Icons.fitness_center_rounded,
      value: kg >= 1000 ? '${(kg / 1000).toStringAsFixed(1)}k' : kg.toStringAsFixed(0),
      unit: 'кг', label: 'ТОННАЖ', color: _Zal.rose, soft: _Zal.roseSoft);
    }
    if (sec > 0) {
      return (icon: Icons.timer_rounded,
      value: sec >= 3600 ? (sec / 3600).toStringAsFixed(1) : (sec / 60).toStringAsFixed(0),
      unit: sec >= 3600 ? 'ч' : 'м', label: 'ВРЕМЯ',
      color: _Zal.limeDark, soft: _Zal.lime.withOpacity(.11));
    }
    return (icon: Icons.analytics_rounded, value: '0', unit: '',
    label: 'ОБЪЁМ', color: _Zal.muted, soft: _Zal.paper2);
  }

  ({String value, String unit, Color color}) _dominantOfLog(WorkoutLog log) {
    final m = log.totalByMetric ?? {};
    if ((m['km'] ?? 0) > 0) {
      final v = m['km']!;
      return (value: v.toStringAsFixed(v >= 10 ? 1 : 2), unit: 'км', color: _Zal.blue);
    }
    if ((m['rounds'] ?? 0) > 0) {
      return (value: m['rounds']!.toStringAsFixed(0), unit: 'р.', color: _Zal.peach);
    }
    if ((m['kg'] ?? 0) > 0) {
      final v = m['kg']!;
      return (value: v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.toStringAsFixed(0),
      unit: 'кг', color: _Zal.rose);
    }
    if ((m['sec'] ?? 0) > 0) {
      final sec = m['sec']!;
      return (value: sec >= 3600 ? (sec / 3600).toStringAsFixed(1)
          : sec >= 60 ? (sec / 60).toStringAsFixed(0) : sec.toStringAsFixed(0),
      unit: sec >= 3600 ? 'ч' : sec >= 60 ? 'м' : 'с', color: _Zal.limeDark);
    }
    return (value: '—', unit: '', color: _Zal.muted);
  }

  WorkoutLog? _findLogForDay(
      ProgramSession session, DaySession daySession, FitnessProvider provider) {
    if (daySession.status != DaySessionStatus.completed || daySession.completedAt == null) {
      return null;
    }
    final target = daySession.completedAt!;
    WorkoutLog? best;
    var bestDiffSec = 60;
    for (final log in provider.logs) {
      if (log.status != WorkoutDayStatus.completed || log.programId != session.programId) {
        continue;
      }
      final diff = (log.endTime ?? log.date).difference(target).inSeconds.abs();
      if (diff < bestDiffSec) {
        best = log;
        bestDiffSec = diff;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final session = provider.sessions.where((s) =>
    s.programId == widget.program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.completed ||
            s.status == ProgramSessionStatus.paused)).firstOrNull;

    if (session == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      });
      return const Scaffold(
        backgroundColor: _Zal.canvas,
        body: Center(child: CircularProgressIndicator(color: _Zal.lime)),
      );
    }
    if (session.status == ProgramSessionStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionScreen(session);
      });
    }

    final index = session.currentDayIndex;
    final currentDay = index >= 0 && index < widget.program.days.length
        ? widget.program.days[index] : null;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBarWithHero(widget.program, session),
          SliverToBoxAdapter(child: _buildProgressOverview(session, widget.program)),
          if (session.status == ProgramSessionStatus.paused)
            SliverToBoxAdapter(child: _buildPausedBanner(session)),
          if (currentDay != null && session.status == ProgramSessionStatus.active)
            SliverToBoxAdapter(child: _buildCurrentDaySection(currentDay, session, provider)),
          SliverToBoxAdapter(child: _buildDayMapSection(session, widget.program, provider)),
          SliverToBoxAdapter(child: _buildActionButtons(session)),
          const SliverToBoxAdapter(child: SizedBox(height: 44)),
        ],
      ),
    );
  }

  // Фото программы, градиент и общая композиция hero сохранены.
  Widget _buildSliverAppBarWithHero(WorkoutProgram program, ProgramSession session) {
    final hasBg = program.backgroundImage != null && program.backgroundImage!.isNotEmpty;
    return SliverAppBar(
      expandedHeight: 238,
      pinned: true,
      floating: false,
      backgroundColor: _Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
        child: _heroCircleButton(Icons.chevron_left_rounded, () {
          HapticFeedback.selectionClick();
          Navigator.pop(context);
        }),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _heroCircleButton(Icons.edit_rounded, () {
            HapticFeedback.selectionClick();
            _showEditDialog(context, program);
          }, color: _Zal.peach, background: _Zal.peachSoft.withOpacity(.92)),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: PopupMenuButton<String>(
            tooltip: 'Действия программы',
            icon: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.42), shape: BoxShape.circle,
              ),
              child: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 20),
            ),
            color: _Zal.paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (v) => _handleMenuAction(v, session, program),
            itemBuilder: (_) => [
              _menuItem('pause',
                  session.status == ProgramSessionStatus.paused
                      ? Icons.play_arrow_rounded : Icons.pause_circle_outline_rounded,
                  session.status == ProgramSessionStatus.paused ? 'Возобновить' : 'Приостановить',
                  _Zal.peach),
              _menuItem('edit', Icons.edit_outlined, 'Редактировать', _Zal.muted),
              _menuItem('abandon', Icons.flag_outlined, 'Завершить программу', _Zal.rose),
            ],
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        title: Text(program.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800,
              shadows: [Shadow(color: Colors.black.withOpacity(.65), blurRadius: 8)],
            )),
        centerTitle: false,
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hasBg)
              Positioned.fill(child: _AppImage(
                  path: program.backgroundImage, fit: BoxFit.cover,
                  fallback: const ColoredBox(color: _Zal.forest)))
            else
              const ColoredBox(color: _Zal.forest),
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.black.withOpacity(.18), Colors.black.withOpacity(.36),
                  Colors.black.withOpacity(.86)],
                stops: const [0, .48, 1],
              )),
            )),
            Positioned(left: 20, right: 20, bottom: 66, child: _heroEyebrow(session)),
            Positioned(left: 0, right: 0, bottom: 0, height: 42,
              child: IgnorePointer(child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [_Zal.canvas.withOpacity(0), _Zal.canvas],
                )),
              )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroEyebrow(ProgramSession session) {
    final paused = session.status == ProgramSessionStatus.paused;
    return Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(.36), borderRadius: BorderRadius.circular(30),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6,
              decoration: BoxDecoration(color: paused ? _Zal.peach : _Zal.lime,
                  shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(paused ? 'НА ПАУЗЕ' : 'ПРОГРАММА АКТИВНА',
              style: GoogleFonts.inter(color: Colors.white, fontSize: 9,
                  letterSpacing: 1, fontWeight: FontWeight.w800)),
        ]),
      ),
      const Spacer(),
      Text('${(session.progressPercent * 100).round()}%',
          style: GoogleFonts.manrope(color: _Zal.lime, fontSize: 24,
              fontWeight: FontWeight.w900)),
    ]);
  }

  Widget _heroCircleButton(IconData icon, VoidCallback onTap,
      {Color color = Colors.white, Color background = const Color(0x66000000)}) {
    return GestureDetector(onTap: onTap, child: Container(
      width: 38, height: 38,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 19),
    ));
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label, Color color) {
    return PopupMenuItem(value: value, child: Row(children: [
      Icon(icon, color: color, size: 19),
      const SizedBox(width: 11),
      Text(label, style: GoogleFonts.inter(
          color: value == 'abandon' ? _Zal.rose : _Zal.ink,
          fontSize: 13, fontWeight: FontWeight.w700)),
    ]));
  }

  // Вместо четырёх одинаковых карточек — одна панель прогресса.
  Widget _buildProgressOverview(ProgramSession session, WorkoutProgram program) {
    final metric = _dominantOfSession(session);
    final percent = session.progressPercent.clamp(0.0, 1.0).toDouble();
    final done = session.daySessions.where((d) => d.status == DaySessionStatus.completed).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(17, 16, 17, 15),
        decoration: BoxDecoration(color: _Zal.paper,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: _Zal.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _eyebrow('ТВОЙ РЕЗУЛЬТАТ'),
              const SizedBox(height: 4),
              Text('${(percent * 100).round()}%',
                  style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 34,
                      height: 1, fontWeight: FontWeight.w900, letterSpacing: -1.5)),
            ])),
            _metricPill(metric.icon, metric.value, metric.unit, metric.color),
          ]),
          const SizedBox(height: 15),
          AnimatedBuilder(
            animation: _progressAnimation ?? const AlwaysStoppedAnimation(0),
            builder: (_, __) {
              final v = (_progressAnimation?.value ?? percent).clamp(0.0, 1.0).toDouble();
              return ClipRRect(borderRadius: BorderRadius.circular(20),
                  child: SizedBox(height: 8, child: Stack(fit: StackFit.expand, children: [
                    const ColoredBox(color: _Zal.forest),
                    FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: v,
                        child: DecoratedBox(decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(colors: [_Zal.limeDark, _Zal.lime])))),
                  ])));
            },
          ),
          const SizedBox(height: 15),
          Row(children: [
            _miniStat('$done', 'выполнено'),
            _vDivider(),
            _miniStat('${program.days.length}', 'всего дней'),
            _vDivider(),
            _miniStat('${session.streak}', 'серия'),
            _vDivider(),
            _miniStat('${session.durationDays}', 'дней'),
          ]),
        ]),
      ),
    );
  }

  Widget _metricPill(IconData icon, String value, String unit, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 7),
        Text(value, style: GoogleFonts.manrope(color: _Zal.ink,
            fontSize: 17, fontWeight: FontWeight.w800)),
        if (unit.isNotEmpty) ...[
          const SizedBox(width: 3),
          Text(unit, style: GoogleFonts.inter(color: color, fontSize: 10)),
        ],
      ]),
    );
  }

  Widget _miniStat(String value, String label) => Expanded(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: GoogleFonts.manrope(color: _Zal.ink,
        fontSize: 17, fontWeight: FontWeight.w800)),
    const SizedBox(height: 2),
    Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8,
            letterSpacing: .45, fontWeight: FontWeight.w700)),
  ],
  ));

  Widget _vDivider() => Container(width: 1, height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 8), color: _Zal.line);

  Widget _eyebrow(String text, {Color color = _Zal.muted}) => Text(text,
      style: GoogleFonts.inter(color: color, fontSize: 9,
          letterSpacing: 1.2, fontWeight: FontWeight.w800));

  Widget _buildPausedBanner(ProgramSession session) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: _Zal.peachSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          const Icon(Icons.pause_circle_filled_rounded, color: _Zal.peach, size: 25),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _eyebrow('ПАУЗА', color: _Zal.peach),
            const SizedBox(height: 3),
            Text('Программа ждёт твоего возвращения',
                style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ])),
          TextButton(
            onPressed: () async {
              HapticFeedback.selectionClick();
              await context.read<FitnessProvider>().resumeProgramSession(session.id);
            },
            style: TextButton.styleFrom(foregroundColor: _Zal.canvas,
                backgroundColor: _Zal.peach,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text('Продолжить', style: GoogleFonts.inter(
                fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }

  Widget _buildCurrentDaySection(WorkoutDay day, ProgramSession session,
      FitnessProvider provider) {
    if (day.isRestDay) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 21, 20, 18),
          decoration: BoxDecoration(color: _Zal.paper,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 42, height: 42,
                  decoration: BoxDecoration(color: _Zal.blue.withOpacity(.12),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.nights_stay_rounded, color: _Zal.blue, size: 21)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _eyebrow('ВОССТАНОВЛЕНИЕ', color: _Zal.blue),
                const SizedBox(height: 3),
                Text('День отдыха', style: GoogleFonts.manrope(color: _Zal.ink,
                    fontSize: 20, fontWeight: FontWeight.w800)),
              ])),
              Text('${session.currentDayIndex + 1}/${widget.program.days.length}',
                  style: GoogleFonts.manrope(color: _Zal.muted,
                      fontSize: 13, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 15),
            Text('Восстановление — часть тренировочного плана. Дай организму время адаптироваться.',
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12, height: 1.5)),
            const SizedBox(height: 18),
            _primaryButton('ПЕРЕЙТИ К СЛЕДУЮЩЕМУ ДНЮ', Icons.arrow_forward_rounded,
                    () async {
                  HapticFeedback.mediumImpact();
                  await provider.skipCurrentDay(reason: 'День отдыха');
                  if (mounted) { _animateProgress(); setState(() {}); }
                }, color: _Zal.blue),
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Container(
        decoration: BoxDecoration(color: _Zal.paper,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 17, 17, 13),
            child: Row(children: [
              Container(width: 42, height: 42,
                  decoration: BoxDecoration(color: _Zal.lime.withOpacity(.12),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.bolt_rounded, color: _Zal.lime, size: 22)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _eyebrow('СЕГОДНЯ · ТВОЯ ТРЕНИРОВКА', color: _Zal.limeDark),
                const SizedBox(height: 3),
                Text('День ${session.currentDayIndex + 1}',
                    style: GoogleFonts.manrope(color: _Zal.ink,
                        fontSize: 20, fontWeight: FontWeight.w800)),
              ])),
              _tinyTag('${day.exercises.length} упражн.'),
            ]),
          ),
          Container(height: 1, color: _Zal.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 14, 17, 15),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _eyebrow('ПЛАН ТРЕНИРОВКИ'),
                const Spacer(),
                Text(_getEstimatedTime(day), style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 13),
              ...day.exercises.take(4).toList().asMap().entries.map((entry) {
                final i = entry.key;
                final ex = entry.value;
                final data = provider.exercises.firstWhere((e) => e.id == ex.exerciseId,
                    orElse: () => Exercise(id: '', name: 'Упражнение'));
                return Padding(
                  padding: EdgeInsets.only(bottom: i == day.exercises.take(4).length - 1 ? 0 : 12),
                  child: Row(children: [
                    Text('${(i + 1).toString().padLeft(2, '0')}',
                        style: GoogleFonts.manrope(color: _Zal.muted.withOpacity(.75),
                            fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    _buildExThumb(data.imageUrl, size: 42, radius: 12,
                        accent: _Zal.lime, fallbackEmoji: data.exerciseType.emoji),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(data.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('${ex.sets.length} подхода', style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10)),
                    ])),
                    const Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 14),
                  ]),
                );
              }),
              if (day.exercises.length > 4) ...[
                const SizedBox(height: 12),
                Text('+ ещё ${day.exercises.length - 4} упражнений в тренировке',
                    style: GoogleFonts.inter(color: _Zal.muted,
                        fontSize: 10, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 17),
              _primaryButton('НАЧАТЬ ТРЕНИРОВКУ', Icons.play_arrow_rounded,
                      () => _startTodayWorkout(context, day)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tinyTag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(color: _Zal.forest,
      borderRadius: BorderRadius.circular(8), ),
    child: Text(text, style: GoogleFonts.inter(color: _Zal.limeDark,
        fontSize: 9, fontWeight: FontWeight.w800)),
  );

  Widget _primaryButton(String label, IconData icon, VoidCallback onTap,
      {Color color = _Zal.lime}) {
    return SizedBox(width: double.infinity, height: 51,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: color,
            foregroundColor: _Zal.canvas, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 19),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.inter(fontSize: 11,
              letterSpacing: .55, fontWeight: FontWeight.w900)),
        ]),
      ),
    );
  }

  Widget _buildExThumb(String? url, {required double size, required double radius,
    required Color accent, required String fallbackEmoji}) {
    final hasImage = url != null && url.isNotEmpty;
    final fallback = Text(fallbackEmoji, style: TextStyle(fontSize: size * .48));
    return Container(
      width: size, height: size, alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: accent.withOpacity(.10),
          borderRadius: BorderRadius.circular(radius)),
      child: !hasImage ? fallback
          : url!.startsWith('assets/')
          ? Image.asset(url, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback)
          : url.startsWith('http')
          ? CachedNetworkImage(imageUrl: url, width: size, height: size,
          fit: BoxFit.cover,
          placeholder: (_, __) => ColoredBox(color: accent.withOpacity(.08)),
          errorWidget: (_, __, ___) => fallback)
          : Image.file(File(url), width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback),
    );
  }

  String _getEstimatedTime(WorkoutDay day) {
    var sets = 0;
    for (final ex in day.exercises) { sets += ex.sets.length; }
    final minutes = sets * 3;
    return minutes < 60 ? '~$minutes мин' : '~${(minutes / 60).toStringAsFixed(1)} ч';
  }

  Widget _buildDayMapSection(ProgramSession session, WorkoutProgram program,
      FitnessProvider provider) {
    final completed = session.daySessions.where(
            (d) => d.status == DaySessionStatus.completed).length;
    final total = program.days.length;
    final ratio = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _eyebrow('ТВОЙ МАРШРУТ'),
            const SizedBox(height: 4),
            Text('Путь программы', style: GoogleFonts.manrope(color: _Zal.ink,
                fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.5)),
          ])),
          Text('$completed', style: GoogleFonts.manrope(color: _Zal.lime,
              fontSize: 27, fontWeight: FontWeight.w900)),
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text('/ $total', style: GoogleFonts.inter(color: _Zal.muted,
                  fontSize: 11, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 12),
        ClipRRect(borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: ratio, minHeight: 4,
                backgroundColor: _Zal.paper2,
                valueColor: const AlwaysStoppedAnimation(_Zal.lime))),
        const SizedBox(height: 15),
        Row(children: [
          _legendDot(_Zal.lime, 'Готово'),
          const SizedBox(width: 14),
          _legendDot(_Zal.peach, 'Сейчас'),
          const SizedBox(width: 14),
          _legendDot(_Zal.muted, 'Далее'),
          const Spacer(),
          Text('НЕДЕЛИ И ДНИ', style: GoogleFonts.inter(color: _Zal.muted,
              fontSize: 8, letterSpacing: .8, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 5),
          decoration: BoxDecoration(color: _Zal.paper,
            borderRadius: BorderRadius.circular(21), ),
          child: Column(children: program.days.asMap().entries.map((entry) {
            final i = entry.key;
            final daySession = i < session.daySessions.length ? session.daySessions[i] : null;
            return _buildDayTile(entry.value, daySession, i,
                session.currentDayIndex, session, provider,
                isLast: i == program.days.length - 1);
          }).toList()),
        ),
      ]),
    );
  }

  Widget _legendDot(Color color, String label) => Row(mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: GoogleFonts.inter(color: _Zal.muted,
            fontSize: 9, fontWeight: FontWeight.w600)),
      ]);

  Widget _buildDayTile(WorkoutDay day, DaySession? daySession, int index,
      int currentIndex, ProgramSession session, FitnessProvider provider,
      {required bool isLast}) {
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
          accent = _Zal.lime;
          icon = Icons.check_rounded;
          completed = true;
          final log = _findLogForDay(session, daySession, provider);
          if (log != null && (log.totalByMetric?.isNotEmpty ?? false)) {
            final metric = _dominantOfLog(log);
            status = metric.unit.isNotEmpty ? '${metric.value} ${metric.unit}' : metric.value;
            statusColor = metric.color;
          } else if (daySession.volumeDone != null && daySession.volumeDone! > 0) {
            status = '${daySession.volumeDone!.toStringAsFixed(0)} кг';
            statusColor = _Zal.lime;
          } else {
            status = 'Выполнено';
            statusColor = _Zal.lime;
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

    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 28, child: Column(children: [
          Container(width: 27, height: 27,
              decoration: BoxDecoration(
                color: current ? _Zal.peachSoft : accent.withOpacity(.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 14)),
          if (!isLast) Expanded(child: Container(width: 1,
              margin: const EdgeInsets.symmetric(vertical: 3),
              color: completed ? _Zal.lime.withOpacity(.42) : _Zal.line)),
        ])),
        const SizedBox(width: 10),
        Expanded(child: Container(
          margin: EdgeInsets.only(bottom: isLast ? 7 : 12),
          padding: const EdgeInsets.fromLTRB(11, 9, 10, 9),
          decoration: BoxDecoration(
            color: current ? _Zal.peachSoft.withOpacity(.55) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ДЕНЬ ${(index + 1).toString().padLeft(2, '0')}${day.isRestDay ? '  ·  ОТДЫХ' : ''}',
                  style: GoogleFonts.inter(color: current ? _Zal.peach : _Zal.muted,
                      fontSize: 8, letterSpacing: .85, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(day.isRestDay ? 'Восстановление' : '${day.exercises.length} упражнений',
                  style: GoogleFonts.manrope(color: _Zal.ink,
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(status, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: statusColor,
                      fontSize: 9, fontWeight: FontWeight.w800)),
              if (daySession?.completedAt != null) ...[
                const SizedBox(height: 3),
                Text(_formatDate(daySession!.completedAt!),
                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8)),
              ],
            ]),
          ]),
        )),
      ],
    ));
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';

  Widget _buildActionButtons(ProgramSession session) {
    if (session.status != ProgramSessionStatus.active) return const SizedBox.shrink();
    final i = session.currentDayIndex;
    final day = i >= 0 && i < widget.program.days.length ? widget.program.days[i] : null;
    if (day == null || day.isRestDay) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 0),
      child: Center(child: TextButton.icon(
        onPressed: () {
          HapticFeedback.selectionClick();
          _confirmSkipDay(context, session);
        },
        icon: const Icon(Icons.skip_next_rounded, size: 17),
        label: Text('Пропустить сегодняшний день',
            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700)),
        style: TextButton.styleFrom(foregroundColor: _Zal.muted,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11)),
      )),
    );
  }

  void _startTodayWorkout(BuildContext context, WorkoutDay day) {
    HapticFeedback.mediumImpact();
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: WorkoutExecutionScreen(day: day, isDark: true),
      ),
    )).then((_) {
      if (mounted) { _checkIfCompleted(); _animateProgress(); }
    });
  }

  void _showEditDialog(BuildContext context, WorkoutProgram program) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: ProgramBuilderScreen(existingProgram: program, isDark: true),
      ),
    ));
  }

  Future<void> _handleMenuAction(String action, ProgramSession session,
      WorkoutProgram program) async {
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

  void _confirmSkipDay(BuildContext context, ProgramSession session) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _bottomSheetShell(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sheetHandle(),
            const SizedBox(height: 22),
            _eyebrow('ИЗМЕНЕНИЕ ПЛАНА', color: _Zal.peach),
            const SizedBox(height: 7),
            Text('Пропустить день?', style: GoogleFonts.manrope(color: _Zal.ink,
                fontSize: 23, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text('Текущая серия — ${session.streak} ${_getDaysWord(session.streak)}. '
                'Можно указать причину, чтобы сохранить контекст.',
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12, height: 1.45)),
            const SizedBox(height: 16),
            TextField(controller: controller, maxLines: 2, cursorColor: _Zal.lime,
                style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
                decoration: _inputDecoration('Причина (необязательно)')),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _secondaryButton('Отмена', () => Navigator.pop(ctx))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: _primaryButton('ПРОПУСТИТЬ ДЕНЬ',
                  Icons.skip_next_rounded, () async {
                    HapticFeedback.mediumImpact();
                    Navigator.pop(ctx);
                    await context.read<FitnessProvider>().skipCurrentDay(reason: controller.text);
                    if (mounted) { _animateProgress(); setState(() {}); }
                  }, color: _Zal.peach)),
            ]),
          ],
        )),
      ),
    ).whenComplete(controller.dispose);
  }

  void _confirmAbandonProgram(BuildContext context, ProgramSession session,
      WorkoutProgram program) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _bottomSheetShell(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetHandle(),
          const SizedBox(height: 22),
          _eyebrow('ЗАВЕРШЕНИЕ', color: _Zal.rose),
          const SizedBox(height: 7),
          Text('Остановить программу?', style: GoogleFonts.manrope(color: _Zal.ink,
              fontSize: 23, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          Text('Текущий прогресс останется в истории, но активное прохождение будет остановлено.',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12, height: 1.5)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: _secondaryButton('Остаться', () => Navigator.pop(ctx))),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: _primaryButton('ОСТАНОВИТЬ',
                Icons.stop_rounded, () async {
                  HapticFeedback.mediumImpact();
                  Navigator.pop(ctx);
                  await context.read<FitnessProvider>().abandonProgramSession(session.id);
                  if (mounted && Navigator.canPop(context)) Navigator.pop(context);
                }, color: _Zal.rose)),
          ]),
        ],
      )),
    );
  }

  Widget _bottomSheetShell({required Widget child}) => Container(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
    decoration: const BoxDecoration(
      color: _Zal.canvas,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(28),
      ),
    ),
    child: SafeArea(
      top: false,
      child: child,
    ),
  );

  Widget _sheetHandle() => Center(child: Container(width: 38, height: 4,
  decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(5))));

  InputDecoration _inputDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
  filled: true, fillColor: _Zal.paper,
  contentPadding: const EdgeInsets.all(14),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
  borderSide: BorderSide.none),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
  borderSide: BorderSide.none),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
  borderSide: BorderSide.none),
  );

  Widget _secondaryButton(String label, VoidCallback onTap) => SizedBox(
  height: 49,
  child: TextButton(
  onPressed: onTap,
  style: TextButton.styleFrom(foregroundColor: _Zal.muted,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
  child: Text(label, style: GoogleFonts.inter(fontSize: 11,
  fontWeight: FontWeight.w700)),
  ),
  );

  void _showCompletionScreen(ProgramSession session) {
  if (!mounted) return;
  Navigator.pushReplacement(context, MaterialPageRoute(
  builder: (_) => ChangeNotifierProvider.value(
  value: context.read<FitnessProvider>(),
  child: ProgramSummaryScreen(session: session, program: widget.program, isDark: true),
  ),
  ));
  }

  String _getDaysWord(int count) {
  if (count % 10 == 1 && count % 100 != 11) return 'день';
  if ([2, 3, 4].contains(count % 10) &&
  ![12, 13, 14].contains(count % 100)) return 'дня';
  return 'дней';
  }
}

// Image loader — прежняя логика для assets / network / local file.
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
      child = Image.asset(p, fit: fit, width: width, height: height,
          errorBuilder: (_, __, ___) => fb);
    } else if (p.startsWith('http')) {
      child = CachedNetworkImage(imageUrl: p, fit: fit, width: width, height: height,
          placeholder: (_, __) => fb, errorWidget: (_, __, ___) => fb);
    } else {
      child = Image.file(File(p), fit: fit, width: width, height: height,
          errorBuilder: (_, __, ___) => fb);
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }
}

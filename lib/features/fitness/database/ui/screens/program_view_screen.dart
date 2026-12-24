// features/fitness/database/ui/screens/program_view_screen.dart
//
// ZAL LIFE — DAY FEED EDITORIAL
// Мигрировано на единый источник темы Zal (zal_theme.dart).

import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'workout_execution_screen.dart';
import 'program_builder_screen.dart';
import 'active_program_screen.dart';
import 'package:zal_life/theme/zal_theme.dart';

/// Стили — геттеры, чтобы цвета брались из фасада Zal на каждый build.
class _T {
  static TextStyle get title => GoogleFonts.manrope(
    fontSize: 25,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
    color: Zal.ink,
  );
  static TextStyle get title2 => GoogleFonts.manrope(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.65,
    color: Zal.ink,
  );
  static TextStyle get headline => GoogleFonts.manrope(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: Zal.ink,
  );
  static TextStyle get body => GoogleFonts.inter(
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w500,
    color: Zal.muted,
  );
  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 11,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: Zal.muted,
  );
  static TextStyle get overline => GoogleFonts.inter(
    fontSize: 9,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.35,
    color: Zal.muted,
  );
  static TextStyle get number => GoogleFonts.manrope(
    fontWeight: FontWeight.w800,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: Zal.ink,
  );
}

class ProgramViewScreen extends StatefulWidget {
  final WorkoutProgram program;
  final bool isDark;

  const ProgramViewScreen({
    super.key,
    required this.program,
    this.isDark = false,
  });

  @override
  State<ProgramViewScreen> createState() => _ProgramViewScreenState();
}

class _ProgramViewScreenState extends State<ProgramViewScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _selectedDayIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.program.type == ProgramType.weekly) {
      _selectedDayIndex = (DateTime.now().weekday - 1).clamp(
          0, widget.program.days.isEmpty ? 0 : widget.program.days.length - 1);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildExThumb(
      String? url, {
        required double size,
        required double radius,
        required Color accent,
        required String fallbackEmoji,
      }) {
    final hasImage = url != null && url.isNotEmpty;
    final fallback = Container(
      color: Zal.sageSoft,
      alignment: Alignment.center,
      child: Text(fallbackEmoji, style: TextStyle(fontSize: size * .48)),
    );
    Widget image;
    if (!hasImage) {
      image = fallback;
    } else if (url.startsWith('assets/')) {
      image = Image.asset(url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback);
    } else if (url.startsWith('http')) {
      image = CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      );
    } else {
      image = Image.file(
        File(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: image),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();
    WorkoutProgram program;
    try {
      program = provider.programs.firstWhere((p) => p.id == widget.program.id);
    } catch (_) {
      program = widget.program;
    }

    final sessions =
    provider.sessions.where((s) => s.programId == program.id).toList();
    final activeSession = sessions
        .where((s) => s.status == ProgramSessionStatus.active)
        .firstOrNull;
    final isActive = activeSession != null;

    return Scaffold(
      backgroundColor: Zal.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(program, provider, isActive),
            if (program.days.isEmpty)
              Expanded(child: _buildEmptyProgram())
            else ...[
              _buildProgramHeader(program, activeSession),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDayView(program, activeSession),
                    _buildOverviewView(program, activeSession),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(
      WorkoutProgram program,
      FitnessProvider provider,
      bool isProgramActive,
      ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
      child: Row(
        children: [
          _roundAction(
            Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isProgramActive ? Zal.sage : Zal.muted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    isProgramActive
                        ? 'АКТИВНАЯ ПРОГРАММА'
                        : 'ТРЕНИРОВОЧНАЯ ПРОГРАММА',
                    style: _T.overline.copyWith(
                      color: isProgramActive ? Zal.sage : Zal.muted,
                      fontSize: 8.5,
                    ),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(program.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _T.headline.copyWith(fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _roundAction(
            Icons.edit_outlined,
            color: Zal.peach,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: provider,
                  child: ProgramBuilderScreen(existingProgram: program),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          _roundAction(
            Icons.delete_outline_rounded,
            color: Zal.rose,
            onTap: () => _confirmDelete(program, provider),
          ),
        ],
      ),
    );
  }

  Widget _roundAction(IconData icon,
      {Color? color, required VoidCallback onTap}) {
    final fg = color ?? Zal.ink;
    return Material(
      color: Zal.paper,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 18, color: fg),
        ),
      ),
    );
  }

  Widget _buildProgramHeader(
      WorkoutProgram program, ProgramSession? activeSession) {
    final image = program.backgroundImage;
    final hasBg = image != null && image.isNotEmpty;
    Widget? background;
    if (hasBg) {
      background = image.startsWith('assets/')
          ? Image.asset(image,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: Zal.forest))
          : CachedNetworkImage(
          imageUrl: image,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => Container(color: Zal.forest));
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 5, 18, 15),
      height: 174,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Zal.forest,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (background != null) background,
          if (background != null)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(.08),
                    Colors.black.withOpacity(.78),
                  ],
                ),
              ),
            )
          else
            Positioned(
              right: -24,
              top: -45,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withOpacity(.08), width: 35),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  _headerTag(program.type.displayName, hasBg),
                  const SizedBox(width: 7),
                  _headerTag('${program.days.length} дней', hasBg),
                  const Spacer(),
                  if (activeSession != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: Zal.lime,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.bolt_rounded, size: 13, color: Zal.forest),
                        const SizedBox(width: 4),
                        Text('${(activeSession.progressPercent * 100).toInt()}%',
                            style: _T.number
                                .copyWith(fontSize: 11, color: Zal.forest)),
                      ]),
                    ),
                ]),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      program.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: 23,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.7,
                        color: Colors.white,
                      ),
                    ),
                    if (program.description != null &&
                        program.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(program.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _T.body.copyWith(
                              color: Colors.white.withOpacity(.78),
                              fontSize: 11)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerTag(String label, bool onImage) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: onImage
          ? Colors.white.withOpacity(.17)
          : Colors.white.withOpacity(.13),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label,
        style: _T.caption.copyWith(color: Colors.white, fontSize: 10)),
  );

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Zal.paperAlt,
          borderRadius: BorderRadius.circular(15),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: Zal.forest,
          unselectedLabelColor: Zal.muted,
          indicator: BoxDecoration(
            color: Zal.paper,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Zal.forest.withOpacity(.07),
                  blurRadius: 8,
                  offset: const Offset(0, 2)),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: _T.caption
              .copyWith(fontWeight: FontWeight.w800, color: Zal.forest),
          unselectedLabelStyle:
          _T.caption.copyWith(fontWeight: FontWeight.w700),
          tabs: const [Tab(text: 'ПО ДНЯМ'), Tab(text: 'СТРУКТУРА')],
        ),
      ),
    );
  }

  Widget _buildDayView(
      WorkoutProgram program, ProgramSession? activeSession) {
    if (program.days.isEmpty) return _buildEmptyProgram();
    final index = _selectedDayIndex.clamp(0, program.days.length - 1);
    final day = program.days[index];

    return Column(
      children: [
        _buildDaySelector(program),
        const SizedBox(height: 5),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDayCard(day),
                if (!day.isRestDay && day.exercises.isNotEmpty) ...[
                  const SizedBox(height: 25),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('План тренировки',
                          style: _T.title2.copyWith(fontSize: 18)),
                      const Spacer(),
                      Text('${day.exercises.length} УПРАЖНЕНИЙ',
                          style: _T.overline.copyWith(fontSize: 8)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text('Последовательность и параметры нагрузки',
                      style: _T.caption),
                  const SizedBox(height: 15),
                  ...day.exercises
                      .asMap()
                      .entries
                      .map((e) => _buildExerciseCard(e.value, e.key)),
                ],
                if (day.notes != null && day.notes!.isNotEmpty) ...[
                  const SizedBox(height: 17),
                  _buildNotesCard(day.notes!),
                ],
              ],
            ),
          ),
        ),
        if (!day.isRestDay && day.exercises.isNotEmpty)
          _buildActionButtons(program, day, activeSession),
      ],
    );
  }

  Widget _buildDaySelector(WorkoutProgram program) {
    const dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final today = DateTime.now().weekday - 1;

    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: program.days.length,
        itemBuilder: (context, index) {
          final day = program.days[index];
          final selected = index == _selectedDayIndex;
          final isToday = index == today && program.type == ProgramType.weekly;
          final label = program.type == ProgramType.weekly
              ? dayNames[index % 7]
              : 'ДЕНЬ ${index + 1}';

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedDayIndex = index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              width: program.type == ProgramType.weekly ? 48 : 64,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: selected ? Zal.forest : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label,
                      style: _T.caption.copyWith(
                        fontSize:
                        program.type == ProgramType.weekly ? 10 : 8,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? Colors.white
                            : (isToday ? Zal.sage : Zal.muted),
                      )),
                  const SizedBox(height: 6),
                  if (day.isRestDay)
                    Icon(Icons.self_improvement_rounded,
                        size: 17, color: selected ? Zal.lime : Zal.blue)
                  else
                    Text('${day.exercises.length}',
                        style: _T.number.copyWith(
                            fontSize: 17,
                            color: selected ? Colors.white : Zal.ink)),
                  if (isToday)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: selected ? Zal.lime : Zal.sage,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDayCard(WorkoutDay day) {
    final rest = day.isRestDay;
    final accent = rest ? Zal.blue : Zal.sage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
      decoration: BoxDecoration(
        color: rest ? Zal.blueSoft : Zal.sageSoft,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
              color: Zal.paper, borderRadius: BorderRadius.circular(16)),
          child: Icon(rest ? Icons.spa_rounded : Icons.fitness_center_rounded,
              color: accent, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('День ${day.dayNumber}',
                    style: _T.number.copyWith(fontSize: 19)),
                const SizedBox(height: 2),
                Text(rest ? 'Восстановление и отдых' : 'Тренировочный день',
                    style: _T.caption
                        .copyWith(color: accent, fontWeight: FontWeight.w800)),
              ],
            )),
        if (!rest && day.exercises.isNotEmpty)
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${day.exercises.length}',
                style: _T.number.copyWith(fontSize: 23, color: Zal.forest)),
            Text('УПР.',
                style: _T.overline.copyWith(fontSize: 8, color: Zal.sage)),
          ]),
      ]),
    );
  }

  Widget _buildExerciseCard(WorkoutExercise exercise, int index) {
    final provider = context.read<FitnessProvider>();
    final data = provider.exercises.firstWhere(
          (e) => e.id == exercise.exerciseId,
      orElse: () => Exercise(id: '', name: 'Удалено'),
    );
    final accent = data.muscleGroups.isNotEmpty
        ? data.muscleGroups.first.color
        : Zal.peach;
    final format =
    FitnessHelpers.resolveFormat(exercise, data.id.isEmpty ? null : data);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Zal.line, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SizedBox(
              width: 25,
              child: Text('${(index + 1).toString().padLeft(2, '0')}',
                  style: _T.number.copyWith(fontSize: 11, color: Zal.muted)),
            ),
            _buildExThumb(data.imageUrl,
                size: 54,
                radius: 16,
                accent: accent,
                fallbackEmoji: data.exerciseType.emoji),
            const SizedBox(width: 13),
            Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _T.headline.copyWith(fontSize: 14)),
                    const SizedBox(height: 5),
                    Row(children: [
                      Text('${format.emoji} ${format.shortName}',
                          style: _T.caption.copyWith(
                              color: Zal.sage,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                      if (data.muscleGroups.isNotEmpty) ...[
                        const SizedBox(width: 7),
                        Flexible(
                            child: Text(
                              data.muscleGroups.map((m) => m.displayName).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _T.caption.copyWith(fontSize: 10),
                            )),
                      ],
                    ]),
                  ],
                )),
          ]),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 38),
            child: Wrap(
              spacing: 7,
              runSpacing: 7,
              children: exercise.sets.map((set) {
                final value = FitnessHelpers.formatSetForDisplay(set, format);
                final warmup = set.isWarmup;
                return Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: warmup ? Zal.peachSoft : Zal.paper,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('П${set.setNumber}',
                        style: _T.caption.copyWith(
                            color: warmup ? Zal.peach : Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 7),
                    Text(value, style: _T.number.copyWith(fontSize: 11)),
                    if (warmup) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.local_fire_department_rounded,
                          size: 11, color: Zal.peach),
                    ],
                  ]),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard(String notes) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
          color: Zal.yellowSoft, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.sticky_note_2_outlined, size: 16, color: Zal.yellow),
          const SizedBox(width: 8),
          Text('Заметка к дню', style: _T.headline.copyWith(fontSize: 13)),
        ]),
        const SizedBox(height: 8),
        Text(notes, style: _T.body.copyWith(color: Zal.ink)),
      ]),
    );
  }

  Widget _buildActionButtons(
      WorkoutProgram program, WorkoutDay day, ProgramSession? activeSession) {
    final provider = context.read<FitnessProvider>();
    final hasActive = provider.activeSession != null;
    final thisActive = activeSession != null;

    return Container(
      padding: EdgeInsets.fromLTRB(
          18, 12, 18, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Zal.canvas,
        boxShadow: [
          BoxShadow(
              color: Zal.ink.withOpacity(.045),
              blurRadius: 18,
              offset: const Offset(0, -6)),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (thisActive && activeSession.currentDayIndex == _selectedDayIndex)
          _buildPrimaryButton(
            label: 'НАЧАТЬ ДЕНЬ',
            icon: Icons.play_arrow_rounded,
            color: Zal.lime,
            onTap: () => _startWorkout(day),
          )
        else if (!hasActive && !thisActive) ...[
          _buildPrimaryButton(
            label: 'НАЧАТЬ ПРОХОЖДЕНИЕ',
            icon: Icons.flag_rounded,
            color: Zal.forest,
            textColor: Colors.white,
            onTap: () => _showStartProgramDialog(program, provider),
          ),
          const SizedBox(height: 8),
          _buildSecondaryButton(
            label: 'РАЗОВАЯ ТРЕНИРОВКА',
            icon: Icons.bolt_rounded,
            onTap: () => _startWorkout(day),
          ),
        ] else if (hasActive && !thisActive)
          _buildPrimaryButton(
            label: 'НАЧАТЬ ТРЕНИРОВКУ',
            icon: Icons.play_arrow_rounded,
            color: Zal.forest,
            textColor: Colors.white,
            onTap: () => _startWorkout(day),
          )
        else if (thisActive)
            _buildPrimaryButton(
              label: 'ПЕРЕЙТИ К ПРОГРАММЕ',
              icon: Icons.route_rounded,
              color: Zal.forest,
              textColor: Colors.white,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: provider,
                    child: ActiveProgramScreen(program: program, isDark: false),
                  ),
                ),
              ),
            ),
      ]),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    final fg = textColor ?? Zal.forest;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 19, color: fg),
            const SizedBox(width: 9),
            Text(label, style: _T.headline.copyWith(color: fg, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton(
      {required String label,
        required IconData icon,
        required VoidCallback onTap}) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: Zal.ink),
            const SizedBox(width: 7),
            Text(label,
                style: _T.caption
                    .copyWith(color: Zal.ink, fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }

  void _showStartProgramDialog(
      WorkoutProgram program, FitnessProvider provider) {
    ProgramDifficulty selected = ProgramDifficulty.standard;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: Zal.canvas,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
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
                              color: Zal.line,
                              borderRadius: BorderRadius.circular(3)))),
                  const SizedBox(height: 22),
                  Text('Как будем проходить?', style: _T.title2),
                  const SizedBox(height: 5),
                  Text('Выбери уровень строгости программы', style: _T.body),
                  const SizedBox(height: 19),
                  _buildDifficultyOption(
                      '◌',
                      'Гибкий',
                      'Можно пропускать дни без штрафов',
                      selected == ProgramDifficulty.flexible,
                          () => setSheetState(
                              () => selected = ProgramDifficulty.flexible)),
                  const SizedBox(height: 7),
                  _buildDifficultyOption(
                      '◉',
                      'Стандарт',
                      'Пропуск сбрасывает серию',
                      selected == ProgramDifficulty.standard,
                          () => setSheetState(
                              () => selected = ProgramDifficulty.standard)),
                  const SizedBox(height: 7),
                  _buildDifficultyOption(
                      '✦',
                      'Хардкор',
                      'Пропуск приводит к сбросу недели',
                      selected == ProgramDifficulty.hardcore,
                          () => setSheetState(
                              () => selected = ProgramDifficulty.hardcore)),
                  const SizedBox(height: 22),
                  Row(children: [
                    Expanded(
                        child: SizedBox(
                            height: 51,
                            child: TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: TextButton.styleFrom(
                                backgroundColor: Zal.paperAlt,
                                foregroundColor: Zal.ink,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15)),
                              ),
                              child: const Text('Отмена'),
                            ))),
                    const SizedBox(width: 10),
                    Expanded(
                        flex: 2,
                        child: SizedBox(
                            height: 51,
                            child: ElevatedButton(
                              onPressed: () async {
                                HapticFeedback.mediumImpact();
                                Navigator.pop(ctx);
                                try {
                                  await provider.startProgramSession(
                                      program.id,
                                      difficulty: selected);
                                  if (context.mounted) {
                                    Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ChangeNotifierProvider.value(
                                                value: provider,
                                                child: ActiveProgramScreen(
                                                    program: program,
                                                    isDark: false),
                                              ),
                                        ));
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(e.toString()),
                                          backgroundColor: Zal.rose,
                                          behavior: SnackBarBehavior.floating,
                                        ));
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Zal.forest,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15)),
                              ),
                              child: const Text('НАЧАТЬ ПРОГРАММУ'),
                            ))),
                  ]),
                ]),
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyOption(
      String symbol, String title, String desc, bool selected, VoidCallback onTap) {
    return Material(
      color: selected ? Zal.sageSoft : Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          child: Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: selected ? Zal.paper : Zal.canvas,
                    shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(symbol,
                    style: TextStyle(
                        fontSize: 18,
                        color: selected ? Zal.sage : Zal.muted))),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: _T.headline.copyWith(fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(desc, style: _T.caption),
                    ])),
            if (selected)
              Icon(Icons.check_circle_rounded, color: Zal.sage, size: 21),
          ]),
        ),
      ),
    );
  }

  Widget _buildOverviewView(
      WorkoutProgram program, ProgramSession? activeSession) {
    final columns = program.type == ProgramType.monthly ? 7 : 4;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Календарь программы',
            style: _T.title2.copyWith(fontSize: 18)),
        const SizedBox(height: 5),
        Text('Нажми на день, чтобы открыть его план', style: _T.caption),
        const SizedBox(height: 17),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 7,
            mainAxisSpacing: 7,
            childAspectRatio: columns == 7 ? .78 : .92,
          ),
          itemCount: program.days.length,
          itemBuilder: (context, index) {
            final day = program.days[index];
            final current = activeSession != null &&
                activeSession.currentDayIndex == index;
            return _buildOverviewDayCard(day, index, current);
          },
        ),
        const SizedBox(height: 26),
        _buildOverviewSummary(program),
      ]),
    );
  }

  Widget _buildOverviewDayCard(
      WorkoutDay day, int index, bool isCurrentDay) {
    const dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final today = DateTime.now().weekday - 1;
    final weekly = widget.program.type == ProgramType.weekly;
    final isToday = index == today && weekly;
    final label = weekly ? dayNames[index % 7] : '${index + 1}';
    final accent = isCurrentDay
        ? Zal.sage
        : (day.isRestDay
        ? Zal.blue
        : (isToday ? Zal.peach : Zal.ink));

    return Material(
      color: isCurrentDay ? Zal.sageSoft : Zal.paper,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          setState(() {
            _selectedDayIndex = index;
            _tabController.animateTo(0);
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (isCurrentDay)
              Icon(Icons.bolt_rounded, size: 12, color: Zal.sage)
            else
              Text(label,
                  style: _T.caption.copyWith(
                      fontSize: 9,
                      color: accent,
                      fontWeight: FontWeight.w800)),
            if (isCurrentDay) ...[
              const SizedBox(height: 1),
              Text(label,
                  style: _T.caption.copyWith(
                      fontSize: 9,
                      color: accent,
                      fontWeight: FontWeight.w800)),
            ],
            const SizedBox(height: 7),
            if (day.isRestDay)
              Icon(Icons.spa_rounded, size: 17, color: Zal.blue)
            else
              Text('${day.exercises.length}',
                  style: _T.number.copyWith(fontSize: 19, color: accent)),
            const SizedBox(height: 3),
            Text(day.isRestDay ? 'ОТДЫХ' : 'УПР.',
                style: _T.overline.copyWith(fontSize: 7, color: Zal.muted)),
            if (isToday && !isCurrentDay)
              Container(
                  margin: const EdgeInsets.only(top: 3),
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Zal.peach, shape: BoxShape.circle)),
          ]),
        ),
      ),
    );
  }

  Widget _buildOverviewSummary(WorkoutProgram program) {
    var totalExercises = 0;
    var totalSets = 0;
    var restDays = 0;
    for (final day in program.days) {
      if (day.isRestDay) {
        restDays++;
      } else {
        totalExercises += day.exercises.length;
        for (final exercise in day.exercises) {
          totalSets += exercise.sets.length;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(17, 18, 17, 17),
      decoration: BoxDecoration(
          color: Zal.forest, borderRadius: BorderRadius.circular(23)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('СОСТАВ ПРОГРАММЫ',
            style: _T.overline.copyWith(color: Colors.white.withOpacity(.58))),
        const SizedBox(height: 17),
        Row(children: [
          _buildSummaryItem('${program.days.length}', 'ДНЕЙ'),
          _summaryDivider(),
          _buildSummaryItem('$totalExercises', 'УПРАЖНЕНИЙ'),
          _summaryDivider(),
          _buildSummaryItem('$totalSets', 'ПОДХОДОВ'),
          _summaryDivider(),
          _buildSummaryItem('$restDays', 'ОТДЫХА'),
        ]),
      ]),
    );
  }

  Widget _summaryDivider() =>
      Container(width: 1, height: 43, color: Colors.white.withOpacity(.13));

  Widget _buildSummaryItem(String value, String label) {
    return Expanded(
        child: Column(children: [
          Text(value, style: _T.number.copyWith(fontSize: 23, color: Colors.white)),
          const SizedBox(height: 5),
          Text(label,
              textAlign: TextAlign.center,
              style: _T.overline
                  .copyWith(fontSize: 7, color: Colors.white.withOpacity(.58))),
        ]));
  }

  Widget _buildEmptyProgram() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                  color: Zal.sageSoft, shape: BoxShape.circle),
              child: Icon(Icons.fitness_center_rounded,
                  size: 35, color: Zal.sage)),
          const SizedBox(height: 22),
          Text('Пока нет плана', style: _T.title2),
          const SizedBox(height: 7),
          Text('Добавь тренировочные дни и упражнения в редакторе программы.',
              textAlign: TextAlign.center, style: _T.body),
        ]),
      ),
    );
  }

  void _startWorkout(WorkoutDay day) {
    final provider = context.read<FitnessProvider>();
    HapticFeedback.mediumImpact();
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider.value(
            value: provider,
            child: WorkoutExecutionScreen(day: day),
          ),
        ));
  }

  void _confirmDelete(WorkoutProgram program, FitnessProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 35),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
          decoration: BoxDecoration(
              color: Zal.paper, borderRadius: BorderRadius.circular(24)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Zal.roseSoft, shape: BoxShape.circle),
                child: Icon(Icons.delete_outline_rounded,
                    color: Zal.rose, size: 22)),
            const SizedBox(height: 16),
            Text('Удалить программу?',
                textAlign: TextAlign.center,
                style: _T.title2.copyWith(fontSize: 18)),
            const SizedBox(height: 7),
            Text(
                '«${program.name}» будет удалена без возможности восстановления.',
                textAlign: TextAlign.center,
                style: _T.body),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                  child: SizedBox(
                      height: 47,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                            backgroundColor: Zal.canvas,
                            foregroundColor: Zal.ink,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                        child: const Text('Оставить'),
                      ))),
              const SizedBox(width: 9),
              Expanded(
                  child: SizedBox(
                      height: 47,
                      child: TextButton(
                        onPressed: () async {
                          HapticFeedback.mediumImpact();
                          await provider.deleteProgram(program.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) Navigator.pop(context);
                        },
                        style: TextButton.styleFrom(
                            backgroundColor: Zal.roseSoft,
                            foregroundColor: Zal.rose,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                        child: const Text('Удалить'),
                      ))),
            ]),
          ]),
        ),
      ),
    );
  }
}
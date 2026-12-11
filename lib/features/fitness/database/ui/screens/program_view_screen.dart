
// features/fitness/database/ui/screens/program_view_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// Borderless edition:
// — Без рамок и контуров.
// — Разделение элементов через цвет, геометрию и отступы.
// — Сохранена функциональность исходного экрана.
// ═══════════════════════════════════════════════════════════════════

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

// ═══════════════════════════════════════════════════════════════════
// DESIGN SYSTEM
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

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: _Zal.ink,
  );

  static TextStyle title2 = GoogleFonts.manrope(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: _Zal.ink,
  );

  static TextStyle headline = GoogleFonts.manrope(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: _Zal.ink,
  );

  static TextStyle body = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: _Zal.muted,
  );

  static TextStyle caption = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: _Zal.muted,
  );

  static TextStyle overline = GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.4,
    color: _Zal.muted,
  );

  static TextStyle number = GoogleFonts.manrope(
    fontWeight: FontWeight.w800,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class ProgramViewScreen extends StatefulWidget {
  final WorkoutProgram program;
  final bool isDark;

  const ProgramViewScreen({
    super.key,
    required this.program,
    this.isDark = true,
  });

  @override
  State<ProgramViewScreen> createState() => _ProgramViewScreenState();
}

class _ProgramViewScreenState extends State<ProgramViewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedDayIndex = 0;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    if (widget.program.type == ProgramType.weekly) {
      _selectedDayIndex = DateTime.now().weekday - 1;

      if (_selectedDayIndex < 0) {
        _selectedDayIndex = 0;
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════
  // EXERCISE THUMBNAIL
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExThumb(
      String? url, {
        required double size,
        required double radius,
        required Color accent,
        required String fallbackEmoji,
      }) {
    final hasImage = url != null && url.isNotEmpty;

    final Widget fallback = Text(
      fallbackEmoji,
      style: TextStyle(fontSize: size * 0.50),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _Zal.forest2,
        borderRadius: BorderRadius.circular(radius),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? (url!.startsWith('assets/')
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
            Container(color: _Zal.forest2),
        errorWidget: (_, __, ___) => fallback,
      )
          : Image.file(
        File(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ))
          : fallback,
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();

    WorkoutProgram program;

    try {
      program = provider.programs.firstWhere(
            (p) => p.id == widget.program.id,
      );
    } catch (_) {
      program = widget.program;
    }

    final sessionForProgram = provider.sessions
        .where((s) => s.programId == program.id)
        .toList();

    final activeSession = sessionForProgram
        .where((s) => s.status == ProgramSessionStatus.active)
        .firstOrNull;

    final isProgramActive = activeSession != null;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(program, provider, isProgramActive),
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

  // ═════════════════════════════════════════════════════════════════
  // APP BAR
  // ═════════════════════════════════════════════════════════════════

  Widget _buildAppBar(
      WorkoutProgram program,
      FitnessProvider provider,
      bool isProgramActive,
      ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: _Zal.ink,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 2,
                      decoration: BoxDecoration(
                        color: isProgramActive
                            ? _Zal.limeDark
                            : _Zal.muted,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isProgramActive
                          ? 'АКТИВНАЯ ПРОГРАММА'
                          : 'ПРОГРАММА',
                      style: _T.overline.copyWith(
                        color: isProgramActive
                            ? _Zal.limeDark
                            : _Zal.muted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  program.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _T.title2,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChangeNotifierProvider.value(
                    value: provider,
                    child: ProgramBuilderScreen(
                      existingProgram: program,
                    ),
                  ),
                ),
              );
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: _Zal.peach,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _confirmDelete(program, provider),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: _Zal.rose,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PROGRAM HEADER
  // ═════════════════════════════════════════════════════════════════

  Widget _buildProgramHeader(
      WorkoutProgram program,
      ProgramSession? activeSession,
      ) {
    final hasBg = program.backgroundImage != null &&
        program.backgroundImage!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      height: 160,
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasBg)
            program.backgroundImage!.startsWith('assets/')
                ? Image.asset(
              program.backgroundImage!,
              fit: BoxFit.cover,
            )
                : CachedNetworkImage(
              imageUrl: program.backgroundImage!,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) =>
                  Container(color: _Zal.forest2),
            ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.85),
                ],
                stops: const [0.3, 1.0],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildInfoPill(
                      program.type.displayName,
                      hasBg ? Colors.white : _Zal.ink,
                      hasBg
                          ? Colors.white.withOpacity(0.15)
                          : _Zal.forest2,
                    ),
                    const SizedBox(width: 6),
                    _buildInfoPill(
                      '${program.days.length} дней',
                      hasBg ? Colors.white : _Zal.ink,
                      hasBg
                          ? Colors.white.withOpacity(0.15)
                          : _Zal.forest2,
                    ),
                    const Spacer(),
                    if (activeSession != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.limeDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: _Zal.forest,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${(activeSession.progressPercent * 100).toInt()}%',
                              style: _T.number.copyWith(
                                color: _Zal.forest,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (program.description != null &&
                    program.description!.isNotEmpty)
                  Text(
                    program.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _T.body.copyWith(
                      color: hasBg
                          ? Colors.white.withOpacity(0.85)
                          : _Zal.muted,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPill(
      String label,
      Color textColor,
      Color bgColor,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: _T.caption.copyWith(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // TAB BAR
  // ═════════════════════════════════════════════════════════════════

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(16),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: _Zal.forest,
          unselectedLabelColor: _Zal.muted,
          indicator: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: _T.caption.copyWith(
            fontWeight: FontWeight.w800,
            color: _Zal.forest,
          ),
          unselectedLabelStyle: _T.caption.copyWith(
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(text: 'ДЕНЬ'),
            Tab(text: 'ОБЗОР'),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // DAY VIEW
  // ═════════════════════════════════════════════════════════════════

  Widget _buildDayView(
      WorkoutProgram program,
      ProgramSession? activeSession,
      ) {
    if (program.days.isEmpty) {
      return _buildEmptyProgram();
    }

    final day = program.days[
    _selectedDayIndex.clamp(0, program.days.length - 1)];

    return Column(
      children: [
        _buildDaySelector(program),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDayCard(day),
                if (!day.isRestDay && day.exercises.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        'Упражнения',
                        style: _T.headline,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _Zal.forest2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${day.exercises.length}',
                          style: _T.number.copyWith(
                            fontSize: 11,
                            color: _Zal.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...day.exercises.asMap().entries.map(
                        (e) => _buildExerciseCard(e.value, e.key),
                  ),
                ],
                if (day.notes != null && day.notes!.isNotEmpty) ...[
                  const SizedBox(height: 22),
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

  // ═════════════════════════════════════════════════════════════════
  // DAY SELECTOR
  // ═════════════════════════════════════════════════════════════════

  Widget _buildDaySelector(WorkoutProgram program) {
    final dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final today = DateTime.now().weekday - 1;

    return SizedBox(
      height: 68,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: program.days.length,
        itemBuilder: (context, index) {
          final day = program.days[index];
          final isSelected = index == _selectedDayIndex;

          final isToday = index == today &&
              program.type == ProgramType.weekly;

          final hasExercises = day.exercises.isNotEmpty;

          final label = program.type == ProgramType.weekly
              ? dayNames[index % 7]
              : 'Д${index + 1}';

          return GestureDetector(
            onTap: () {
              setState(() => _selectedDayIndex = index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? _Zal.limeDark.withOpacity(0.15)
                    : _Zal.paper,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: _T.number.copyWith(
                      fontSize: 11,
                      color: isSelected ? _Zal.limeDark : _Zal.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (day.isRestDay)
                    Icon(
                      Icons.bedtime_rounded,
                      size: 16,
                      color: isSelected ? _Zal.limeDark : _Zal.muted,
                    )
                  else
                    Text(
                      '${day.exercises.length}',
                      style: _T.number.copyWith(
                        fontSize: 16,
                        color: hasExercises
                            ? (isSelected ? _Zal.limeDark : _Zal.ink)
                            : _Zal.muted,
                      ),
                    ),
                  if (isToday && !isSelected)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: _Zal.peach,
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

  // ═════════════════════════════════════════════════════════════════
  // DAY CARD
  // ═════════════════════════════════════════════════════════════════

  Widget _buildDayCard(WorkoutDay day) {
    final isRest = day.isRestDay;
    final accent = isRest ? _Zal.blue : _Zal.limeDark;
    final bg = isRest
        ? _Zal.blue.withOpacity(0.08)
        : _Zal.forest2;

    final icon = isRest
        ? Icons.bedtime_rounded
        : Icons.fitness_center_rounded;

    final title = isRest ? 'Отдых' : 'Тренировка';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'День ${day.dayNumber}',
                  style: _T.number.copyWith(
                    fontSize: 18,
                    color: _Zal.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: _T.caption.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (!isRest && day.exercises.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${day.exercises.length} упр.',
                style: _T.number.copyWith(
                  fontSize: 11,
                  color: _Zal.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EXERCISE CARD
  // ═════════════════════════════════════════════════════════════════

  Widget _buildExerciseCard(
      WorkoutExercise exercise,
      int index,
      ) {
    final provider = context.read<FitnessProvider>();

    final exerciseData = provider.exercises.firstWhere(
          (e) => e.id == exercise.exerciseId,
      orElse: () => Exercise(
        id: '',
        name: 'Удалено',
      ),
    );

    final accent = exerciseData.muscleGroups.isNotEmpty
        ? exerciseData.muscleGroups.first.color
        : _Zal.peach;

    final format = FitnessHelpers.resolveFormat(
      exercise,
      exerciseData.id.isEmpty ? null : exerciseData,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${index + 1}',
                style: _T.number.copyWith(
                  fontSize: 14,
                  color: _Zal.muted,
                ),
              ),
              const SizedBox(width: 12),
              _buildExThumb(
                exerciseData.imageUrl,
                size: 42,
                radius: 12,
                accent: accent,
                fallbackEmoji: exerciseData.exerciseType.emoji,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exerciseData.name,
                      style: _T.headline.copyWith(fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _Zal.forest2,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${format.emoji} ${format.shortName}',
                            style: _T.caption.copyWith(fontSize: 10),
                          ),
                        ),
                        if (exerciseData.muscleGroups.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              exerciseData.muscleGroups
                                  .map((m) => m.displayName)
                                  .join(' • '),
                              style: _T.caption.copyWith(fontSize: 10),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: exercise.sets.map((set) {
              final displayText =
              FitnessHelpers.formatSetForDisplay(set, format);

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: set.isWarmup
                      ? _Zal.peachSoft
                      : _Zal.forest2,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'П${set.setNumber}',
                      style: _T.number.copyWith(
                        fontSize: 10,
                        color: set.isWarmup
                            ? _Zal.peach
                            : _Zal.muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      displayText,
                      style: _T.number.copyWith(
                        fontSize: 12,
                        color: _Zal.ink,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // NOTES CARD
  // ═════════════════════════════════════════════════════════════════

  Widget _buildNotesCard(String notes) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notes_rounded,
                size: 16,
                color: _Zal.peach,
              ),
              const SizedBox(width: 8),
              Text(
                'Заметки',
                style: _T.headline.copyWith(fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            notes,
            style: _T.body.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // ACTION BUTTONS
  // ═════════════════════════════════════════════════════════════════

  Widget _buildActionButtons(
      WorkoutProgram program,
      WorkoutDay day,
      ProgramSession? activeSession,
      ) {
    final provider = context.read<FitnessProvider>();
    final hasActiveSession = provider.activeSession != null;
    final isThisProgramActive = activeSession != null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        14 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: _Zal.canvas,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isThisProgramActive &&
              activeSession.currentDayIndex == _selectedDayIndex)
            _buildPrimaryButton(
              label: 'НАЧАТЬ ДЕНЬ',
              icon: Icons.play_arrow_rounded,
              color: _Zal.lime,
              onTap: () => _startWorkout(day),
            )
          else if (!hasActiveSession && !isThisProgramActive) ...[
            _buildPrimaryButton(
              label: 'НАЧАТЬ ПРОХОЖДЕНИЕ',
              icon: Icons.flag_rounded,
              color: _Zal.peach,
              textColor: _Zal.ink,
              onTap: () => _showStartProgramDialog(
                program,
                provider,
              ),
            ),
            const SizedBox(height: 8),
            _buildSecondaryButton(
              label: 'ПРОСТО ТРЕНИРОВКА',
              icon: Icons.play_arrow_rounded,
              onTap: () => _startWorkout(day),
            ),
          ] else if (hasActiveSession && !isThisProgramActive)
            _buildPrimaryButton(
              label: 'НАЧАТЬ ТРЕНИРОВКУ',
              icon: Icons.play_arrow_rounded,
              color: _Zal.peach,
              textColor: _Zal.ink,
              onTap: () => _startWorkout(day),
            )
          else if (isThisProgramActive)
              _buildPrimaryButton(
                label: 'К ПРОХОЖДЕНИЮ',
                icon: Icons.map_rounded,
                color: _Zal.blue,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: provider,
                        child: ActiveProgramScreen(
                          program: program,
                          isDark: true,
                        ),
                      ),
                    ),
                  );
                },
                textColor: _Zal.ink,
              ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Color textColor = _Zal.forest,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: textColor,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: _T.headline.copyWith(
                  color: textColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: _Zal.paper,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: _Zal.ink,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: _T.headline.copyWith(
                  color: _Zal.ink,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // START PROGRAM SHEET
  // ═════════════════════════════════════════════════════════════════

  void _showStartProgramDialog(
      WorkoutProgram program,
      FitnessProvider provider,
      ) {
    ProgramDifficulty selectedDifficulty = ProgramDifficulty.standard;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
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
                      color: _Zal.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Режим прохождения',
                  style: _T.title2,
                ),
                const SizedBox(height: 6),
                Text(
                  'Выберите, насколько строго вы будете следовать программе',
                  style: _T.caption,
                ),
                const SizedBox(height: 20),
                _buildDifficultyOption(
                  '🟢',
                  'Гибкий',
                  'Можно пропускать без штрафов',
                  selectedDifficulty == ProgramDifficulty.flexible,
                      () => setSheetState(
                        () => selectedDifficulty =
                        ProgramDifficulty.flexible,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDifficultyOption(
                  '🟡',
                  'Стандарт',
                  'Пропуск сбрасывает серию',
                  selectedDifficulty == ProgramDifficulty.standard,
                      () => setSheetState(
                        () => selectedDifficulty =
                        ProgramDifficulty.standard,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDifficultyOption(
                  '🔴',
                  'Хардкор',
                  'Пропуск = сброс недели',
                  selectedDifficulty == ProgramDifficulty.hardcore,
                      () => setSheetState(
                        () => selectedDifficulty =
                        ProgramDifficulty.hardcore,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _Zal.ink,
                            side: BorderSide.none,
                            backgroundColor: _Zal.paper,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Отмена'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(ctx);

                            try {
                              await provider.startProgramSession(
                                program.id,
                                difficulty: selectedDifficulty,
                              );

                              if (context.mounted) {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ChangeNotifierProvider.value(
                                          value: provider,
                                          child: ActiveProgramScreen(
                                            program: program,
                                            isDark: true,
                                          ),
                                        ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(e.toString()),
                                    backgroundColor: _Zal.rose,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: _Zal.forest,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('НАЧАТЬ'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyOption(
      String emoji,
      String title,
      String desc,
      bool isSelected,
      VoidCallback onTap,
      ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? _Zal.limeDark.withOpacity(0.12)
              : _Zal.paper,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: _T.headline.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: _T.caption,
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: _Zal.limeDark,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // OVERVIEW VIEW
  // ═════════════════════════════════════════════════════════════════

  Widget _buildOverviewView(
      WorkoutProgram program,
      ProgramSession? activeSession,
      ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount:
              program.type == ProgramType.monthly ? 7 : 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.9,
            ),
            itemCount: program.days.length,
            itemBuilder: (context, index) {
              final day = program.days[index];

              final isCurrentDay = activeSession != null &&
                  activeSession.currentDayIndex == index;

              return _buildOverviewDayCard(
                day,
                index,
                isCurrentDay,
              );
            },
          ),
          const SizedBox(height: 24),
          _buildOverviewSummary(program),
        ],
      ),
    );
  }

  Widget _buildOverviewDayCard(
      WorkoutDay day,
      int index,
      bool isCurrentDay,
      ) {
    final dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final today = DateTime.now().weekday - 1;

    final isToday = index == today &&
        widget.program.type == ProgramType.weekly;

    final label = widget.program.type == ProgramType.weekly
        ? dayNames[index % 7]
        : '${index + 1}';

    final Color accent = isCurrentDay
        ? _Zal.limeDark
        : (day.isRestDay
        ? _Zal.blue
        : (isToday ? _Zal.peach : _Zal.muted));

    final hasExercises = day.exercises.isNotEmpty;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDayIndex = index;
          _tabController.animateTo(0);
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: isCurrentDay
              ? _Zal.limeDark.withOpacity(0.12)
              : _Zal.paper,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isCurrentDay)
              const Text(
                '🔥',
                style: TextStyle(fontSize: 10),
              ),
            Text(
              label,
              style: _T.number.copyWith(
                fontSize: 12,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            if (day.isRestDay)
              Icon(
                Icons.bedtime_rounded,
                size: 18,
                color: accent,
              )
            else if (!hasExercises)
              Text(
                '—',
                style: _T.number.copyWith(
                  fontSize: 16,
                  color: _Zal.muted,
                ),
              )
            else
              Column(
                children: [
                  Text(
                    '${day.exercises.length}',
                    style: _T.number.copyWith(
                      fontSize: 20,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'УПР',
                    style: _T.overline.copyWith(
                      fontSize: 8,
                      color: _Zal.muted,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // OVERVIEW SUMMARY
  // ═════════════════════════════════════════════════════════════════

  Widget _buildOverviewSummary(WorkoutProgram program) {
    int totalExercises = 0;
    int totalSets = 0;
    int restDays = 0;

    for (final day in program.days) {
      if (day.isRestDay) {
        restDays++;
      } else {
        totalExercises += day.exercises.length;

        for (final ex in day.exercises) {
          totalSets += ex.sets.length;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          _buildSummaryItem(
            '📅',
            '${program.days.length}',
            'ДНЕЙ',
          ),
          _summaryDivider(),
          _buildSummaryItem(
            '💪',
            '$totalExercises',
            'УПР',
          ),
          _summaryDivider(),
          _buildSummaryItem(
            '🔄',
            '$totalSets',
            'ПОДХ',
          ),
          _summaryDivider(),
          _buildSummaryItem(
            '😴',
            '$restDays',
            'ОТДЫХ',
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() {
    return const SizedBox(width: 4);
  }

  Widget _buildSummaryItem(
      String emoji,
      String value,
      String label,
      ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            emoji,
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: _T.number.copyWith(
              fontSize: 20,
              color: _Zal.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: _T.overline.copyWith(
              fontSize: 8,
              color: _Zal.muted,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EMPTY PROGRAM
  // ═════════════════════════════════════════════════════════════════

  Widget _buildEmptyProgram() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: _Zal.paper,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              size: 42,
              color: _Zal.muted,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Программа пуста',
            style: _T.title2,
          ),
          const SizedBox(height: 6),
          Text(
            'Добавьте упражнения через редактирование',
            style: _T.caption,
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // ACTIONS
  // ═════════════════════════════════════════════════════════════════

  void _startWorkout(WorkoutDay day) {
    final provider = context.read<FitnessProvider>();

    HapticFeedback.mediumImpact();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider.value(
          value: provider,
          child: WorkoutExecutionScreen(day: day),
        ),
      ),
    );
  }

  void _confirmDelete(
      WorkoutProgram program,
      FitnessProvider provider,
      ) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: Container(
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  children: [
                    Text(
                      'Удалить программу?',
                      textAlign: TextAlign.center,
                      style: _T.title2.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '«${program.name}» будет удалена безвозвратно',
                      textAlign: TextAlign.center,
                      style: _T.caption,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          foregroundColor: _Zal.muted,
                        ),
                        child: Text(
                          'Отмена',
                          style: _T.headline.copyWith(
                            color: _Zal.muted,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          HapticFeedback.mediumImpact();

                          await provider.deleteProgram(program.id);

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }

                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: _Zal.rose,
                        ),
                        child: Text(
                          'Удалить',
                          style: _T.headline.copyWith(
                            color: _Zal.rose,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

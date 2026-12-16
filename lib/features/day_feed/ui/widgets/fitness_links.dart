// features/day_feed/ui/widgets/fitness_links.dart
//
// ПЕРЕХОДЫ ИЗ ЛЕНТЫ ДНЯ В ФИТНЕС-МОДУЛЬ
// Реальные сигнатуры экранов:
//   ExerciseDetailScreen({required Exercise exercise, bool isDark = true})
//   ActiveProgramScreen({required WorkoutProgram program, required bool isDark})
// Оба экрана лежат в features/fitness/database/ui/screens/ и требуют
// FitnessProvider над собой — провайдер пробрасывается через .value.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../fitness/database/ui/screens/active_program_screen.dart';
import '../../../fitness/database/ui/screens/exercise_detail_screen.dart';
import '../../../fitness/models/enums.dart';
import '../../../fitness/models/fitness_models.dart';
import '../../../fitness/providers/fitness_provider.dart';

FitnessProvider? _fitnessOf(BuildContext host) {
  try {
    return host.read<FitnessProvider>();
  } catch (_) {
    return null;
  }
}

Widget _withFitness(FitnessProvider provider, Widget child) {
  return ChangeNotifierProvider<FitnessProvider>.value(
    value: provider,
    child: child,
  );
}

void _toast(BuildContext host, String text) {
  final messenger = ScaffoldMessenger.maybeOf(host);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          text,
          style: GoogleFonts.inter(
            color: const Color(0xFF202720),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFFFFFFFF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E6DE)),
        ),
      ),
    );
}

/// Тап по упражнению → подробности упражнения.
void openExerciseDetail(BuildContext host, String exerciseId) {
  if (!host.mounted || exerciseId.isEmpty) return;
  final provider = _fitnessOf(host);
  if (provider == null) return;

  final exercise = provider.exercises.where((e) => e.id == exerciseId).firstOrNull;
  if (exercise == null) {
    _toast(host, 'Упражнение не найдено в базе');
    return;
  }
  final target = exercise;

  HapticFeedback.selectionClick();
  Navigator.of(host).push(
    MaterialPageRoute(
      builder: (_) => _withFitness(
        provider,
        ExerciseDetailScreen(exercise: target, isDark: true),
      ),
    ),
  );
}

/// Тап по обложке программы → активная программа.
void openActiveProgram(BuildContext host, {String? programId}) {
  if (!host.mounted) return;
  final provider = _fitnessOf(host);
  if (provider == null) return;

  final session = provider.activeSession;
  var pid = (programId != null && programId.isNotEmpty) ? programId : session?.programId;
  if (pid == null || pid.isEmpty) {
    _toast(host, 'Нет активной программы');
    return;
  }

  final found = provider.programs.where((p) => p.id == pid).firstOrNull;
  if (found == null) {
    _toast(host, 'Программа не найдена');
    return;
  }
  final program = found;

  // ActiveProgramScreen закрывается сам, если по программе нет прохождения.
  final hasSession = provider.sessions.any(
        (s) =>
    s.programId == program.id &&
        (s.status == ProgramSessionStatus.active ||
            s.status == ProgramSessionStatus.paused ||
            s.status == ProgramSessionStatus.completed),
  );
  if (!hasSession) {
    _toast(host, '«${program.name}» ещё не запущена — начни прохождение');
    return;
  }

  HapticFeedback.selectionClick();
  Navigator.of(host).push(
    MaterialPageRoute(
      builder: (_) => _withFitness(
        provider,
        ActiveProgramScreen(program: program, isDark: true),
      ),
    ),
  );
}
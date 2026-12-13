// features/onboarding/onboarding_flow.dart
// Оркестратор онбординга: страницы шагов, переходы по контроллеру,
// коммит с контекстными разрешениями, мостик к билдерам программ.
// Свайпы отключены: навигация только через кнопки (валидация шагов).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:zal_life/features/onboarding/steps/eight_step.dart';

import '../day_feed/services/day_alarm_service.dart';
import '../fitness/database/ui/screens/program_builder_screen.dart';
import '../fitness/providers/fitness_provider.dart';
import '../nutrition/providers/nutrition_provider.dart';
import '../nutrition/ui/screens/plan_builder_screen.dart';
import 'models/onboarding_draft.dart';
import 'onboarding_controller.dart';
import 'services/onboarding_commit.dart';
import 'steps/anchors_step.dart';
import 'steps/avatar_step.dart';
import 'steps/body_basics_step.dart';
import 'steps/commute_step.dart';
import 'steps/goal_step.dart';

import 'steps/name_step.dart';
import 'steps/notifications_step.dart';
import 'steps/preview_step.dart';
import 'steps/schedule_step.dart';
import 'steps/sleep_step.dart';
import 'steps/weight_step.dart';
import 'steps/welcome_step.dart';
import 'steps/work_profile_step.dart';

class OnboardingFlow extends StatefulWidget {
  /// Edit-режим: черновик предзаполнен из текущих данных приложения.
  final OnboardingDraft? initialDraft;

  /// Первый запуск: вызывается после успешного коммита и «В ПРИЛОЖЕНИЕ».
  final VoidCallback? onFinished;

  const OnboardingFlow({
    super.key,
    this.initialDraft,
    this.onFinished,
  });

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late final OnboardingController _controller;
  late final PageController _page;

  @override
  void initState() {
    super.initState();
    _controller = OnboardingController(initial: widget.initialDraft);
    _page = PageController(
      initialPage: (widget.initialDraft?.stepIndex ?? 0)
          .clamp(0, kOnboardingSteps.length - 1),
    );
    _controller.addListener(_syncPage);
    // Восстановление черновика после смерти приложения.
    _controller.init().then((_) {
      if (!mounted || !_page.hasClients) return;
      final target = _controller.stepIndex;
      if ((_page.page ?? 0).round() != target) {
        _page.jumpToPage(target);
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_syncPage);
    _page.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _syncPage() {
    if (!_page.hasClients) return;
    final target = _controller.stepIndex;
    final current = (_page.page ?? 0).round();
    if (current == target) return;
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || (current - target).abs() > 1) {
      _page.jumpToPage(target);
    } else {
      _page.animateToPage(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ── СИСТЕМНАЯ КНОПКА «НАЗАД» ──
  void _handleSystemBack() {
    if (_controller.isFirst) {
      if (_controller.isEditMode) {
        Navigator.of(context).pop();
      } else {
        _exitConfirm();
      }
      return;
    }
    _controller.back();
  }

  Future<void> _exitConfirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          'Выйти из настройки?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF202720),
          ),
        ),
        content: Text(
          'Черновик сохранится — сможешь вернуться к настройке '
              'в любой момент из настроек приложения.',
          style: TextStyle(
            fontSize: 12.5,
            height: 1.5,
            color: const Color(0xFF858D83),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Остаться',
              style: TextStyle(
                color: const Color(0xFF858D83),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Выйти',
              style: TextStyle(
                color: const Color(0xFFD77D82),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _controller.saveNow();
      SystemNavigator.pop();
    }
  }

  // ── КОММИТ: разрешения контекстно, затем запись всего черновика ──
  Future<bool> _commit() async {
    final d = _controller.draft;
    if (d.alarmEnabled || d.bedtimeReminderEnabled) {
      try {
        await Permission.notification.request();
      } catch (_) {}
      if (d.alarmEnabled) {
        try {
          await DayAlarmService.instance.ensureExactPermission();
        } catch (_) {}
      }
    }
    final ok = await OnboardingCommit.commit(context, d);
    if (ok && !_controller.isEditMode) {
      await _controller.clearDraft();
    }
    return ok;
  }

  void _finish() {
    HapticFeedback.lightImpact();
    if (_controller.isEditMode) {
      Navigator.of(context).pop(true);
    } else {
      widget.onFinished?.call();
    }
  }

  // ── МОСТИК К ПРОГРАММАМ ──
  // Если конструкторы экранов требуют параметры — поправь только эти два места.
  void _openNutrition() {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<NutritionProvider>(),
          child: const PlanBuilderScreen(),
        ),
      ),
    );
  }

  void _openFitness() {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<FitnessProvider>(),
          child: const ProgramBuilderScreen(),
        ),
      ),
    );
  }

  // ── ФИКС РЕАКТИВНОСТИ ШАГОВ ──
  // ListenableBuilder внутри OnboardingScaffold перерисовывает только
  // «хромию» (прогресс, заголовок, CTA). Контент шага приходит снаружи
  // как готовый widget.child — тот же самый инстанс, поэтому Flutter
  // пропускает его subtree при ребилде скаффолда. Из-за этого выбор
  // пола/возраста/профессии сохранялся в черновик, но не подсвечивался.
  // Оборачиваем КАЖДЫЙ шаг здесь: при любом notifyListeners() степ
  // пересобирается целиком и читает свежие значения controller.draft.
  Widget _buildStep(int index) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => _buildStepBody(index),
    );
  }

  Widget _buildStepBody(int index) {
    switch (kOnboardingSteps[index].id) {
      case 'welcome':
        return WelcomeStep(controller: _controller);
      case 'name':
        return NameStep(controller: _controller);
      case 'avatar':
        return AvatarStep(controller: _controller);
      case 'body':
        return BodyBasicsStep(controller: _controller);
      case 'height':
        return HeightStep(controller: _controller);
      case 'weight':
        return WeightStep(controller: _controller);
      case 'goal':
        return GoalStep(controller: _controller);
      case 'workProfile':
        return WorkProfileStep(controller: _controller);
      case 'schedule':
        return ScheduleStep(controller: _controller);
      case 'commute':
        return CommuteStep(controller: _controller);
      case 'sleep':
        return SleepStep(controller: _controller);
      case 'anchors':
        return AnchorsStep(controller: _controller);
      case 'notifications':
        return NotificationsStep(controller: _controller);
      case 'preview':
        return PreviewStep(
          controller: _controller,
          onCommit: _commit,
          onOpenNutrition: _openNutrition,
          onOpenFitness: _openFitness,
          onDone: _finish,
        );
      default:
        return WelcomeStep(controller: _controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: PageView(
        controller: _page,
        physics: const NeverScrollableScrollPhysics(),
        children: List.generate(
          kOnboardingSteps.length,
          _buildStep,
        ),
      ),
    );
  }
}
// features/onboarding/onboarding_controller.dart
// Контроллер онбординга: черновик, шаги/главы, валидация, автосохранение.
// Не знает о провайдерах — коммит делает services/onboarding_commit.dart.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/onboarding_draft.dart';

enum OnboardingChapter { welcome, you, work, rhythm, finish }

extension OnboardingChapterMeta on OnboardingChapter {
  String get label {
    switch (this) {
    case OnboardingChapter.welcome:
    return 'START';
    case OnboardingChapter.you:
    return 'ТЫ';
    case OnboardingChapter.work:
    return 'РАБОТА';
    case OnboardingChapter.rhythm:
    return 'РИТМ';
      case OnboardingChapter.finish:
        return 'ФИНАЛ';
    }
  }
}

class OnboardingStepMeta {
  final String id;
  final OnboardingChapter chapter;
  final String title;
  final String subtitle;
  final bool skippable;

  const OnboardingStepMeta({
    required this.id,
    required this.chapter,
    required this.title,
    required this.subtitle,
    this.skippable = false,
  });
}

const kOnboardingSteps = <OnboardingStepMeta>[
  OnboardingStepMeta(
    id: 'welcome',
    chapter: OnboardingChapter.welcome,
    title: '',
    subtitle: '',
  ),
  OnboardingStepMeta(
    id: 'name',
    chapter: OnboardingChapter.you,
    title: 'Как тебя зовут?',
    subtitle: 'Имя появится на главном экране',
  ),
  OnboardingStepMeta(
    id: 'avatar',
    chapter: OnboardingChapter.you,
    title: 'Твоё лицо или символ',
    subtitle: 'Фото или эмодзи — как нравится',
    skippable: true,
  ),
  OnboardingStepMeta(
    id: 'body',
    chapter: OnboardingChapter.you,
    title: 'Пара деталей',
    subtitle: 'Пол и возраст уточнят расчёт калорий',
    skippable: true,
  ),
  OnboardingStepMeta(
    id: 'height',
    chapter: OnboardingChapter.you,
    title: 'Укажи свой рост',
    subtitle: 'Листай линейку или жми ±',
  ),
  OnboardingStepMeta(
    id: 'weight',
    chapter: OnboardingChapter.you,
    title: 'Сколько ты весишь?',
    subtitle: 'Линейка с точностью до 0.1 кг',
  ),
  OnboardingStepMeta(
    id: 'goal',
    chapter: OnboardingChapter.you,
    title: 'К чему идём?',
    subtitle: 'Цель определит норму калорий',
  ),
  OnboardingStepMeta(
    id: 'workProfile',
    chapter: OnboardingChapter.work,
    title: 'Кем ты работаешь?',
    subtitle: 'Нагрузка влияет на батарею дня',
  ),
  OnboardingStepMeta(
    id: 'schedule',
    chapter: OnboardingChapter.work,
    title: 'Твой график',
    subtitle: 'Рабочие дни и часы',
  ),
  OnboardingStepMeta(
    id: 'commute',
    chapter: OnboardingChapter.work,
    title: 'Дорога',
    subtitle: 'Этапы пути туда и обратно',
    skippable: true,
  ),
  OnboardingStepMeta(
    id: 'sleep',
    chapter: OnboardingChapter.rhythm,
    title: 'Ритм сна',
    subtitle: 'Подъём, отбой и цель сна',
  ),
  OnboardingStepMeta(
    id: 'anchors',
    chapter: OnboardingChapter.rhythm,
    title: 'Часы дня',
    subtitle: 'Когда есть и тренироваться',
  ),
  OnboardingStepMeta(
    id: 'notifications',
    chapter: OnboardingChapter.rhythm,
    title: 'Напоминания',
    subtitle: 'Будильник и умный отбой',
    skippable: true,
  ),
  OnboardingStepMeta(
    id: 'preview',
    chapter: OnboardingChapter.finish,
    title: 'Твой день готов',
    subtitle: 'Проверь превью и собери день',
  ),
];

class OnboardingController extends ChangeNotifier {
  static const storageKey = 'onboarding_draft_v1';
  static const _saveDebounce = Duration(milliseconds: 400);

  OnboardingController({OnboardingDraft? initial})
      : _draft = initial ?? OnboardingDraft(),
        _editMode = initial != null;

  OnboardingDraft _draft;
  final bool _editMode;
  Timer? _saveTimer;
  SharedPreferences? _prefs;

  OnboardingDraft get draft => _draft;
  bool get isEditMode => _editMode;

  int get stepIndex =>
      _draft.stepIndex.clamp(0, kOnboardingSteps.length - 1);
  OnboardingStepMeta get step => kOnboardingSteps[stepIndex];
  OnboardingChapter get chapter => step.chapter;
  int get chapterIndex => OnboardingChapter.values.indexOf(chapter);
  int get chaptersCount => OnboardingChapter.values.length;
  bool get isFirst => stepIndex == 0;
  bool get isLast => stepIndex == kOnboardingSteps.length - 1;

  int get chapterFirstIndex {
    var i = stepIndex;
    while (i > 0 && kOnboardingSteps[i - 1].chapter == chapter) {
      i--;
    }
    return i;
  }

  int get chapterLastIndex {
    var i = stepIndex;
    while (i + 1 < kOnboardingSteps.length &&
        kOnboardingSteps[i + 1].chapter == chapter) {
      i++;
    }
    return i;
  }

  /// 0..1 внутри текущей главы — для сегментированного прогресса.
  double get chapterProgress {
    final span = chapterLastIndex - chapterFirstIndex;
    if (span <= 0) return 1;
    return ((stepIndex - chapterFirstIndex) / span).clamp(0.0, 1.0);
  }

  bool get canNext {
    switch (step.id) {
      case 'name':
        return _draft.hasName;
      default:
        return true;
    }
  }

  bool get canCommit => _draft.hasName;

  /// Восстановление черновика после смерти приложения.
  /// В edit-режиме не вызывается: черновик пришёл готовым.
  Future<void> init() async {
    if (_editMode) {
      notifyListeners();
      return;
    }
    final p = _prefs ??= await SharedPreferences.getInstance();
    final raw = p.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _draft = OnboardingDraft.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  /// Единственная точка мутации: правим черновик → UI → автосейв.
  void update(void Function(OnboardingDraft d) mutate) {
    mutate(_draft);
    notifyListeners();
    _scheduleSave();
  }

  void next({bool force = false}) {
    if (isLast) return;
    if (!force && !canNext) return;
    _draft.stepIndex = stepIndex + 1;
    notifyListeners();
    _scheduleSave();
  }

  void back() {
    if (isFirst) return;
    _draft.stepIndex = stepIndex - 1;
    notifyListeners();
    _scheduleSave();
  }

  void goTo(int index) {
    _draft.stepIndex = index.clamp(0, kOnboardingSteps.length - 1);
    notifyListeners();
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDebounce, saveNow);
  }

  Future<void> saveNow() async {
    _saveTimer?.cancel();
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.setString(storageKey, jsonEncode(_draft.toJson()));
  }

  /// После успешного коммита черновик больше не нужен.
  Future<void> clearDraft() async {
    _saveTimer?.cancel();
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.remove(storageKey);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
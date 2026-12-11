// features/onboarding/services/onboarding_commit.dart
// Коммит черновика онбординга во все системы приложения + prefill для edit-режима.
// Адаптеры написаны под реальный API твоих провайдеров (nutrition/fitness/pedometer).
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/models/day_template.dart';
import '../../day_feed/models/work_profile.dart';
import '../../day_feed/providers/day_feed_provider.dart';
import '../../day_feed/services/day_alarm_service.dart';
import '../../day_feed/services/day_settings.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../../fitness/providers/pedometer_provider.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../models/onboarding_draft.dart';

class OnboardingCommit {
  static const doneKey = 'onboarding_done_v1';
  static const _uuid = Uuid();

  static Future<bool> isDone() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(doneKey) ?? false;
  }

  // ════════════════════════════════════════════════════════
  // КОММИТ
  // ════════════════════════════════════════════════════════
  static Future<bool> commit(BuildContext context, OnboardingDraft d) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1) Профиль: имя / эмодзи / фото (ключи те же, что читает home).
      await prefs.setString('profile_name', d.name.trim());
      await prefs.setString('avatar_emoji', d.emoji);
      if (d.avatarPath != null && d.avatarPath!.isNotEmpty) {
        await prefs.setString('avatar_image_path', d.avatarPath!);
      } else {
        await prefs.remove('avatar_image_path');
      }

      final feed = context.read<DayFeedProvider>();
      NutritionProvider? nutrition;
      FitnessProvider? fitness;
      PedometerProvider? pedo;
      try {
        nutrition = context.read<NutritionProvider>();
      } catch (_) {}
      try {
        fitness = context.read<FitnessProvider>();
      } catch (_) {}
      try {
        pedo = context.read<PedometerProvider>();
      } catch (_) {}

      // 2) Тело → питание + зеркала веса.
      if (nutrition != null) await _applyBody(nutrition, d);
      if (fitness != null) await _mirrorWeight(fitness, d.weightKg);
      if (pedo != null) await _mirrorPedoWeight(pedo, d.weightKg);

      // 3) Время → DaySettings (единый источник).
      final settings = DaySettings.instance;
      await settings.load();
      for (final e in d.mealAnchors.entries) {
        await settings.setAnchor(e.key, e.value);
      }
      await settings.setWorkoutAnchor(d.workoutAnchorMin);

      // 4) Профиль работы.
      final preset =
          kWorkPresets.where((p) => p.id == d.workPresetId).firstOrNull;
      await feed.saveWorkProfile(WorkProfile(
        id: 'active',
        presetId: d.workPresetId,
        name: preset?.name ?? 'Работа',
        met: d.workMet,
      ));

      // 5) План сегодняшнего дня.
      await feed.setWakePlanned(d.wakeMin);
      await feed.setSleepPlanned(d.sleepMin);
      await feed.setSleepGoal(d.sleepGoalMin);

      // 6) Шаблоны: обновляем сидовые id — без дублей.
      final workTpl = _buildTemplate(d, workday: true);
      final weekendTpl = _buildTemplate(d, workday: false);
      for (final t in [workTpl, weekendTpl]) {
        if (feed.templates.any((x) => x.id == t.id)) {
          await feed.updateTemplate(t);
        } else {
          await feed.addTemplate(t);
        }
      }

      // 7) Неделя: свой график — по дням, иначе — штатно.
      final monday = feed.selectedDate
          .subtract(Duration(days: feed.selectedDate.weekday - 1));
      if (d.useCustomSchedule) {
        for (var i = 0; i < 7; i++) {
          final date = monday.add(Duration(days: i));
          final tpl =
          d.workdays.contains(date.weekday) ? workTpl : weekendTpl;
          await feed.applyTemplate(tpl, date);
        }
      } else {
        await feed.applyWorkSchedule(
            d.schedule, workTpl, weekendTpl, monday);
      }

      // 8) Будильник и умный отбой.
      try {
        final service = DayAlarmService.instance;
        await service.init();
        await service.loadDay(dayKeyOf(DateTime.now()));
        await service.setWakeAlarm(
          timeMin: d.wakeMin,
          weekdays: d.alarmWeekdays,
          enabled: d.alarmEnabled,
        );
        final bed = (d.wakeMin + 1440 - d.sleepGoalMin).clamp(0, 1795);
        await service.setBedtime(
          timeMin: bed,
          enabled: d.bedtimeReminderEnabled,
        );
      } catch (e) {
        debugPrint('⚠️ onboarding alarms: $e');
      }

      // 9) Капсула времени → первая заметка дня.
      if (d.capsuleText.trim().isNotEmpty) {
        await feed.addNote(
          text: d.capsuleText.trim(),
          timeMin: feed.nowMinutes,
        );
      }

      // 10) Флаг пройденного онбординга.
      await prefs.setBool(doneKey, true);
      return true;
    } catch (e, st) {
      debugPrint('⚠️ onboarding commit failed: $e\n$st');
      return false;
    }
  }

  // ════════════════════════════════════════════════════════
  // АДАПТЕРЫ ТЕЛА — под реальный API твоих провайдеров
  // ════════════════════════════════════════════════════════
  static Future<void> _applyBody(
      NutritionProvider np,
      OnboardingDraft d,
      ) async {
    try {
      // Маппинг цели онбординга → GoalType
      GoalType goalType;
      switch (d.goal) {
        case OnboardingGoal.cut:
          goalType = GoalType.lose;
          break;
        case OnboardingGoal.maintain:
          goalType = GoalType.maintain;
          break;
        case OnboardingGoal.bulk:
          goalType = GoalType.gain;
          break;
      }

      // Маппинг тренировок + MET → ActivityLevel
      ActivityLevel activityLevel;
      final combo = d.workoutsPerWeek + (d.workMet - 1.5) * 4;
      if (combo < 1.5) {
        activityLevel = ActivityLevel.sedentary;
      } else if (combo < 3) {
        activityLevel = ActivityLevel.light;
      } else if (combo < 5) {
        activityLevel = ActivityLevel.moderate;
      } else if (combo < 7) {
        activityLevel = ActivityLevel.active;
      } else {
        activityLevel = ActivityLevel.veryActive;
      }

      // Цель скорости — moderate по умолчанию (пользователь не выбирал).
      const goalPace = GoalPace.moderate;

      final profile = UserProfile(
        id: np.userProfile?.id ?? 'profile_1',
        createdAt: np.userProfile?.createdAt,
        gender: d.gender == OnboardingGender.female
            ? Gender.female
            : Gender.male,
        age: d.age ?? 30,
        weight: d.weightKg,
        height: d.heightCm,
        activityLevel: activityLevel,
        goalType: goalType,
        goalPace: goalPace,
        targetWeight: null,
        targetDays: null,
        stepsPerDay: 10000,
        workoutsPerWeek: d.workoutsPerWeek,
        bodyFatPercentage: 0,
      );

      await np.saveUserProfile(profile);
      // saveUserProfile сам вызовет updateGoals с вычисленными
      // targetCalories / recommendedProtein / Fat / Carbs / Water.
    } catch (e) {
      debugPrint('⚠️ onboarding profile: $e');
    }
  }

  static Future<void> _mirrorWeight(
      FitnessProvider fp,
      double kg,
      ) async {
    // addBodyWeight добавляет запись в историю и обновляет currentWeight.
    try {
      await fp.addBodyWeight(kg);
    } catch (e) {
      debugPrint('⚠️ onboarding fitness weight: $e');
    }
  }

  static Future<void> _mirrorPedoWeight(
      PedometerProvider pp,
      double kg,
      ) async {
    // setCalibration(h, w) — единый сеттер роста и веса в шагомере.
    try {
      pp.setCalibration(pp.heightCm, kg);
    } catch (e) {
      debugPrint('⚠️ onboarding pedometer weight: $e');
    }
  }

  // ════════════════════════════════════════════════════════
  // ШАБЛОНЫ: только структура (еда и тренировки — из программ)
  // ════════════════════════════════════════════════════════
  static DaySegment _seg(
      SegmentType type,
      String title,
      int start,
      int end, {
        double? met,
        Map<String, dynamic>? extra,
      }) =>
      DaySegment(
        id: _uuid.v4(),
        dayKey: 'template',
        type: type,
        source: SegmentSource.manual,
        status: SegmentStatus.planned,
        title: title,
        plannedStartMin: start,
        plannedEndMin: end,
        met: met,
        extra: extra ?? const {},
      );

  static DayTemplate _buildTemplate(
      OnboardingDraft d, {
        required bool workday,
      }) {
    final segs = <DaySegment>[];
    if (workday) {
      final there = d.commuteThereMinutes;
      if (there > 0) {
        segs.add(_seg(
          SegmentType.commute,
          'Дорога на работу',
          d.workStartMin - there,
          d.workStartMin,
          extra: {
            'legs': d.commuteThere.map((l) => l.toSegmentLeg()).toList(),
          },
        ));
      }
      segs.add(_seg(
        SegmentType.work,
        'Работа',
        d.workStartMin,
        d.workEndMin,
        met: d.workMet,
      ));
      final back = d.commuteBackMinutes;
      if (back > 0) {
        segs.add(_seg(
          SegmentType.commute,
          'Дорога домой',
          d.workEndMin,
          d.workEndMin + back,
          extra: {
            'legs':
            d.effectiveCommuteBack.map((l) => l.toSegmentLeg()).toList(),
          },
        ));
      }
    }
    return DayTemplate(
      id: workday ? 'tpl_workday' : 'tpl_weekend',
      name: workday ? 'Рабочий день' : 'Выходной',
      emoji: workday ? '💼' : '🌴',
      accentColor: workday
          ? const Color(0xFFFFB17A)
          : const Color(0xFF8CD9B4),
      wakePlannedMin:
      workday ? d.wakeMin : (d.wakeMin + 60).clamp(0, 1795),
      sleepPlannedMin:
      workday ? d.sleepMin : (d.sleepMin + 30).clamp(0, 1795),
      sleepGoalMin: d.sleepGoalMin,
      segments: segs,
      isWorkday: workday,
    );
  }

  // ════════════════════════════════════════════════════════
  // PREFILL ДЛЯ EDIT-РЕЖИМА
  // ════════════════════════════════════════════════════════
  static Future<OnboardingDraft> draftFromCurrent(
      BuildContext context,
      ) async {
    final d = OnboardingDraft();
    final prefs = await SharedPreferences.getInstance();
    d.name = prefs.getString('profile_name') ?? '';
    d.emoji = prefs.getString('avatar_emoji') ?? '💪';
    d.avatarPath = prefs.getString('avatar_image_path');

    final feed = context.read<DayFeedProvider>();
    NutritionProvider? nutrition;
    try {
      nutrition = context.read<NutritionProvider>();
    } catch (_) {}
    if (nutrition != null) {
      try {
        final p = nutrition.userProfile;
        if (p != null) {
          try {
            final w = p.weight;
            if (w is num && w > 0) d.weightKg = w.toDouble();
          } catch (_) {}
          try {
            final h = p.height;
            if (h is num && h > 0) d.heightCm = h.toDouble();
          } catch (_) {}
          try {
            final a = p.age;
            if (a is num && a > 0) d.age = a.toInt();
          } catch (_) {}
          try {
            final g = p.gender.toString().toLowerCase();
            if (g.contains('female')) {
              d.gender = OnboardingGender.female;
            } else if (g.contains('male')) {
              d.gender = OnboardingGender.male;
            }
          } catch (_) {}
        }
      } catch (_) {}
    }

    final settings = DaySettings.instance;
    await settings.load();
    for (final m in MealType.values) {
      d.mealAnchors[m] = settings.anchorFor(m);
    }
    d.workoutAnchorMin = settings.workoutAnchor;

    final plan = feed.plan;
    if (plan != null) {
      d.wakeMin = plan.wakePlannedMin ?? d.wakeMin;
      d.sleepMin = plan.sleepPlannedMin ?? d.sleepMin;
      d.sleepGoalMin = plan.sleepGoalMin ?? d.sleepGoalMin;
    }

    final wp = feed.workProfile;
    if (wp != null) {
      d.workPresetId = wp.presetId;
      d.workMet = wp.met;
    }

    // Часы работы и дорога — из рабочего шаблона.
    final tpl =
        feed.templates.where((t) => t.id == 'tpl_workday').firstOrNull;
    if (tpl != null) {
      for (final s in tpl.segments) {
        if (s.type == SegmentType.work &&
            s.plannedStartMin != null &&
            s.plannedEndMin != null) {
          d.workStartMin = s.plannedStartMin!;
          d.workEndMin = s.plannedEndMin!;
        }
        if (s.type == SegmentType.commute &&
            s.plannedStartMin != null &&
            s.plannedEndMin != null) {
          final legs = <CommuteLegDraft>[];
          final raw = s.extra['legs'];
          if (raw is List) {
            for (final l in raw.whereType<Map<String, dynamic>>()) {
              legs.add(CommuteLegDraft.fromJson(l));
            }
          }
          if (legs.isEmpty) {
            legs.add(CommuteLegDraft(
              minutes: s.plannedEndMin! - s.plannedStartMin!,
            ));
          }
          if (s.plannedStartMin! <= d.workStartMin) {
            d.commuteThere = legs;
          } else {
            d.commuteBack = legs;
          }
        }
      }
      d.mirrorCommute = false;
      if (d.commuteThere.isNotEmpty &&
          d.commuteBackMinutes == d.commuteThereMinutes) {
        d.mirrorCommute = true;
        d.commuteBack = [];
      }
    }

    try {
      final service = DayAlarmService.instance;
      await service.init();
      await service.loadDay(dayKeyOf(DateTime.now()));
      final wake = service.wakeAlarm;
      if (wake != null) {
        d.alarmEnabled = wake.enabled;
        d.alarmWeekdays = List<int>.from(wake.weekdays);
      }
      d.bedtimeReminderEnabled = service.bedtime?.enabled ?? false;
    } catch (_) {}

    d.stepIndex = 0;
    return d;
  }
}
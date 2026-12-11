// Шаблоны дней для быстрого планирования недели.
import 'dart:convert';
import 'package:flutter/material.dart';

import 'day_feed_models.dart';

class DayTemplate {
  final String id;
  final String name;
  final String emoji;
  final Color accentColor;
  final int? wakePlannedMin; // плановый подъём
  final int? sleepPlannedMin; // плановый отбой
  final int sleepGoalMin; // цель сна
  final List<DaySegment> segments; // сегменты дня
  final bool isWorkday; // рабочий день?
  final String? workProfileId; // профиль работы
  final DateTime createdAt;
  final DateTime updatedAt;

  DayTemplate({
    required this.id,
    required this.name,
    this.emoji = '📅',
    Color? accentColor,
    this.wakePlannedMin,
    this.sleepPlannedMin,
    this.sleepGoalMin = 480,
    this.segments = const [],
    this.isWorkday = false,
    this.workProfileId,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : accentColor = accentColor ?? const Color(0xFF8CD9B4),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'accentColorValue': accentColor.value,
    'wakePlannedMin': wakePlannedMin,
    'sleepPlannedMin': sleepPlannedMin,
    'sleepGoalMin': sleepGoalMin,
    'segments': jsonEncode(segments.map((s) => s.toMap()).toList()),
    'isWorkday': isWorkday ? 1 : 0,
    'workProfileId': workProfileId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory DayTemplate.fromMap(Map<String, dynamic> m) => DayTemplate(
    id: m['id'] as String,
    name: m['name'] as String,
    emoji: (m['emoji'] as String?) ?? '📅',
    accentColor: Color((m['accentColorValue'] as num?)?.toInt() ?? 0xFF8CD9B4),
    wakePlannedMin: (m['wakePlannedMin'] as num?)?.toInt(),
    sleepPlannedMin: (m['sleepPlannedMin'] as num?)?.toInt(),
    sleepGoalMin: (m['sleepGoalMin'] as num?)?.toInt() ?? 480,
    segments: _decodeSegments(m['segments']),
    isWorkday: (m['isWorkday'] as int? ?? 0) == 1,
    workProfileId: m['workProfileId'] as String?,
    createdAt: DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(m['updatedAt'] ?? '') ?? DateTime.now(),
  );

  static List<DaySegment> _decodeSegments(dynamic raw) {
    try {
      final list = raw is String ? jsonDecode(raw) as List : raw as List? ?? [];
      return list
          .map((e) => DaySegment.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  DayTemplate copyWith({
    String? name,
    String? emoji,
    Color? accentColor,
    int? wakePlannedMin,
    int? sleepPlannedMin,
    int? sleepGoalMin,
    List<DaySegment>? segments,
    bool? isWorkday,
    String? workProfileId,
  }) =>
      DayTemplate(
        id: id,
        name: name ?? this.name,
        emoji: emoji ?? this.emoji,
        accentColor: accentColor ?? this.accentColor,
        wakePlannedMin: wakePlannedMin ?? this.wakePlannedMin,
        sleepPlannedMin: sleepPlannedMin ?? this.sleepPlannedMin,
        sleepGoalMin: sleepGoalMin ?? this.sleepGoalMin,
        segments: segments ?? this.segments,
        isWorkday: isWorkday ?? this.isWorkday,
        workProfileId: workProfileId ?? this.workProfileId,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

// ─── Графики работы ───
enum WorkSchedule {
  standard52('Стандарт 5/2', 'Пн-Пт работа, Сб-Вс выходной', [1, 2, 3, 4, 5]),
  shift22('Сменный 2/2', '2 рабочих, 2 выходных', [1, 2, 4, 5]),
  student('Студент', 'Учёба Пн-Пт', [1, 2, 3, 4, 5]),
  remote('Удалёнка', 'Гибкий график Пн-Пт', [1, 2, 3, 4, 5]),
  custom('Свой график', 'Настроить вручную', []);

  final String displayName;
  final String description;
  final List<int> workdays; // 1 = Пн, 7 = Вс
  const WorkSchedule(this.displayName, this.description, this.workdays);
}
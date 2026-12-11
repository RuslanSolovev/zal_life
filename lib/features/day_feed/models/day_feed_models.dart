// Соглашения:
// · время = минуты от полуночи (int). День = «от подъёма до отбоя»,
//   отбой после полуночи > 1440 (01:30 ночи = 1530);
// · дата дня = 'YYYY-MM-DD' с нулями (как _dateKey в шагомере).
import 'dart:convert';

String dayKeyOf(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int minutesOfDay(DateTime d) => d.hour * 60 + d.minute;

/// 1530 → «01:30». Метку «+1 день» рисует UI по значению >= 1440.
String formatDayMinutes(int min) {
  final m = min % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

// `break` — зарезервированное слово Dart, поэтому pause.
enum SegmentType {
  wake, meal, commute, work, pause, workout, leisure, chores, rest, sleep, custom;

  String get displayName {
    switch (this) {
      case SegmentType.wake: return 'Подъём';
      case SegmentType.meal: return 'Еда';
      case SegmentType.commute: return 'Дорога';
      case SegmentType.work: return 'Работа';
      case SegmentType.pause: return 'Перерыв';
      case SegmentType.workout: return 'Тренировка';
      case SegmentType.leisure: return 'Досуг';
      case SegmentType.chores: return 'Дела';
      case SegmentType.rest: return 'Отдых';
      case SegmentType.sleep: return 'Сон';
      case SegmentType.custom: return 'Своё';
    }
  }

  String get emoji {
    switch (this) {
      case SegmentType.wake: return '🌅';
      case SegmentType.meal: return '🍽️';
      case SegmentType.commute: return '🚌';
      case SegmentType.work: return '💼';
      case SegmentType.pause: return '☕';
      case SegmentType.workout: return '💪';
      case SegmentType.leisure: return '🎮';
      case SegmentType.chores: return '🧹';
      case SegmentType.rest: return '🛋️';
      case SegmentType.sleep: return '🌙';
      case SegmentType.custom: return '✏️';
    }
  }
}

enum SegmentSource { plan, manual, auto }
enum SegmentStatus { planned, done, skipped }

// Ссылка на запись другого провайдера — не копия, а id (один источник правды).
enum SegmentLink { mealEntry, planMeal, workoutLog, programDay }

enum CommuteMode {
  walk, bus, metro, train, car, bike, taxi, other;

  String get displayName {
    switch (this) {
      case CommuteMode.walk: return 'Пешком';
      case CommuteMode.bus: return 'Автобус';
      case CommuteMode.metro: return 'Метро';
      case CommuteMode.train: return 'Электричка';
      case CommuteMode.car: return 'Авто';
      case CommuteMode.bike: return 'Велосипед';
      case CommuteMode.taxi: return 'Такси';
      case CommuteMode.other: return 'Другое';
    }
  }

  String get emoji {
    switch (this) {
      case CommuteMode.walk: return '🚶';
      case CommuteMode.bus: return '🚌';
      case CommuteMode.metro: return '🚇';
      case CommuteMode.train: return '🚆';
      case CommuteMode.car: return '🚗';
      case CommuteMode.bike: return '🚴';
      case CommuteMode.taxi: return '🚕';
      case CommuteMode.other: return '🚏';
    }
  }
}

// ==================== ПЛАН ДНЯ ====================
class DayPlan {
  final String dayKey;
  final String? templateId;
  final int? wakePlannedMin;
  final int? wakeActualMin;
  final int? sleepPlannedMin;
  final int? sleepActualMin;
  final int sleepGoalMin; // цель сна, мин (для умного отбоя)
  final int? score;
  final String? summary;
  final DateTime createdAt;
  final DateTime updatedAt;

  DayPlan({
    required this.dayKey,
    this.templateId,
    this.wakePlannedMin,
    this.wakeActualMin,
    this.sleepPlannedMin,
    this.sleepActualMin,
    this.sleepGoalMin = 480,
    this.score,
    this.summary,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'dayKey': dayKey,
    'templateId': templateId,
    'wakePlannedMin': wakePlannedMin,
    'wakeActualMin': wakeActualMin,
    'sleepPlannedMin': sleepPlannedMin,
    'sleepActualMin': sleepActualMin,
    'sleepGoalMin': sleepGoalMin,
    'score': score,
    'summary': summary,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory DayPlan.fromMap(Map<String, dynamic> m) => DayPlan(
    dayKey: m['dayKey'] as String,
    templateId: m['templateId'] as String?,
    wakePlannedMin: (m['wakePlannedMin'] as num?)?.toInt(),
    wakeActualMin: (m['wakeActualMin'] as num?)?.toInt(),
    sleepPlannedMin: (m['sleepPlannedMin'] as num?)?.toInt(),
    sleepActualMin: (m['sleepActualMin'] as num?)?.toInt(),
    sleepGoalMin: (m['sleepGoalMin'] as num?)?.toInt() ?? 480,
    score: (m['score'] as num?)?.toInt(),
    summary: m['summary'] as String?,
    createdAt: DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(m['updatedAt'] ?? '') ?? DateTime.now(),
  );

  DayPlan copyWith({
    String? templateId,
    int? wakePlannedMin,
    int? wakeActualMin,
    int? sleepPlannedMin,
    int? sleepActualMin,
    int? sleepGoalMin,
    int? score,
    String? summary,
    DateTime? updatedAt,
  }) =>
      DayPlan(
        dayKey: dayKey,
        templateId: templateId ?? this.templateId,
        wakePlannedMin: wakePlannedMin ?? this.wakePlannedMin,
        wakeActualMin: wakeActualMin ?? this.wakeActualMin,
        sleepPlannedMin: sleepPlannedMin ?? this.sleepPlannedMin,
        sleepActualMin: sleepActualMin ?? this.sleepActualMin,
        sleepGoalMin: sleepGoalMin ?? this.sleepGoalMin,
        score: score ?? this.score,
        summary: summary ?? this.summary,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );
}

// ==================== СЕГМЕНТ ДНЯ ====================
class DaySegment {
  final String id;
  final String dayKey;
  final SegmentType type;
  final SegmentSource source;
  final SegmentStatus status;
  final String? title;
  final int? plannedStartMin;
  final int? plannedEndMin;
  final int? actualStartMin;
  final int? actualEndMin;
  final SegmentLink? link;
  final String? linkId;
  final double? met;
  final int? rating; // −2..+2, топливо энерго-карты
  final String? comment;
  final List<String> photos;
  final Map<String, dynamic> extra; // ноги дороги, пресет работы и пр.
  final int orderIndex;
  final DateTime createdAt;
  final DateTime updatedAt;

  DaySegment({
    required this.id,
    required this.dayKey,
    required this.type,
    this.source = SegmentSource.manual,
    this.status = SegmentStatus.planned,
    this.title,
    this.plannedStartMin,
    this.plannedEndMin,
    this.actualStartMin,
    this.actualEndMin,
    this.link,
    this.linkId,
    this.met,
    this.rating,
    this.comment,
    this.photos = const [],
    this.extra = const {},
    this.orderIndex = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int? get effectiveStartMin => actualStartMin ?? plannedStartMin;
  int? get effectiveEndMin => actualEndMin ?? plannedEndMin;
  bool get isDone => status == SegmentStatus.done;

  int? get durationMin {
    final s = effectiveStartMin, e = effectiveEndMin;
    return (s != null && e != null && e >= s) ? e - s : null;
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'dayKey': dayKey,
    'type': type.name,
    'source': source.name,
    'status': status.name,
    'title': title,
    'plannedStartMin': plannedStartMin,
    'plannedEndMin': plannedEndMin,
    'actualStartMin': actualStartMin,
    'actualEndMin': actualEndMin,
    'linkKind': link?.name,
    'linkId': linkId,
    'met': met,
    'rating': rating,
    'comment': comment,
    'photos': jsonEncode(photos),
    'extra': jsonEncode(extra),
    'orderIndex': orderIndex,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory DaySegment.fromMap(Map<String, dynamic> m) {
    List<String> photos = [];
    try {
      final raw = m['photos'];
      photos = (raw is String ? jsonDecode(raw) : raw as List? ?? [])
          .whereType<String>()
          .toList();
    } catch (_) {}

    Map<String, dynamic> extra = {};
    try {
      final raw = m['extra'];
      if (raw is String) {
        extra = (jsonDecode(raw) as Map).cast<String, dynamic>();
      } else if (raw is Map) {
        extra = raw.cast<String, dynamic>();
      }
    } catch (_) {}

    return DaySegment(
      id: m['id'] as String,
      dayKey: m['dayKey'] as String,
      type: SegmentType.values.firstWhere((t) => t.name == m['type'],
          orElse: () => SegmentType.custom),
      source: SegmentSource.values.firstWhere((s) => s.name == m['source'],
          orElse: () => SegmentSource.manual),
      status: SegmentStatus.values.firstWhere((s) => s.name == m['status'],
          orElse: () => SegmentStatus.planned),
      title: m['title'] as String?,
      plannedStartMin: (m['plannedStartMin'] as num?)?.toInt(),
      plannedEndMin: (m['plannedEndMin'] as num?)?.toInt(),
      actualStartMin: (m['actualStartMin'] as num?)?.toInt(),
      actualEndMin: (m['actualEndMin'] as num?)?.toInt(),
      link: m['linkKind'] == null
          ? null
          : SegmentLink.values.firstWhere((l) => l.name == m['linkKind'],
          orElse: () => SegmentLink.mealEntry),
      linkId: m['linkId'] as String?,
      met: (m['met'] as num?)?.toDouble(),
      rating: (m['rating'] as num?)?.toInt(),
      comment: m['comment'] as String?,
      photos: photos,
      extra: extra,
      orderIndex: (m['orderIndex'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(m['updatedAt'] ?? '') ?? DateTime.now(),
    );
  }

  DaySegment copyWith({
    SegmentType? type,
    SegmentSource? source,
    SegmentStatus? status,
    String? title,
    int? plannedStartMin,
    int? plannedEndMin,
    int? actualStartMin,
    int? actualEndMin,
    SegmentLink? link,
    String? linkId,
    double? met,
    int? rating,
    String? comment,
    List<String>? photos,
    Map<String, dynamic>? extra,
    int? orderIndex,
    DateTime? updatedAt,
    bool clearActual = false,
    bool clearRating = false,
    bool clearPlannedStart = false,
    bool clearPlannedEnd = false,
    bool clearMet = false,
  }) =>
      DaySegment(
        id: id,
        dayKey: dayKey,
        type: type ?? this.type,
        source: source ?? this.source,
        status: status ?? this.status,
        title: title ?? this.title,
        plannedStartMin:
        clearPlannedStart ? null : (plannedStartMin ?? this.plannedStartMin),
        plannedEndMin:
        clearPlannedEnd ? null : (plannedEndMin ?? this.plannedEndMin),
        actualStartMin: clearActual ? null : (actualStartMin ?? this.actualStartMin),
        actualEndMin: clearActual ? null : (actualEndMin ?? this.actualEndMin),
        link: link ?? this.link,
        linkId: linkId ?? this.linkId,
        met: clearMet ? null : (met ?? this.met),
        rating: clearRating ? null : (rating ?? this.rating),
        comment: comment ?? this.comment,
        photos: photos ?? this.photos,
        extra: extra ?? this.extra,
        orderIndex: orderIndex ?? this.orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );
}

// ==================== ЗАМЕТКА ====================
class DayNote {
  final String id;
  final String dayKey;
  final int timeMin;
  final String text;
  final String? photoPath;
  final DateTime createdAt;

  DayNote({
    required this.id,
    required this.dayKey,
    required this.timeMin,
    required this.text,
    this.photoPath,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'dayKey': dayKey,
    'timeMin': timeMin,
    'text': text,
    'photoPath': photoPath,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DayNote.fromMap(Map<String, dynamic> m) => DayNote(
    id: m['id'] as String,
    dayKey: m['dayKey'] as String,
    timeMin: (m['timeMin'] as num).toInt(),
    text: m['text'] as String,
    photoPath: m['photoPath'] as String?,
    createdAt: DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
  );
}
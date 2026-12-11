// Напоминания и будильник Ленты дня.
// kind wake  — повторяющийся точный будильник по дням недели;
// kind bedtime — ежедневный мягкий сигнал отбоя;
// kind custom — разовое напоминание на конкретный день.
enum ReminderKind { wake, bedtime, custom }

class DayReminder {
  final String id;
  final String? dayKey; // null для wake/bedtime (повторяющиеся)
  final int timeMin;
  final String title;
  final ReminderKind kind;
  final List<int> weekdays; // 1..7 для wake
  final bool enabled;
  final int notificationId;
  final DateTime createdAt;

  DayReminder({
    required this.id,
    this.dayKey,
    required this.timeMin,
    required this.title,
    this.kind = ReminderKind.custom,
    this.weekdays = const [],
    this.enabled = true,
    required this.notificationId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'dayKey': dayKey,
    'timeMin': timeMin,
    'title': title,
    'kind': kind.name,
    'weekdays': weekdays.join(','),
    'enabled': enabled ? 1 : 0,
    'notificationId': notificationId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DayReminder.fromMap(Map<String, dynamic> m) => DayReminder(
    id: m['id'] as String,
    dayKey: m['dayKey'] as String?,
    timeMin: (m['timeMin'] as num).toInt(),
    title: m['title'] as String? ?? 'Напоминание',
    kind: ReminderKind.values.firstWhere((k) => k.name == m['kind'],
        orElse: () => ReminderKind.custom),
    weekdays: (m['weekdays'] as String? ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .map(int.parse)
        .toList(),
    enabled: (m['enabled'] as int? ?? 1) == 1,
    notificationId: (m['notificationId'] as num).toInt(),
    createdAt:
    DateTime.tryParse(m['createdAt'] ?? '') ?? DateTime.now(),
  );

  DayReminder copyWith({
    int? timeMin,
    String? title,
    List<int>? weekdays,
    bool? enabled,
  }) =>
      DayReminder(
        id: id,
        dayKey: dayKey,
        timeMin: timeMin ?? this.timeMin,
        title: title ?? this.title,
        kind: kind,
        weekdays: weekdays ?? this.weekdays,
        enabled: enabled ?? this.enabled,
        notificationId: notificationId,
        createdAt: createdAt,
      );
}
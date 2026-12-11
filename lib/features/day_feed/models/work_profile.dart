// MET-пресеты профессий (ориентир — Compendium of Physical Activities).
// Итоговый MET фиксируется в сегменте при сохранении — история не переписывается.

class WorkPreset {
  final String id;
  final String name;
  final String emoji;
  final double met;
  const WorkPreset(this.id, this.name, this.emoji, this.met);
}

const kWorkPresets = <WorkPreset>[
  WorkPreset('remote', 'Удалёнка', '💻', 1.3),
  WorkPreset('office', 'Офис / оператор', '🖥️', 1.5),
  WorkPreset('student', 'Студент', '🎓', 1.8),
  WorkPreset('driver', 'Водитель / таксист', '🚕', 2.0),
  WorkPreset('teacher', 'Учитель', '🧑‍🏫', 2.5),
  WorkPreset('seller', 'Продавец', '🛒', 3.0),
  WorkPreset('nurse', 'Медсестра', '🩺', 3.5),
  WorkPreset('waiter', 'Официант', '🍽️', 4.0),
  WorkPreset('courier', 'Курьер', '📦', 4.5),
  WorkPreset('loader', 'Грузчик', '🏋️', 6.5),
  WorkPreset('construction', 'Стройка', '🧱', 7.0),
];

class WorkProfile {
  final String id; // пока один активный профиль: 'active'
  final String presetId;
  final String name;
  final double met;
  final DateTime updatedAt;

  WorkProfile({
    required this.id,
    required this.presetId,
    required this.name,
    required this.met,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'presetId': presetId,
    'name': name,
    'met': met,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory WorkProfile.fromMap(Map<String, dynamic> m) => WorkProfile(
    id: m['id'] as String,
    presetId: m['presetId'] as String? ?? 'office',
    name: m['name'] as String? ?? 'Работа',
    met: (m['met'] as num?)?.toDouble() ?? 1.5,
    updatedAt: DateTime.tryParse(m['updatedAt'] ?? '') ?? DateTime.now(),
  );
}
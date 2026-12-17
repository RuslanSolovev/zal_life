// features/reminders/screens/reminders_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/providers/day_feed_provider.dart';
import '../../day_feed/ui/widgets/segment_sheet.dart';
import '../../fitness/models/enums.dart';

// ============================================================
// ZAL LIFE — НАПОМИНАЛКА · ОРБИТА ГОДА (один файл)
// ============================================================

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);
  static const rose = Color(0xFFD77D82);
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
  static const peach = Color(0xFFC98760);
  static const track = Color(0xFFE9ECE6);
  static const gold = Color(0xFFB98A3E);
  static const sky = Color(0xFF5B6ED6);
  static const wax = Color(0xFFA34A44);
  static const waxDark = Color(0xFF7E2F2B);
}

const _kCustom = 'reminders_custom_v1';
const _kImportant = 'reminders_important_v1';
const _kGrouped = 'reminders_grouped_v1';
const _kSort = 'reminders_sort_v1';
const _kFilter = 'reminders_filter_v1';
const _kSky = 'reminders_sky_v1';
const _kPrep = 'rem_prep_v1';
const _kCaps = 'rem_capsules_v1';
const _kScen = 'rem_scenarios_v1';
const _kPushIds = 'rem_push_ids_v1';

const _monthsGen = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
];
const _monthsNom = [
  'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
  'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
];
const _monthsShort = [
  'ЯНВ', 'ФЕВ', 'МАР', 'АПР', 'МАЙ', 'ИЮН',
  'ИЮЛ', 'АВГ', 'СЕН', 'ОКТ', 'НОЯ', 'ДЕК',
];
const _weekFull = [
  'понедельник', 'вторник', 'среда', 'четверг',
  'пятница', 'суббота', 'воскресенье',
];
const _weekShort = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

String _two(int v) => v.toString().padLeft(2, '0');

DateTime _dOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

int _calDays(DateTime target, DateTime now) =>
    _dOnly(target).difference(_dOnly(now)).inDays;

DateTime _safeDate(int y, int m, int d) {
  final last = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, math.min(d, last));
}

String _fmtFull(DateTime d) =>
    '${d.day} ${_monthsGen[d.month - 1]} ${d.year} · ${_weekFull[d.weekday - 1]}';

String _money(double v) {
  final whole = v == v.roundToDouble();
  final s = whole
      ? v.round().toString()
      : v.toStringAsFixed(2).replaceAll('.', ',');
  final dot = s.indexOf(',');
  final ip = dot < 0 ? s : s.substring(0, dot);
  final out = StringBuffer();
  for (var i = 0; i < ip.length; i++) {
    if (i > 0 && (ip.length - i) % 3 == 0) out.write(' ');
    out.write(ip[i]);
  }
  if (dot >= 0) out.write(s.substring(dot));
  return '$out ₽';
}

// ── КАТЕГОРИИ ──────────────────────────────────────────────

class _Cat {
  final String label;
  final Color color;
  final IconData icon;
  const _Cat(this.label, this.color, this.icon);
}

const _cats = <String, _Cat>{
  'state': _Cat('Государственные', _Zal.forest, Icons.flag_rounded),
  'faith': _Cat('Православные', _Zal.blue, Icons.church_rounded),
  'folk': _Cat('Традиции', _Zal.peach, Icons.local_florist_rounded),
  'world': _Cat('Международные', _Zal.sage, Icons.public_rounded),
  'pro': _Cat('Профессиональные', _Zal.gold, Icons.workspace_premium_rounded),
  'sky': _Cat('Небо', _Zal.sky, Icons.nights_stay_rounded),
  'personal': _Cat('Личные', _Zal.rose, Icons.favorite_rounded),
  'other': _Cat('Другое', _Zal.muted, Icons.auto_awesome_rounded),
};

const _catOrder = [
  'state', 'faith', 'folk', 'world', 'pro', 'sky', 'personal', 'other',
];
const _customCats = ['personal', 'other', 'pro'];

// ── МОДЕЛЬ ─────────────────────────────────────────────────

class ReminderEvent {
  final String id;
  final String title;
  final String emoji;
  final String cat;
  final DateTime date;
  final bool yearly;
  final bool custom;
  final String? note;
  final int createdAt;

  const ReminderEvent({
    required this.id,
    required this.title,
    required this.emoji,
    required this.cat,
    required this.date,
    required this.yearly,
    required this.custom,
    this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'cat': cat,
    'date': date.millisecondsSinceEpoch,
    'yearly': yearly,
    'note': note,
    'createdAt': createdAt,
  };

  factory ReminderEvent.fromJson(Map<String, dynamic> j) => ReminderEvent(
    id: j['id'] as String,
    title: j['title'] as String,
    emoji: (j['emoji'] as String?) ?? '📅',
    cat: (j['cat'] as String?) ?? 'personal',
    date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
    yearly: (j['yearly'] as bool?) ?? true,
    custom: true,
    note: j['note'] as String?,
    createdAt: (j['createdAt'] as int?) ?? 0,
  );
}

class _Occ {
  final ReminderEvent e;
  final DateTime date;
  final int days;
  const _Occ(this.e, this.date, this.days);
}

// ── ПРАЗДНИКИ РОССИИ ───────────────────────────────────────

DateTime _orthodoxEaster(int y) {
  final a = y % 4;
  final b = y % 7;
  final c = y % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final m = (d + e + 114) ~/ 31;
  final day = (d + e + 114) % 31 + 1;
  return DateTime(y, m, day + 13);
}

DateTime _lastWeekday(int y, int m, int wd) {
  var d = DateTime(y, m + 1, 0);
  while (d.weekday != wd) {
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return d;
}

class _HDef {
  final String id;
  final String title;
  final String emoji;
  final String cat;
  final DateTime Function(int year) resolve;
  final String? fact;
  const _HDef(this.id, this.title, this.emoji, this.cat, this.resolve,
      {this.fact});
}

final _holidays = <_HDef>[
  _HDef('ru_new_year', 'Новый год', '🎄', 'state', (y) => DateTime(y, 1, 1),
      fact: 'Пётр I перенёс Новый год на 1 января в 1700 году — '
          'до этого праздновали 1 сентября.'),
  _HDef('ru_christmas', 'Рождество Христово', '🌟', 'faith',
          (y) => DateTime(y, 1, 7)),
  _HDef('ru_old_ny', 'Старый Новый год', '🎇', 'folk',
          (y) => DateTime(y, 1, 14),
      fact: 'Старый Новый год — разница юлианского и григорианского '
          'календарей ровно в 13 дней.'),
  _HDef('ru_tatiana', 'Татьянин день', '🎓', 'folk',
          (y) => DateTime(y, 1, 25),
      fact: '25 января 1755 года основан МГУ — так студенческий '
          'праздник стал Татьяниным днём.'),
  _HDef('ru_valentine', 'День святого Валентина', '💌', 'world',
          (y) => DateTime(y, 2, 14)),
  _HDef('ru_defender', 'День защитника Отечества', '🎖️', 'state',
          (y) => DateTime(y, 2, 23)),
  _HDef('ru_women', 'Международный женский день', '🌷', 'state',
          (y) => DateTime(y, 3, 8)),
  _HDef('ru_maslenitsa', 'Масленица', '🥞', 'folk', (y) {
    final e = _orthodoxEaster(y);
    return DateTime(e.year, e.month, e.day - 55);
  },
      fact: 'Масленица гуляет неделю перед Великим постом: '
          'каждый блин — как маленькое солнце.'),
  _HDef('ru_april_fools', 'День смеха', '🃏', 'world',
          (y) => DateTime(y, 4, 1)),
  _HDef('ru_cosmos', 'День космонавтики', '🚀', 'state',
          (y) => DateTime(y, 4, 12),
      fact: '12 апреля 1961 года Гагарин облетел Землю за 108 минут.'),
  _HDef('ru_easter', 'Пасха', '🥚', 'faith', _orthodoxEaster),
  _HDef('ru_may', 'Праздник Весны и Труда', '🌿', 'state',
          (y) => DateTime(y, 5, 1)),
  _HDef('ru_victory', 'День Победы', '⭐', 'state',
          (y) => DateTime(y, 5, 9),
      fact: 'Знамя Победы над Рейхстагом водрузили в ночь на 1 мая '
          '1945 года.'),
  _HDef('ru_trinity', 'Троица', '🕊️', 'faith', (y) {
    final e = _orthodoxEaster(y);
    return DateTime(e.year, e.month, e.day + 49);
  }),
  _HDef('ru_kupala', 'Иван Купала', '🔥', 'folk',
          (y) => DateTime(y, 7, 7),
      fact: 'В купальскую ночь ищут цветок папоротника — '
          'и не находят: папоротники не цветут.'),
  _HDef('ru_family', 'День семьи, любви и верности', '💞', 'folk',
          (y) => DateTime(y, 7, 8),
      fact: 'Символ праздника — ромашка: любовь держится '
          'на терпении и верности.'),
  _HDef('ru_navy', 'День ВМФ', '⚓', 'state',
          (y) => _lastWeekday(y, 7, DateTime.sunday)),
  _HDef('ru_flag', 'День флага России', '🇷🇺', 'state',
          (y) => DateTime(y, 8, 22),
      fact: 'Бело-сине-красный флаг впервые подняли на корабле «Орёл» '
          'при Алексее Михайловиче.'),
  _HDef('ru_knowledge', 'День знаний', '🔔', 'folk',
          (y) => DateTime(y, 9, 1)),
  _HDef('ru_programmer', 'День программиста', '💻', 'pro',
          (y) => DateTime(y, 1, 256),
      fact: '256 — количество значений одного байта (2⁸). '
          'В високосный год праздник 12 сентября.'),
  _HDef('ru_teacher', 'День учителя', '🍎', 'pro',
          (y) => DateTime(y, 10, 5)),
  _HDef('ru_halloween', 'Хэллоуин', '🎃', 'world',
          (y) => DateTime(y, 10, 31)),
  _HDef('ru_unity', 'День народного единства', '🤝', 'state',
          (y) => DateTime(y, 11, 4)),
  _HDef('ru_mother', 'День матери', '💐', 'world',
          (y) => _lastWeekday(y, 11, DateTime.sunday),
      fact: 'В России День матери учредили в 1998 году — '
          'последнее воскресенье ноября.'),
  _HDef('ru_constitution', 'День Конституции', '📜', 'state',
          (y) => DateTime(y, 12, 12)),
];

const _greetings = <String, String>{
  'ru_new_year':
  'С Новым годом! Пусть этот год будет добрым, лёгким и щедрым '
      'на хорошие новости. Здоровья, сил и тепла!',
  'ru_christmas': 'С Рождеством! Мира, света и тихой радости в дом.',
  'ru_women':
  'С 8 Марта! Весны в душе, цветов без повода — и чтобы всё '
      'задуманное сбывалось.',
  'ru_defender': 'С 23 Февраля! Силы, стойкости и надёжного плеча рядом.',
  'ru_victory': 'С Днём Победы! Помним. Гордимся. Спасибо за мирное небо.',
  'ru_easter': 'Христос воскресе! Тепла, добра и светлых дней.',
  'ru_valentine':
  'С Днём святого Валентина! Любви — громкой, нежной и взаимной.',
  'ru_knowledge':
  'С Днём знаний! Пусть учёба будет в радость, а вопросы — интересными.',
  'ru_programmer':
  'С Днём программиста! Чистого кода, зелёных тестов и деплоев '
      'без откатов. 2⁸ поводов для радости!',
  'ru_mother':
  'С Днём матери! Спасибо за тепло, терпение и любовь. Обнимаю крепко.',
};

String _greetingFor(ReminderEvent e) {
  if (_greetings.containsKey(e.id)) return _greetings[e.id]!;
  if (e.cat == 'sky') {
    return 'Смотри сегодня в небо: ${e.title}. Загадай что-нибудь большое ✨';
  }
  if (e.emoji == '🎂') {
    return 'С днём рождения! Пусть год будет твоим: смелые планы, '
        'верные люди рядом и много поводов улыбаться.';
  }
  return 'Поздравляю с праздником «${e.title}»! Пусть этот день '
      'будет тёплым и запомнится чем-то хорошим.';
}

String _zodiac(int y) {
  const animals = [
    ['Крысы', 'f'], ['Быка', 'm'], ['Тигра', 'm'], ['Кролика', 'm'],
    ['Дракона', 'm'], ['Змеи', 'f'], ['Лошади', 'f'], ['Козы', 'f'],
    ['Обезьяны', 'f'], ['Петуха', 'm'], ['Собаки', 'f'], ['Свиньи', 'f'],
  ];
  const colorM = ['Белого', 'Синего', 'Зелёного', 'Красного', 'Жёлтого'];
  const colorF = ['Белой', 'Синей', 'Зелёной', 'Красной', 'Жёлтой'];
  const elemM = [
    'Металлического', 'Водяного', 'Деревянного', 'Огненного', 'Земляного',
  ];
  const elemF = [
    'Металлической', 'Водяной', 'Деревянной', 'Огненной', 'Земляной',
  ];
  final a = animals[(((y - 2020) % 12) + 12) % 12];
  final ei = (y % 10) ~/ 2;
  final male = a[1] == 'm';
  return 'Год ${male ? colorM[ei] : colorF[ei]} '
      '${male ? elemM[ei] : elemF[ei]} ${a[0]}';
}

// ── НЕБО ───────────────────────────────────────────────────

const _moonNames = [
  'Волчья', 'Снежная', 'Червячная', 'Розовая', 'Цветочная', 'Клубничная',
  'Оленья', 'Осетровая', 'Урожайная', 'Охотничья', 'Бобровая', 'Холодная',
];

DateTime _fromJD(double jd) => DateTime.fromMillisecondsSinceEpoch(
  ((jd - 2440587.5) * 86400000).round(),
  isUtc: true,
).toLocal();

List<ReminderEvent> _skyFor(int y) {
  final out = <ReminderEvent>[];
  ReminderEvent mk(String id, String t, String em, DateTime d, String note) =>
      ReminderEvent(
        id: 'sky_${y}_$id',
        title: t,
        emoji: em,
        cat: 'sky',
        date: d,
        yearly: true,
        custom: false,
        note: note,
        createdAt: 0,
      );

  const synodic = 29.530588853;
  const epoch = 2451550.1;
  final k0 = ((y - 2000) * 12.3685).floor() - 1;
  for (var k = k0; k < k0 + 16; k++) {
    final d = _fromJD(epoch + synodic * k + synodic / 2);
    if (d.year != y) continue;
    out.add(mk(
      'moon${d.month}',
      '${_moonNames[d.month - 1]} луна',
      '🌕',
      DateTime(d.year, d.month, d.day),
      'Полнолуние ${d.day} ${_monthsGen[d.month - 1]}. '
          'Расчёт по среднему синодическому циклу — погрешность до полусуток.',
    ));
  }

  out.add(mk('eq_spring', 'Весеннее равноденствие', '🌱', DateTime(y, 3, 20),
      'День равен ночи: начинается астрономическая весна. '
          'Дата может сдвинуться на сутки.'));
  out.add(mk('sol_summer', 'Летнее солнцестояние', '☀️', DateTime(y, 6, 21),
      'Самый длинный день года: в Москве световой день длится около 17,5 часов.'));
  out.add(mk('eq_autumn', 'Осеннее равноденствие', '🍂', DateTime(y, 9, 22),
      'Ночь снова длиннее дня: начинается астрономическая осень.'));
  out.add(mk('sol_winter', 'Зимнее солнцестояние', '❄️', DateTime(y, 12, 21),
      'Самая длинная ночь года. Дальше световой день только растёт.'));
  out.add(mk('first_snow', 'Первый снег', '🌨️', DateTime(y, 10, 25),
      'Средняя дата первого снега в средней полосе. '
          'Не обещание — традиция: точный прогноз подскажет небо.'));
  out.add(mk('quadrantids', 'Квадрантиды', '☄️', DateTime(y, 1, 3),
      'Пик до 120 метеоров в час. Радиант в Волопасе, смотреть после полуночи.'));
  out.add(mk('lyrids', 'Лириды', '☄️', DateTime(y, 4, 22),
      'До 18 метеоров в час и яркие болиды. Радиант в Лире.'));
  out.add(mk('eta_aquarids', 'Эта-Аквариды', '☄️', DateTime(y, 5, 6),
      'Шлейф кометы Галлея: до 50 метеоров в час перед рассветом.'));
  out.add(mk('perseids', 'Персеиды', '🌠', DateTime(y, 8, 12),
      'Самый любимый звездопад: до 100 метеоров в час '
          'в тёплую августовскую ночь.'));
  out.add(mk('orionids', 'Ориониды', '☄️', DateTime(y, 10, 21),
      'Ещё один шлейф кометы Галлея: до 20 быстрых метеоров в час.'));
  out.add(mk('leonids', 'Леониды', '☄️', DateTime(y, 11, 17),
      'Раз в 33 года устраивают ливни из тысяч метеоров. Обычно — до 15 в час.'));
  out.add(mk('geminids', 'Геминиды', '✨', DateTime(y, 12, 14),
      'Король звездопадов: до 150 разноцветных метеоров в час.'));
  return out;
}

List<_Occ> _occurrencesFor(List<ReminderEvent> custom, DateTime now,
    {bool sky = true}) {
  final out = <_Occ>[];
  for (final h in _holidays) {
    var d = h.resolve(now.year);
    if (_calDays(d, now) < 0) d = h.resolve(now.year + 1);
    out.add(_Occ(
      ReminderEvent(
        id: h.id,
        title: h.title,
        emoji: h.emoji,
        cat: h.cat,
        date: d,
        yearly: true,
        custom: false,
        note: h.fact,
        createdAt: 0,
      ),
      d,
      _calDays(d, now),
    ));
  }
  for (final e in custom) {
    DateTime d;
    if (e.yearly) {
      d = _safeDate(now.year, e.date.month, e.date.day);
      if (_calDays(d, now) < 0) {
        d = _safeDate(now.year + 1, e.date.month, e.date.day);
      }
    } else {
      d = e.date;
    }
    out.add(_Occ(e, d, _calDays(d, now)));
  }
  if (sky) {
    final cand = <_Occ>[];
    for (final y in [now.year, now.year + 1]) {
      for (final e in _skyFor(y)) {
        final days = _calDays(e.date, now);
        if (days >= 0) cand.add(_Occ(e, e.date, days));
      }
    }
    cand.sort((a, b) => a.days.compareTo(b.days));
    final seen = <String>{};
    for (final o in cand) {
      if (seen.add(o.e.title)) out.add(o);
    }
  }
  return out;
}

// ── ПОДГОТОВКА / КАПСУЛА ───────────────────────────────────

class _PrepTask {
  final String id;
  final String title;
  final int offset;
  final double? cost;
  final bool done;

  const _PrepTask({
    required this.id,
    required this.title,
    required this.offset,
    this.cost,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'offset': offset,
    'cost': cost,
    'done': done,
  };

  factory _PrepTask.fromJson(Map<String, dynamic> j) => _PrepTask(
    id: j['id'] as String,
    title: j['title'] as String,
    offset: (j['offset'] as num?)?.toInt() ?? 7,
    cost: (j['cost'] as num?)?.toDouble(),
    done: (j['done'] as bool?) ?? false,
  );
}

class _PrepPlan {
  final double budget;
  final List<_PrepTask> tasks;
  const _PrepPlan({this.budget = 0, this.tasks = const []});

  double get planned => tasks.fold(0.0, (a, t) => a + (t.cost ?? 0));
  double get spent =>
      tasks.fold(0.0, (a, t) => a + (t.done ? (t.cost ?? 0) : 0));
  int get doneCount => tasks.where((t) => t.done).length;

  Map<String, dynamic> toJson() => {
    'budget': budget,
    'tasks': tasks.map((t) => t.toJson()).toList(),
  };

  factory _PrepPlan.fromJson(Map<String, dynamic> j) => _PrepPlan(
    budget: (j['budget'] as num?)?.toDouble() ?? 0,
    tasks: ((j['tasks'] as List?) ?? const [])
        .map((t) => _PrepTask.fromJson(t as Map<String, dynamic>))
        .toList(),
  );
}

class _Cap {
  final String text;
  final int sealedAt;
  final int opensAt;
  final bool opened;
  final int? openedAt;

  const _Cap({
    required this.text,
    required this.sealedAt,
    required this.opensAt,
    this.opened = false,
    this.openedAt,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'sealedAt': sealedAt,
    'opensAt': opensAt,
    'opened': opened,
    'openedAt': openedAt,
  };

  factory _Cap.fromJson(Map<String, dynamic> j) => _Cap(
    text: j['text'] as String,
    sealedAt: j['sealedAt'] as int,
    opensAt: j['opensAt'] as int,
    opened: (j['opened'] as bool?) ?? false,
    openedAt: j['openedAt'] as int?,
  );
}

// ── ПУШИ ───────────────────────────────────────────────────

@pragma('vm:entry-point')
void _remPushBg(NotificationResponse r) async {
  ui.DartPluginRegistrant.ensureInitialized();
  if (r.actionId == 'copy' && r.payload != null && r.payload!.isNotEmpty) {
    await Clipboard.setData(ClipboardData(text: r.payload!));
  }
}

class _Push {
  _Push._();
  static final instance = _Push._();

  FlutterLocalNotificationsPlugin? _p;
  bool ready = false;
  String? status;

  Future<void> init() async {
    if (_p != null) return;
    try {
      if (!Platform.isAndroid && !Platform.isIOS) {
        status = 'Уведомления работают на телефоне';
        return;
      }
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation(DateTime.now().timeZoneName));
      } catch (_) {
        try {
          tz.setLocalLocation(tz.getLocation('Europe/Moscow'));
        } catch (_) {}
      }
      final p = FlutterLocalNotificationsPlugin();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      final ios = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        notificationCategories: [
          DarwinNotificationCategory(
            'rem_copy',
            actions: [DarwinNotificationAction.plain('copy', 'Скопировать')],
          ),
        ],
      );
      await p.initialize(
        InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (r) async {
          if (r.actionId == 'copy' && r.payload != null) {
            await Clipboard.setData(ClipboardData(text: r.payload!));
          }
        },
        onDidReceiveBackgroundNotificationResponse: _remPushBg,
      );
      try {
        final a = p
            .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await (a as dynamic)?.requestNotificationsPermission();
      } catch (_) {}
      _p = p;
      ready = true;
    } catch (_) {
      status = 'Пуши недоступны: сценарий сохранится и включится позже';
    }
  }

  static List<DateTime> plannedTimes(DateTime date, String scenario) {
    DateTime at(int shift, int h) =>
        DateTime(date.year, date.month, date.day + shift, h);
    if (scenario == 'week') return [at(-7, 10), at(0, 9)];
    if (scenario == 'last3') return [at(-3, 10), at(-2, 10), at(-1, 10), at(0, 9)];
    return const [];
  }

  NotificationDetails _details(String g) => NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Напоминалка',
      channelDescription: 'Праздники и важные даты',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(g),
      actions: [
        AndroidNotificationAction('copy', 'Скопировать',
            cancelNotification: true),
      ],
    ),
    iOS: const DarwinNotificationDetails(
      categoryIdentifier: 'rem_copy',
      presentAlert: true,
      presentSound: true,
    ),
  );

  Future<List<DateTime>> syncEvent(
      ReminderEvent e, DateTime date, String scenario) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> ids = {};
    try {
      ids = jsonDecode(prefs.getString(_kPushIds) ?? '{}')
      as Map<String, dynamic>;
    } catch (_) {}
    for (final old in (ids[e.id] as List?) ?? const []) {
      try {
        await _p?.cancel((old as num).toInt());
      } catch (_) {}
    }
    ids.remove(e.id);
    final times = plannedTimes(date, scenario)
        .where((t) => t.isAfter(DateTime.now()))
        .toList();
    if (scenario == 'quiet' || times.isEmpty) {
      await prefs.setString(_kPushIds, jsonEncode(ids));
      return times;
    }
    final g = _greetingFor(e);
    final base = e.id.hashCode & 0x3FFFFFFF;
    final used = <int>[];
    var ok = true;
    for (var i = 0; i < times.length; i++) {
      final t = times[i];
      final left = _calDays(date, t);
      final label = t.hour == 9
          ? 'сегодня 🎉'
          : (left <= 1
          ? 'завтра'
          : 'через $left ${_plural(left, 'день', 'дня', 'дней')}');
      final id = base + i;
      try {
        await (_p as dynamic).zonedSchedule(
          id,
          '${e.emoji} ${e.title} · $label',
          g,
          tz.TZDateTime.from(t, tz.local),
          _details(g),
          payload: g,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        used.add(id);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok) status = 'Планировщик системы не ответил — пуши могут не прийти';
    if (used.isNotEmpty) ids[e.id] = used;
    await prefs.setString(_kPushIds, jsonEncode(ids));
    return times;
  }

  Future<void> cancelFor(String id) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> ids = {};
    try {
      ids = jsonDecode(prefs.getString(_kPushIds) ?? '{}')
      as Map<String, dynamic>;
    } catch (_) {}
    for (final old in (ids[id] as List?) ?? const []) {
      try {
        await _p?.cancel((old as num).toInt());
      } catch (_) {}
    }
    ids.remove(id);
    await prefs.setString(_kPushIds, jsonEncode(ids));
  }

  Future<bool> testPush(ReminderEvent e) async {
    if (!ready || _p == null) return false;
    try {
      final g = _greetingFor(e);
      await _p!.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        '${e.emoji} ${e.title} · тестовый пуш',
        g,
        _details(g),
        payload: g,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

// ── МАШИНА ВРЕМЕНИ ─────────────────────────────────────────

class _PastDay {
  final bool providerFound;
  final bool notesAvailable;
  final List<DaySegment> segments;
  final List<DayNote> notes;
  final List<String> photos;

  const _PastDay({
    required this.providerFound,
    required this.notesAvailable,
    required this.segments,
    required this.notes,
    required this.photos,
  });
}

// ============================================================
// ЭКРАН
// ============================================================

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with TickerProviderStateMixin {
  final _clock = ValueNotifier<DateTime>(DateTime.now());
  Timer? _ticker;
  late final AnimationController _pulse;
  late final AnimationController _drift;
  bool _reduce = false;
  bool _loaded = false;
  String _dayKey = '';

  List<ReminderEvent> _custom = [];
  Set<String> _important = {};
  bool _grouped = false;
  bool _skyOn = true;
  int _sort = 0;
  String? _filter;
  String _query = '';
  bool _searchOpen = false;
  final Set<String> _collapsed = {};

  final _searchCtrl = TextEditingController();
  final _mainScroll = ScrollController();
  final _chipsScroll = ScrollController();
  final _nextScroll = ScrollController();

  Map<String, _PrepPlan> _prep = {};
  Map<String, _Cap> _capsules = {};
  Map<String, String> _scen = {};

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _drift = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    final n = DateTime.now();
    _dayKey = '${n.year}-${n.month}-${n.day}';
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      _clock.value = now;
      final k = '${now.year}-${now.month}-${now.day}';
      if (k != _dayKey && mounted) {
        _dayKey = k;
        setState(() {});
        _syncPushes();
      }
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (r != _reduce) {
      _reduce = r;
      if (r) {
        _pulse.stop();
        _drift.stop();
      } else {
        _pulse.repeat(reverse: true);
        _drift.repeat();
      }
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _clock.dispose();
    _pulse.dispose();
    _drift.dispose();
    _searchCtrl.dispose();
    _mainScroll.dispose();
    _chipsScroll.dispose();
    _nextScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    List<ReminderEvent> custom = [];
    try {
      final raw = prefs.getString(_kCustom);
      if (raw != null) {
        custom = (jsonDecode(raw) as List)
            .map((j) => ReminderEvent.fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    final prep = <String, _PrepPlan>{};
    try {
      final raw = prefs.getString(_kPrep);
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
          prep[k] = _PrepPlan.fromJson(v as Map<String, dynamic>);
        });
      }
    } catch (_) {}
    final caps = <String, _Cap>{};
    try {
      final raw = prefs.getString(_kCaps);
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
          caps[k] = _Cap.fromJson(v as Map<String, dynamic>);
        });
      }
    } catch (_) {}
    final scen = <String, String>{};
    try {
      final raw = prefs.getString(_kScen);
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
          scen[k] = v as String;
        });
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _custom = custom;
      _prep = prep;
      _capsules = caps;
      _scen = scen;
      _important = (prefs.getStringList(_kImportant) ?? []).toSet();
      _grouped = prefs.getBool(_kGrouped) ?? false;
      _sort = prefs.getInt(_kSort) ?? 0;
      _skyOn = prefs.getBool(_kSky) ?? true;
      _filter = prefs.getString(_kFilter);
      if (_filter != null && !_cats.containsKey(_filter)) _filter = null;
      _loaded = true;
    });
    await _Push.instance.init();
    _syncPushes();
  }

  Future<void> _syncPushes() async {
    if (!_loaded) return;
    for (final o in _occurrencesFor(_custom, DateTime.now())) {
      final sc = _scenFor(o.e.id);
      if (sc != 'quiet' && o.days >= 0) {
        await _Push.instance.syncEvent(o.e, o.date, sc);
      }
    }
  }

  Future<void> _persistCustom() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _kCustom, jsonEncode(_custom.map((e) => e.toJson()).toList()));
  }

  Future<void> _persistView() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kGrouped, _grouped);
    await p.setInt(_kSort, _sort);
    await p.setBool(_kSky, _skyOn);
    if (_filter == null) {
      await p.remove(_kFilter);
    } else {
      await p.setString(_kFilter, _filter!);
    }
  }

  Future<void> _persistPrep() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _kPrep, jsonEncode(_prep.map((k, v) => MapEntry(k, v.toJson()))));
  }

  Future<void> _persistCaps() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _kCaps, jsonEncode(_capsules.map((k, v) => MapEntry(k, v.toJson()))));
  }

  Future<void> _persistScen() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kScen, jsonEncode(_scen));
  }

  _PrepPlan _planFor(String id) => _prep[id] ?? const _PrepPlan();

  void _savePlan(String id, _PrepPlan plan) {
    setState(() {
      if (plan.tasks.isEmpty && plan.budget <= 0) {
        _prep.remove(id);
      } else {
        _prep[id] = plan;
      }
    });
    _persistPrep();
  }

  void _addStarter(String id, ReminderEvent e) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final gift =
    e.cat == 'sky' ? 'Выбрать место для наблюдения' : 'Купить подарок';
    final second = e.cat == 'sky'
        ? 'Проверить прогноз облачности'
        : 'Забронировать столик / встречу';
    _savePlan(
      id,
      _PrepPlan(budget: _planFor(id).budget, tasks: [
        _PrepTask(id: 't${now}a', title: gift, offset: 7),
        _PrepTask(id: 't${now}b', title: second, offset: 3),
        _PrepTask(id: 't${now}c', title: 'Позвонить близким', offset: 1),
      ]),
    );
  }

  String _capKey(String id, DateTime date) => '$id:${date.year}';

  _Cap? _capFor(String id, DateTime date) => _capsules[_capKey(id, date)];

  void _sealCap(String id, DateTime date, String text) {
    setState(() {
      _capsules[_capKey(id, date)] = _Cap(
        text: text,
        sealedAt: DateTime.now().millisecondsSinceEpoch,
        opensAt: DateTime(date.year, date.month, date.day).millisecondsSinceEpoch,
      );
    });
    _persistCaps();
  }

  void _openCap(String id, DateTime date) {
    final k = _capKey(id, date);
    final c = _capsules[k];
    if (c == null) return;
    setState(() {
      _capsules[k] = _Cap(
        text: c.text,
        sealedAt: c.sealedAt,
        opensAt: c.opensAt,
        opened: true,
        openedAt: DateTime.now().millisecondsSinceEpoch,
      );
    });
    _persistCaps();
  }

  String _scenFor(String id) => _scen[id] ?? 'quiet';

  Future<void> _setScen(String id, String s) async {
    setState(() => s == 'quiet' ? _scen.remove(id) : _scen[id] = s);
    _persistScen();
  }

  Future<void> _setStar(String id, bool on) async {
    HapticFeedback.selectionClick();
    setState(() => on ? _important.add(id) : _important.remove(id));
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_kImportant, _important.toList());
  }

  void _upsert(ReminderEvent e) {
    setState(() {
      final i = _custom.indexWhere((c) => c.id == e.id);
      i >= 0 ? _custom[i] = e : _custom.add(e);
    });
    _persistCustom();
  }

  void _delete(ReminderEvent e) {
    setState(() => _custom.removeWhere((c) => c.id == e.id));
    _persistCustom();
    _Push.instance.cancelFor(e.id);
    _snack('Дата удалена', action: 'Вернуть', onAction: () => _upsert(e));
  }

  void _snack(String text, {String? action, VoidCallback? onAction}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text,
            style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12)),
        backgroundColor: _Zal.paper,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        action: action == null
            ? null
            : SnackBarAction(
            label: action, textColor: _Zal.sage, onPressed: onAction!),
      ));
  }

  // ---------- helpers ----------

  TextStyle _caps({
    Color color = _Zal.muted,
    double size = 8.5,
    double sp = 1.3,
  }) =>
      GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: sp,
      );

  BoxDecoration _surface({double radius = 18, Color? border}) => BoxDecoration(
    color: _Zal.paper,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border ?? _Zal.line),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF344333).withOpacity(.035),
        blurRadius: 18,
        offset: const Offset(0, 7),
      ),
    ],
  );

  Widget _circleBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool filled = false,
    double size = 42,
    Color accent = _Zal.sage,
    bool active = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? null : (active ? _Zal.forest : _Zal.paper),
        shape: CircleBorder(
          side: BorderSide(
            color: filled
                ? Colors.white.withOpacity(.45)
                : accent.withOpacity(.32),
          ),
        ),
        child: Ink(
          decoration: filled
              ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withOpacity(.30),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          )
              : null,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                size: size * .48,
                color: filled || active ? _Zal.lime : accent,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(int days, {bool compact = false}) {
    String text;
    Color bg;
    Color fg;
    if (days < 0) {
      text = '${-days} дн назад';
      bg = _Zal.track;
      fg = _Zal.muted;
    } else if (days == 0) {
      text = 'СЕГОДНЯ';
      bg = _Zal.forest;
      fg = _Zal.lime;
    } else if (days == 1) {
      text = 'ЗАВТРА';
      bg = _Zal.lime;
      fg = _Zal.forest;
    } else {
      text = '$days дн';
      if (days <= 7) {
        bg = _Zal.yellow.withOpacity(.16);
        fg = _Zal.gold;
      } else if (days <= 30) {
        bg = _Zal.sageSoft;
        fg = _Zal.sage;
      } else {
        bg = _Zal.paperAlt;
        fg = _Zal.muted;
      }
    }
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: fg,
          fontSize: compact ? 8 : 9,
          fontWeight: FontWeight.w900,
          letterSpacing: .4,
        ),
      ),
    );
  }

  Widget _precise(DateTime target, Color color, double size) =>
      ValueListenableBuilder<DateTime>(
        valueListenable: _clock,
        builder: (_, now, __) {
          var rem = target.difference(now);
          if (rem.isNegative) rem = Duration.zero;
          return Text(
            '${rem.inDays}д ${_two(rem.inHours % 24)}:'
                '${_two(rem.inMinutes % 60)}:${_two(rem.inSeconds % 60)}',
            style: GoogleFonts.inter(
              color: color,
              fontSize: size,
              fontWeight: FontWeight.w800,
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          );
        },
      );

  String _extrasSuffix(ReminderEvent e, DateTime date) {
    final b = StringBuffer();
    final plan = _planFor(e.id);
    if (plan.tasks.isNotEmpty) {
      b.write(' · ✓${plan.doneCount}/${plan.tasks.length}');
    }
    final cap = _capFor(e.id, date);
    if (cap != null) b.write(cap.opened ? ' · 📜' : ' · ✉️');
    if (_scenFor(e.id) != 'quiet') b.write(' · 🔔');
    return b.toString();
  }

  // ---------- HEADER ----------

  Widget _header(List<_Occ> occs) {
    final logo = Text(
      'Напоминалка',
      maxLines: 1,
      style: GoogleFonts.ruslanDisplay(
          color: _Zal.forest, fontSize: 30, height: 1.1),
    );
    final skyCount = occs.where((o) => o.e.cat == 'sky').length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ZAL LIFE · РИТМ ГОДА',
                        style: _caps(color: _Zal.sage, size: 8, sp: 2)),
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (b) => const LinearGradient(
                          colors: [_Zal.forest, _Zal.sage, _Zal.gold],
                          stops: [0.0, 0.62, 1.0],
                        ).createShader(b),
                        child: logo,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _circleBtn(
                icon: _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                tooltip: _searchOpen ? 'Закрыть поиск' : 'Поиск',
                onTap: () => setState(() {
                  _searchOpen = !_searchOpen;
                  if (!_searchOpen) {
                    _searchCtrl.clear();
                    _query = '';
                  }
                }),
              ),
              const SizedBox(width: 8),
              _circleBtn(
                icon: Icons.add_rounded,
                tooltip: 'Своя дата',
                filled: true,
                onTap: () => _editSheet(null),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              _statChip('🎌 ${_holidays.length} '
                  '${_plural(_holidays.length, 'праздник', 'праздника', 'праздников')}'),
              if (_skyOn) _statChip('🌌 $skyCount неба'),
              _statChip('✨ ${_custom.length} своих'),
              _statChip('⭐ ${_important.length} важных'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: _Zal.line),
    ),
    child: Text(text,
        style: GoogleFonts.inter(
            color: _Zal.ink, fontSize: 9.5, fontWeight: FontWeight.w700)),
  );

  // ---------- PEEK ----------

  Widget _peek(List<_Occ> soon) => Container(
    margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_Zal.lime, _Zal.sageSoft],
      ),
      border: Border.all(color: _Zal.sage.withOpacity(.30)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
              color: _Zal.forest, shape: BoxShape.circle),
          child: const Icon(Icons.notifications_active_rounded,
              size: 17, color: _Zal.lime),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('НА ПОДХОДЕ · БЛИЖАЙШИЕ 7 ДНЕЙ',
                  style: _caps(color: _Zal.forest, size: 8)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in soon)
                    GestureDetector(
                      onTap: () => _details(o),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Text(
                          '${o.e.emoji} ${o.e.title} · '
                              '${o.days == 1 ? 'завтра' : '${o.days} дн'}',
                          style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ---------- HERO ----------

  Widget _hero(_Occ o) {
    final cat = _cats[o.e.cat]!;
    final today = o.days == 0;
    final winter = o.date.month == 12 || o.date.month <= 2;
    final g = [
      Color.lerp(cat.color, _Zal.forest, .62)!,
      Color.lerp(cat.color, Colors.black, .38)!,
    ];
    final starOn = _important.contains(o.e.id);
    final cap = _capFor(o.e.id, o.date);
    final capReady = cap != null && !cap.opened && o.days <= 0;
    final frac = o.e.yearly
        ? (1 - o.days / 365).clamp(0.0, 1.0)
        : (o.e.createdAt <= 0
        ? 0.0
        : ((DateTime.now().millisecondsSinceEpoch - o.e.createdAt) /
        math.max(
            1,
            o.date.millisecondsSinceEpoch - o.e.createdAt))
        .clamp(0.0, 1.0));
    final pct = (frac * 100).round();

    return GestureDetector(
      onTap: () => _details(o),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: g,
          ),
          boxShadow: [
            BoxShadow(
              color: g.last.withOpacity(.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _drift,
                    builder: (_, __) => CustomPaint(
                      painter: _FestPainter(
                        seed: o.e.id.hashCode,
                        t: _reduce ? .4 : _drift.value,
                        mode: today
                            ? 'confetti'
                            : (o.e.cat == 'sky'
                            ? 'stars'
                            : (winter ? 'snow' : 'spark')),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(.14),
                            border: Border.all(
                              color: Colors.white.withOpacity(.35),
                              width: 1.4,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              o.e.emoji,
                              style: const TextStyle(fontSize: 26),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                today
                                    ? 'ПРАЗДНИК УЖЕ ЗДЕСЬ'
                                    : 'БЛИЖАЙШЕЕ · ${cat.label.toUpperCase()}',
                                style: _caps(
                                  color: Colors.white.withOpacity(.75),
                                  size: 7.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                o.e.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                  letterSpacing: -.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _setStar(o.e.id, !starOn),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              starOn
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 24,
                              color: starOn
                                  ? _Zal.lime
                                  : Colors.white.withOpacity(.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _fmtFull(o.date),
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(.72),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (capReady)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _Zal.lime,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '✉️ КАПСУЛА ЖДЁТ',
                              style: GoogleFonts.inter(
                                color: _Zal.forest,
                                fontSize: 7.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .6,
                              ),
                            ),
                          )
                        else if (cap != null && !cap.opened)
                          Text(
                            '✉️ запечатана',
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(.7),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    if (o.e.id == 'ru_new_year') ...[
                      const SizedBox(height: 4),
                      Text(
                        '${o.date.year} · ${_zodiac(o.date.year)}',
                        style: GoogleFonts.inter(
                          color: _Zal.lime,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (today)
                      Row(
                        children: [
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, __) => Transform.scale(
                              scale: _reduce ? 1 : 1 + _pulse.value * .04,
                              child: Text(
                                'Сегодня!',
                                style: GoogleFonts.manrope(
                                  color: _Zal.lime,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                  letterSpacing: -1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Празднуем 🎉\nОткрывай карточку дня',
                              style: GoogleFonts.inter(
                                color: Colors.white.withOpacity(.85),
                                fontSize: 11,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${o.days}',
                            style: GoogleFonts.manrope(
                              color: _Zal.lime,
                              fontSize: 62,
                              fontWeight: FontWeight.w900,
                              height: .95,
                              letterSpacing: -2.5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _plural(o.days, 'ДЕНЬ', 'ДНЯ', 'ДНЕЙ'),
                                    style: _caps(
                                      color: Colors.white.withOpacity(.75),
                                      size: 9,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  _precise(o.date, Colors.white, 13),
                                  const SizedBox(height: 2),
                                  Text(
                                    'ТОЧНЫЙ ОТСЧЁТ',
                                    style: _caps(
                                      color: Colors.white.withOpacity(.5),
                                      size: 6.5,
                                      sp: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: frac),
                        duration: Duration(milliseconds: _reduce ? 0 : 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => LinearProgressIndicator(
                          value: v,
                          minHeight: 5,
                          backgroundColor: Colors.white.withOpacity(.22),
                          valueColor:
                          const AlwaysStoppedAnimation<Color>(_Zal.lime),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'путь пройден на $pct%',
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(.6),
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'осталось ${100 - pct}%',
                          style: GoogleFonts.inter(
                            color: _Zal.lime,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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

  // ---------- ВАЖНОЕ ----------

  Widget _importantBand(List<_Occ> starred) => Container(
    margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
    decoration: _surface(radius: 20, border: _Zal.gold.withOpacity(.35)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star_rounded, size: 16, color: _Zal.gold),
            const SizedBox(width: 7),
            Text('ВАЖНОЕ · ВСЕГДА НА ВИДУ',
                style: _caps(color: _Zal.gold, size: 8.5)),
          ],
        ),
        const SizedBox(height: 6),
        for (final o in starred)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _details(o),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Text(o.e.emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${o.date.day} ${_monthsGen[o.date.month - 1]}',
                          style: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                  _badge(o.days, compact: true),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _setStar(o.e.id, false),
                    child: const SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(Icons.star_rounded,
                          size: 18, color: _Zal.gold),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  // ---------- ДАЛЬШЕ ----------

  Widget _nextStrip(List<_Occ> next) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 9),
        child: Row(
          children: [
            Text('ДАЛЬШЕ В ГОДУ', style: _caps(color: _Zal.sage)),
            const SizedBox(width: 10),
            Expanded(child: Container(height: 1, color: _Zal.line)),
          ],
        ),
      ),
      SizedBox(
        height: 108,
        child: RawScrollbar(
          controller: _nextScroll,
          thickness: 4,
          radius: const Radius.circular(8),
          thumbColor: _Zal.sage.withOpacity(.5),
          child: SingleChildScrollView(
            controller: _nextScroll,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final o in next) ...[
                  _nextCard(o),
                  const SizedBox(width: 9),
                ],
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _nextCard(_Occ o) {
    final cat = _cats[o.e.cat]!;
    final starOn = _important.contains(o.e.id);
    return GestureDetector(
      onTap: () => _details(o),
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(11),
        decoration: _surface(radius: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                      color: cat.color.withOpacity(.12),
                      shape: BoxShape.circle),
                  child: Center(
                    child: Text(o.e.emoji,
                        style: const TextStyle(fontSize: 15)),
                  ),
                ),
                const Spacer(),
                if (starOn)
                  const Icon(Icons.star_rounded, size: 14, color: _Zal.gold),
              ],
            ),
            const Spacer(),
            Text(
              o.e.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            _badge(o.days, compact: true),
          ],
        ),
      ),
    );
  }

  // ---------- ОРБИТА ----------

  double _yearFrac(DateTime d) {
    final start = DateTime.utc(d.year, 1, 1);
    final end = DateTime.utc(d.year + 1, 1, 1);
    return _dOnly(d).difference(start).inDays / end.difference(start).inDays;
  }

  Widget _orbit(List<_Occ> future, _Occ hero, DateTime now) => Container(
    margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    decoration: _surface(radius: 24),
    child: LayoutBuilder(builder: (ctx, cons) {
      final size = math.min(cons.maxWidth, 300.0);
      final c = size / 2;
      final R = c - 30;
      Offset pos(DateTime d) {
        final a = _yearFrac(d) * 2 * math.pi - math.pi / 2;
        return Offset(c + math.cos(a) * R, c + math.sin(a) * R);
      }

      final dots = <_ODot>[];
      for (final o in future) {
        if (o.days > 370) continue;
        dots.add(_ODot(
          pos(o.date),
          _cats[o.e.cat]!.color,
          _important.contains(o.e.id),
          o,
        ));
      }
      final todayA = _yearFrac(now) * 2 * math.pi - math.pi / 2;
      final heroA = _yearFrac(hero.date) * 2 * math.pi - math.pi / 2;

      return Column(
        children: [
          Row(
            children: [
              Text('ОРБИТА ГОДА', style: _caps(color: _Zal.sage)),
              const SizedBox(width: 10),
              Expanded(child: Container(height: 1, color: _Zal.line)),
              const SizedBox(width: 10),
              Text(
                '${future.length} впереди',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: size,
            height: size,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (det) {
                _ODot? best;
                var bd = 18.0;
                for (final d in dots) {
                  final dist = (d.p - det.localPosition).distance;
                  if (dist < bd) {
                    bd = dist;
                    best = d;
                  }
                }
                if (best != null) {
                  HapticFeedback.selectionClick();
                  _details(best.o);
                }
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, __) => CustomPaint(
                        painter: _OrbitPainter(
                          dots: dots,
                          todayA: todayA,
                          heroA: heroA,
                          t: _reduce ? .5 : _pulse.value,
                          size: size,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('СЕГОДНЯ',
                                style: _caps(color: _Zal.sage, size: 7)),
                            const SizedBox(height: 3),
                            Text(
                              '${now.day} ${_monthsGen[now.month - 1]}',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.3),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'до «${hero.e.title}»',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 8.5,
                                  height: 1.3),
                            ),
                            Text(
                              hero.days == 0
                                  ? 'сегодня 🎉'
                                  : '${hero.days} '
                                  '${_plural(hero.days, 'день', 'дня', 'дней')}',
                              style: GoogleFonts.manrope(
                                  color: _Zal.sage,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            alignment: WrapAlignment.center,
            children: [
              for (final key in _catOrder)
                if (future.any((o) => o.e.cat == key))
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                              () => _filter = _filter == key ? null : key);
                      _persistView();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                        _filter == key ? _Zal.forest : _Zal.paperAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: _cats[key]!.color,
                                shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _cats[key]!.label,
                            style: GoogleFonts.inter(
                                color: _filter == key
                                    ? _Zal.lime
                                    : _Zal.muted,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ],
      );
    }),
  );

  // ---------- УПРАВЛЕНИЕ ----------

  Widget _controls(List<_Occ> occs) {
    final counts = <String, int>{};
    for (final o in occs) {
      counts[o.e.cat] = (counts[o.e.cat] ?? 0) + 1;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('ВСЕ ДАТЫ', style: _caps(color: _Zal.sage, size: 9)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: _Zal.paperAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _Zal.line),
                ),
                child: Row(
                  children: [
                    _segBtn('ЛЕНТА', !_grouped,
                            () => setState(() => _grouped = false)),
                    _segBtn('ГРУППЫ', _grouped,
                            () => setState(() => _grouped = true)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _circleBtn(
                icon: Icons.nights_stay_rounded,
                tooltip: _skyOn
                    ? 'Скрыть слой «Небо»'
                    : 'Показать слой «Небо»',
                size: 34,
                accent: _Zal.sky,
                active: _skyOn,
                onTap: () {
                  setState(() => _skyOn = !_skyOn);
                  _persistView();
                },
              ),
              const SizedBox(width: 6),
              _circleBtn(
                icon: _sort == 0
                    ? Icons.sort_rounded
                    : Icons.sort_by_alpha_rounded,
                tooltip: _sort == 0
                    ? 'Сортировка: ближайшие'
                    : 'Сортировка: по названию',
                size: 34,
                accent: _Zal.muted,
                onTap: () {
                  setState(() => _sort = 1 - _sort);
                  _persistView();
                },
              ),
            ],
          ),
          AnimatedSize(
            duration: Duration(milliseconds: _reduce ? 0 : 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _searchOpen
                ? Padding(
              padding: const EdgeInsets.only(top: 11),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                style:
                GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Найти дату или событие…',
                  hintStyle: GoogleFonts.inter(color: _Zal.muted),
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 18, color: _Zal.sage),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                    icon: const Icon(Icons.close_rounded,
                        size: 16, color: _Zal.muted),
                    onPressed: () => setState(() {
                      _searchCtrl.clear();
                      _query = '';
                    }),
                  ),
                  filled: true,
                  fillColor: _Zal.paper,
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _Zal.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _Zal.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _Zal.sage),
                  ),
                ),
              ),
            )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 34,
            child: RawScrollbar(
              controller: _chipsScroll,
              thickness: 3,
              radius: const Radius.circular(6),
              thumbColor: _Zal.sage.withOpacity(.45),
              child: SingleChildScrollView(
                controller: _chipsScroll,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _filterChip(null, 'Все', occs.length),
                    for (final key in _catOrder)
                      if (counts[key] != null) ...[
                        const SizedBox(width: 7),
                        _filterChip(key, _cats[key]!.label, counts[key]!),
                      ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segBtn(String label, bool active, VoidCallback onTap) =>
      GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
          _persistView();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: active ? _Zal.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
                color: active ? _Zal.lime : _Zal.muted,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: .8),
          ),
        ),
      );

  Widget _filterChip(String? key, String label, int count) {
    final active = _filter == key;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _filter = key);
        _persistView();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _Zal.forest : _Zal.paper,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? _Zal.forest : _Zal.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (key != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                    color: _cats[key]!.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              '$label · $count',
              style: GoogleFonts.inter(
                  color: active ? _Zal.lime : _Zal.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- КАРТОЧКА ----------

  Widget _eventCard(_Occ o) {
    final cat = _cats[o.e.cat]!;
    final starOn = _important.contains(o.e.id);
    final past = o.days < 0;
    final frac = past ? 1.0 : (1 - o.days / 365).clamp(0.0, 1.0);
    final card = Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _details(o),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: o.days == 0
                    ? _Zal.sage.withOpacity(.55)
                    : _Zal.line),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                child: Column(
                  children: [
                    Text(
                      '${o.date.day}',
                      style: GoogleFonts.manrope(
                          color: past ? _Zal.muted : _Zal.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1),
                    ),
                    const SizedBox(height: 2),
                    Text(_monthsShort[o.date.month - 1],
                        style: _caps(size: 6.5, sp: .8)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(
                  painter: _RingPainter(frac, past ? _Zal.line : cat.color),
                  child: Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                          color: cat.color.withOpacity(.10),
                          shape: BoxShape.circle),
                      child: Center(
                        child: Text(o.e.emoji,
                            style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          color: past ? _Zal.muted : _Zal.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${cat.label}'
                          '${o.e.yearly && o.e.custom ? ' · каждый год' : ''}'
                          '${_extrasSuffix(o.e, o.date)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                      GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _badge(o.days, compact: true),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _setStar(o.e.id, !starOn),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Icon(
                    starOn ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 19,
                    color:
                    starOn ? _Zal.gold : _Zal.muted.withOpacity(.55),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!o.e.custom) {
      return Padding(padding: const EdgeInsets.only(bottom: 8), child: card);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('dis_${o.e.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
              color: _Zal.rose, borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.delete_outline_rounded,
              color: Colors.white, size: 22),
        ),
        onDismissed: (_) => _delete(o.e),
        child: card,
      ),
    );
  }

  Widget _dividerLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 12, 2, 9),
    child: Row(
      children: [
        Text(text, style: _caps(size: 8.5)),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: _Zal.line)),
      ],
    ),
  );

  // ---------- СПИСОК ----------

  Widget _list(List<_Occ> occs) {
    final q = _query.trim().toLowerCase();
    final filtered = occs.where((o) {
      if (_filter != null && o.e.cat != _filter) return false;
      if (q.isNotEmpty &&
          !o.e.title.toLowerCase().contains(q) &&
          !(o.e.note ?? '').toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    int cmp(_Occ a, _Occ b) => _sort == 0
        ? (a.days != b.days
        ? a.days.compareTo(b.days)
        : a.e.title.compareTo(b.e.title))
        : a.e.title.compareTo(b.e.title);

    final future = filtered.where((o) => o.days >= 0).toList()..sort(cmp);
    final past = filtered.where((o) => o.days < 0).toList()
      ..sort((a, b) => b.days.compareTo(a.days));

    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _surface(radius: 18),
          child: Column(
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 32, color: _Zal.muted),
              const SizedBox(height: 10),
              Text(
                'Ничего не нашлось',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() {
                  _filter = null;
                  _query = '';
                  _searchCtrl.clear();
                }),
                child: Text(
                  'Сбросить фильтры',
                  style: GoogleFonts.inter(
                      color: _Zal.sage, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final children = <Widget>[];
    if (_grouped) {
      for (final key in _catOrder) {
        final items = future.where((o) => o.e.cat == key).toList();
        final pastItems = past.where((o) => o.e.cat == key).toList();
        if (items.isEmpty && pastItems.isEmpty) continue;
        final cat = _cats[key]!;
        final collapsed = _collapsed.contains(key);
        children.add(
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => collapsed
                  ? _collapsed.remove(key)
                  : _collapsed.add(key));
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8, top: 6),
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cat.color.withOpacity(.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cat.color.withOpacity(.25)),
              ),
              child: Row(
                children: [
                  Icon(cat.icon, size: 16, color: cat.color),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(cat.label.toUpperCase(),
                        style: _caps(color: cat.color, size: 9)),
                  ),
                  Text(
                    '${items.length + pastItems.length}',
                    style: GoogleFonts.inter(
                        color: cat.color,
                        fontSize: 10,
                        fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: collapsed ? 0 : .5,
                    duration: Duration(milliseconds: _reduce ? 0 : 220),
                    child: Icon(Icons.expand_more_rounded,
                        size: 18, color: cat.color),
                  ),
                ],
              ),
            ),
          ),
        );
        children.add(
          AnimatedSize(
            duration: Duration(milliseconds: _reduce ? 0 : 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: collapsed
                ? const SizedBox(width: double.infinity)
                : Column(
              children: [
                for (final o in items) _eventCard(o),
                for (final o in pastItems) _eventCard(o),
              ],
            ),
          ),
        );
      }
    } else {
      var lastKey = '';
      for (final o in future) {
        final k = '${o.date.year}-${o.date.month}';
        if (_sort == 0 && k != lastKey) {
          lastKey = k;
          children.add(_dividerLabel(
              '${_monthsNom[o.date.month - 1].toUpperCase()} · ${o.date.year}'));
        }
        children.add(_eventCard(o));
      }
      if (past.isNotEmpty) {
        children.add(_dividerLabel('УЖЕ ПРОШЛО'));
        for (final o in past) {
          children.add(_eventCard(o));
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: _reduce ? 0 : 220),
        child: Column(
          key: ValueKey('list-$_grouped-$_filter-$_sort-$q-$_skyOn'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _addCta() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
    child: Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _editSheet(null),
        child: CustomPaint(
          painter: _DashedBorderPainter(
              color: _Zal.sage.withOpacity(.55), radius: 18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.add_circle_outline_rounded,
                    color: _Zal.sage, size: 20),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Своя дата',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'День рождения, годовщина, дедлайн — '
                            'добавь в орбиту года',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10,
                            height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  // ---------- DETAILS ----------

  Future<void> _details(_Occ o) async {
    HapticFeedback.selectionClick();
    final cat = _cats[o.e.cat]!;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withOpacity(.32),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final starOn = _important.contains(o.e.id);
        final plan = _planFor(o.e.id);
        final cap = _capFor(o.e.id, o.date);
        final sc = _scenFor(o.e.id);
        void openStudio(int tab) {
          Navigator.pop(ctx);
          _studio(o, tab: tab);
        }

        return Container(
          decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: _SheetHandle()),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: cat.color.withOpacity(.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: cat.color.withOpacity(.4), width: 1.4),
                        ),
                        child: Center(
                          child: Text(o.e.emoji,
                              style: const TextStyle(fontSize: 26)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o.e.title,
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                  letterSpacing: -.4),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _fmtFull(o.date),
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _tag(cat.label, cat.color),
                      if (o.e.yearly) _tag('КАЖДЫЙ ГОД', _Zal.blue),
                      if (o.e.custom) _tag('СВОЯ ДАТА', _Zal.sage),
                      if (starOn) _tag('⭐ ВАЖНОЕ', _Zal.gold),
                    ],
                  ),
                  if (o.e.id == 'ru_new_year') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                          color: _Zal.forest,
                          borderRadius: BorderRadius.circular(11)),
                      child: Text(
                        '${o.date.year} · ${_zodiac(o.date.year)} 🐐',
                        style: GoogleFonts.inter(
                            color: _Zal.lime,
                            fontSize: 11,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                        color: _Zal.paperAlt,
                        borderRadius: BorderRadius.circular(16)),
                    child: o.days == 0
                        ? Column(
                      children: [
                        Text(
                          'Сегодня! 🎉',
                          style: GoogleFonts.manrope(
                              color: _Zal.sage,
                              fontSize: 26,
                              fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Самое время поздравлять',
                          style: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 10.5),
                        ),
                      ],
                    )
                        : o.days < 0
                        ? Center(
                      child: Text(
                        'Прошло ${-o.days} '
                            '${_plural(-o.days, 'день', 'дня', 'дней')} назад',
                        style: GoogleFonts.manrope(
                            color: _Zal.muted,
                            fontSize: 16,
                            fontWeight: FontWeight.w800),
                      ),
                    )
                        : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${o.days}',
                          style: GoogleFonts.manrope(
                              color: _Zal.forest,
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              height: .95,
                              letterSpacing: -1.5),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Padding(
                            padding:
                            const EdgeInsets.only(bottom: 3),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _plural(o.days, 'день', 'дня',
                                      'дней')
                                      .toUpperCase(),
                                  style: _caps(
                                      color: _Zal.sage, size: 8),
                                ),
                                const SizedBox(height: 3),
                                _precise(o.date, _Zal.ink, 12),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (o.e.note != null && o.e.note!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.auto_stories_rounded,
                            size: 15, color: _Zal.sage),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            o.e.note!,
                            style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 11,
                                height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => openStudio(0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_Zal.forest, _Zal.sage],
                          ),
                          boxShadow: [
                            BoxShadow(
                                color: _Zal.sage.withOpacity(.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4)),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                size: 17, color: _Zal.lime),
                            const SizedBox(width: 9),
                            Text(
                              'СТУДИЯ ДАТЫ',
                              style: GoogleFonts.inter(
                                  color: _Zal.lime,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _studioChip(
                        plan.tasks.isEmpty
                            ? '✓ подготовка'
                            : '✓ ${plan.doneCount}/${plan.tasks.length}'
                            '${plan.budget > 0 ? ' · ${_money(plan.budget)}' : ''}',
                        _Zal.sage,
                            () => openStudio(0),
                      ),
                      _studioChip(
                        cap == null
                            ? '✉️ капсула'
                            : (cap.opened
                            ? '📜 письмо открыто'
                            : (o.days > 0
                            ? '✉️ запечатана'
                            : '✉️ вскрыть!')),
                        cap != null && !cap.opened && o.days <= 0
                            ? _Zal.gold
                            : _Zal.rose,
                            () => openStudio(1),
                      ),
                      _studioChip(
                        sc == 'quiet'
                            ? '🔕 тихий'
                            : (sc == 'week'
                            ? '🔔 за неделю'
                            : '🔔 последние 3 дня'),
                        _Zal.blue,
                            () => openStudio(2),
                      ),
                      _studioChip(
                          '🕰 год назад', _Zal.sky, () => openStudio(3)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _sheetAction(
                          icon: starOn
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          label: starOn ? 'Важное ✓' : 'В важное',
                          color: _Zal.gold,
                          onTap: () async {
                            await _setStar(o.e.id, !starOn);
                            setSheet(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _sheetAction(
                          icon: Icons.content_copy_rounded,
                          label: 'Поздравление',
                          color: _Zal.sage,
                          onTap: () {
                            Clipboard.setData(
                                ClipboardData(text: _greetingFor(o.e)));
                            Navigator.pop(ctx);
                            _snack(
                                'Поздравление скопировано — отправляй 💌');
                          },
                        ),
                      ),
                    ],
                  ),
                  if (o.e.custom) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _sheetAction(
                            icon: Icons.edit_calendar_rounded,
                            label: 'Изменить',
                            color: _Zal.blue,
                            onTap: () {
                              Navigator.pop(ctx);
                              _editSheet(o.e);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _sheetAction(
                            icon: Icons.delete_outline_rounded,
                            label: 'Удалить',
                            color: _Zal.rose,
                            onTap: () async {
                              final ok = await showDialog<bool>(
                                context: ctx,
                                builder: (d) => AlertDialog(
                                  backgroundColor: _Zal.paper,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(22)),
                                  title: Text(
                                    'Удалить дату?',
                                    style: GoogleFonts.manrope(
                                        color: _Zal.ink,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800),
                                  ),
                                  content: Text(
                                    '«${o.e.title}» исчезнет из орбиты. '
                                        'Можно будет вернуть сразу после удаления.',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 12,
                                        height: 1.5),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(d, false),
                                      child: Text(
                                        'Отмена',
                                        style: GoogleFonts.inter(
                                            color: _Zal.muted),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(d, true),
                                      child: Text(
                                        'Удалить',
                                        style: GoogleFonts.inter(
                                            color: _Zal.rose,
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true && ctx.mounted) {
                                Navigator.pop(ctx);
                                _delete(o.e);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }),
    );
    if (mounted) setState(() {});
  }

  Widget _studioChip(String text, Color color, VoidCallback onTap) =>
      GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: color.withOpacity(.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(.3)),
          ),
          child: Text(
            text,
            style: GoogleFonts.inter(
                color: color, fontSize: 9.5, fontWeight: FontWeight.w800),
          ),
        ),
      );

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(8)),
    child: Text(
      text,
      style: GoogleFonts.inter(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: .6),
    ),
  );

  Widget _sheetAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      Material(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _Zal.line)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      );

  // ============================================================
  // СТУДИЯ ДАТЫ
  // ============================================================

  Future<void> _studio(_Occ o, {int tab = 0}) async {
    HapticFeedback.selectionClick();
    final e = o.e;
    final date = o.date;
    final cat = _cats[e.cat]!;
    final capCtrl = TextEditingController();
    var t = tab;
    var back = 1;
    var capTarget = date;
    var busy = false;
    var planned = _Push.plannedTimes(date, _scenFor(e.id))
        .where((x) => x.isAfter(DateTime.now()))
        .toList();
    final pastCache = <String, Future<_PastDay>>{};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withOpacity(.34),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final insets = MediaQuery.of(ctx).viewInsets.bottom;

        Widget tabBtn(int i, IconData icon, String label) {
          final active = t == i;
          var badge = '';
          if (i == 0) {
            final p = _planFor(e.id);
            if (p.tasks.isNotEmpty) badge = '${p.doneCount}/${p.tasks.length}';
          }
          if (i == 1 && _capFor(e.id, capTarget) != null) badge = '✉';
          if (i == 2 && _scenFor(e.id) != 'quiet') badge = '●';
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setSheet(() => t = i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(right: 7),
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: active ? _Zal.forest : _Zal.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: active ? _Zal.forest : _Zal.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: active ? _Zal.lime : _Zal.muted),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                        color: active ? _Zal.lime : _Zal.muted,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8),
                  ),
                  if (badge.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Text(
                      badge,
                      style: GoogleFonts.inter(
                          color: active ? Colors.white : _Zal.sage,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        Widget prepTab() {
          final plan = _planFor(e.id);
          final tasks = [...plan.tasks]
            ..sort((a, b) => b.offset.compareTo(a.offset));
          final over = plan.budget > 0 && plan.spent > plan.budget;
          return ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: _surface(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.savings_rounded,
                            size: 16, color: _Zal.gold),
                        const SizedBox(width: 7),
                        Text('БЮДЖЕТ ПОДАРКОВ',
                            style: _caps(color: _Zal.gold)),
                        const Spacer(),
                        _BudgetField(
                          key: ValueKey('budget_${e.id}'),
                          initial: plan.budget,
                          onChanged: (v) {
                            _savePlan(
                              e.id,
                              _PrepPlan(
                                  budget: v, tasks: _planFor(e.id).tasks),
                            );
                            setSheet(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: plan.budget > 0
                            ? (plan.spent / plan.budget).clamp(0.0, 1.0)
                            : 0,
                        minHeight: 6,
                        backgroundColor: _Zal.track,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            over ? _Zal.rose : _Zal.sage),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'в плане ${_money(plan.planned)} · '
                              'потрачено ${_money(plan.spent)}',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600),
                        ),
                        if (plan.budget > 0)
                          Text(
                            over
                                ? 'перебор ${_money(plan.spent - plan.budget)}'
                                : 'осталось ${_money(plan.budget - plan.spent)}',
                            style: GoogleFonts.inter(
                                color: over ? _Zal.rose : _Zal.sage,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (tasks.isEmpty)
                Material(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _addStarter(e.id, e);
                      setSheet(() {});
                      _snack('Стартовый набор добавлен ✓');
                    },
                    child: CustomPaint(
                      painter: _DashedBorderPainter(
                          color: _Zal.sage.withOpacity(.55), radius: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                color: _Zal.sage, size: 20),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Стартовый набор',
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    e.cat == 'sky'
                                        ? 'Место наблюдения · прогноз '
                                        'облачности · позвонить друзьям — '
                                        'за 7/3/1 день'
                                        : 'Купить подарок · забронировать · '
                                        'позвонить — за 7/3/1 день',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 10,
                                        height: 1.35),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              for (final task in tasks) _taskTile(e, date, task, setSheet),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () => _taskForm(e, null, setSheet),
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.forest,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    'ДОБАВИТЬ ЗАДАЧУ',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                        letterSpacing: .8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
          );
        }

        Widget capsuleTab() {
          final cap = _capFor(e.id, capTarget);
          final days = _calDays(capTarget, DateTime.now());
          Widget body;
          if (cap == null) {
            body = days < 0
                ? _infoCard(
              Icons.history_rounded,
              'Дата уже прошла',
              'Капсулу запечатывают заранее — выбери будущую дату '
                  'события и напиши себе туда.',
            )
                : _composeCap(e, capTarget, days, capCtrl, setSheet);
          } else if (!cap.opened && days > 0) {
            body = _lockedCap(cap, capTarget, days);
          } else if (!cap.opened) {
            body = _openableCap(e, capTarget, setSheet);
          } else {
            body = _openedCap(e, cap, () {
              setSheet(() {
                capTarget = _safeDate(
                    capTarget.year + 1, capTarget.month, capTarget.day);
                capCtrl.clear();
              });
            });
          }
          return ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              AnimatedSwitcher(
                duration: Duration(milliseconds: _reduce ? 0 : 320),
                child: KeyedSubtree(
                  key: ValueKey(
                      '${cap?.sealedAt}-${cap?.opened}-$days-$capTarget'),
                  child: body,
                ),
              ),
              const SizedBox(height: 14),
            ],
          );
        }

        Widget signalsTab() {
          final sc = _scenFor(e.id);
          Widget scenario(
              String key, IconData icon, String title, String desc) {
            final active = sc == key;
            return GestureDetector(
              onTap: () async {
                HapticFeedback.selectionClick();
                await _setScen(e.id, key);
                final times = await _Push.instance.syncEvent(e, date, key);
                if (!ctx.mounted) return;
                setSheet(() => planned = times);
                _snack(key == 'quiet'
                    ? 'Тихий режим: пуши выключены'
                    : 'Сценарий включён · пушей: ${times.length}');
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: active ? _Zal.forest : _Zal.paper,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? _Zal.forest : _Zal.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: active
                            ? _Zal.lime.withOpacity(.18)
                            : _Zal.sageSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon,
                          size: 17, color: active ? _Zal.lime : _Zal.sage),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.inter(
                                color: active ? _Zal.lime : _Zal.ink,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .8),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            desc,
                            style: GoogleFonts.inter(
                                color: active
                                    ? Colors.white.withOpacity(.75)
                                    : _Zal.muted,
                                fontSize: 10,
                                height: 1.35),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      active
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: active ? _Zal.lime : _Zal.muted,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              scenario(
                'quiet',
                Icons.notifications_off_rounded,
                'ТИХИЙ',
                'Без пушей. Дата живёт только в орбите и на экране.',
              ),
              scenario(
                'week',
                Icons.upcoming_rounded,
                'ЗА НЕДЕЛЮ',
                'Один пуш за 7 дней и утром в день Х. В каждом — текст '
                    'поздравления и кнопка «Скопировать».',
              ),
              scenario(
                'last3',
                Icons.alarm_rounded,
                'КАЖДЫЙ ДЕНЬ · ПОСЛЕДНИЕ 3',
                'Пуши за 3, 2 и 1 день + утром в день Х. '
                    'Поздравление всегда под рукой.',
              ),
              const SizedBox(height: 10),
              if (!_Push.instance.ready)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _Zal.yellow.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: _Zal.yellow.withOpacity(.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 15, color: _Zal.gold),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _Push.instance.status ??
                              'Уведомления недоступны на этом устройстве. '
                                  'Сценарий сохранён и включится на телефоне.',
                          style: GoogleFonts.inter(
                              color: _Zal.ink, fontSize: 10.5, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              if (planned.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('РАСПИСАНИЕ ПУШЕЙ', style: _caps(color: _Zal.sage)),
                const SizedBox(height: 8),
                for (final pt in planned)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: _surface(radius: 12),
                    child: Row(
                      children: [
                        Icon(
                          pt.hour == 9
                              ? Icons.celebration_rounded
                              : Icons.notifications_active_rounded,
                          size: 15,
                          color: pt.hour == 9 ? _Zal.gold : _Zal.sage,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            pt.hour == 9
                                ? 'Утро праздника 🎉'
                                : 'За ${_calDays(date, pt)} '
                                '${_plural(_calDays(date, pt), 'день', 'дня', 'дней')}',
                            style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${pt.day} ${_monthsGen[pt.month - 1]} · '
                              '${_two(pt.hour)}:00',
                          style: GoogleFonts.manrope(
                              color: _Zal.sage,
                              fontSize: 11,
                              fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: _surface(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.content_copy_rounded,
                            size: 14, color: _Zal.sage),
                        const SizedBox(width: 7),
                        Text('ТЕКСТ ПОЗДРАВЛЕНИЯ В ПУШЕ',
                            style: _caps(color: _Zal.sage, size: 7.5)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _greetingFor(e),
                      style: GoogleFonts.inter(
                          color: _Zal.ink, fontSize: 11.5, height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _actionBtn(
                            Icons.content_copy_rounded,
                            'Скопировать',
                            _Zal.sage,
                                () {
                              Clipboard.setData(
                                  ClipboardData(text: _greetingFor(e)));
                              _snack('Поздравление скопировано 💌');
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _actionBtn(
                            Icons.send_rounded,
                            busy ? 'Отправка…' : 'Тестовый пуш',
                            _Zal.blue,
                                () async {
                              if (busy) return;
                              setSheet(() => busy = true);
                              final ok = await _Push.instance.testPush(e);
                              if (!ctx.mounted) return;
                              setSheet(() => busy = false);
                              _snack(ok
                                  ? 'Тестовый пуш отправлен — проверь шторку'
                                  : 'Пуши недоступны на этом устройстве');
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
          );
        }

        Widget timeTab() {
          final target = _safeDate(date.year - back, date.month, date.day);
          final key = dayKeyOf(target);
          final fut = pastCache.putIfAbsent(key, () => _loadPast(target));
          return FutureBuilder<_PastDay>(
            future: fut,
            builder: (c2, snap) {
              final header = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: _surface(radius: 16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: back < 5
                              ? () {
                            HapticFeedback.selectionClick();
                            setSheet(() => back++);
                          }
                              : null,
                          child: SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(Icons.remove_rounded,
                                size: 18,
                                color: back < 5 ? _Zal.sage : _Zal.line),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '$back ${_plural(back, 'ГОД', 'ГОДА', 'ЛЕТ')} НАЗАД',
                                style: _caps(color: _Zal.sage, size: 9),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${target.day} ${_monthsGen[target.month - 1]} '
                                    '${target.year} · ${_weekFull[target.weekday - 1]}',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: back > 1
                              ? () {
                            HapticFeedback.selectionClick();
                            setSheet(() => back--);
                          }
                              : null,
                          child: SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(Icons.add_rounded,
                                size: 18,
                                color: back > 1 ? _Zal.sage : _Zal.line),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              );

              if (!snap.hasData) {
                return ListView(
                  children: [
                    header,
                    const SizedBox(height: 60),
                    const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _Zal.sage),
                      ),
                    ),
                  ],
                );
              }

              final d = snap.data!;
              final children = <Widget>[header];
              if (target.isAfter(DateTime.now())) {
                children.add(_infoCard(
                  Icons.hourglass_top_rounded,
                  'Этот день ещё не наступил',
                  'Машина времени смотрит только назад. '
                      'Прибавь лет — и увидишь историю.',
                ));
              } else if (!d.providerFound) {
                children.add(_infoCard(
                  Icons.link_off_rounded,
                  'Лента дня не подключена',
                  'Открой студию из главного приложения, где живёт '
                      'DayFeedProvider — и здесь появятся события, заметки '
                      'и фото этого дня.',
                ));
              } else if (d.segments.isEmpty && d.notes.isEmpty) {
                children.add(_infoCard(
                  Icons.nights_stay_rounded,
                  'В этот день лента молчит',
                  'Ни событий, ни заметок. Тишина — тоже история. '
                      'Попробуй другой год.',
                ));
              } else {
                children.add(Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _statChip('🗓 ${d.segments.length} '
                        '${_plural(d.segments.length, 'событие', 'события', 'событий')}'),
                    _statChip('📝 ${d.notes.length} '
                        '${_plural(d.notes.length, 'заметка', 'заметки', 'заметок')}'),
                    _statChip('📷 ${d.photos.length} фото'),
                  ],
                ));
                children.add(const SizedBox(height: 12));

                if (d.photos.isNotEmpty) {
                  children.add(SizedBox(
                    height: 112,
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final p in d.photos)
                          GestureDetector(
                            onTap: () => showDialog<void>(
                              context: ctx,
                              builder: (dialogCtx) => Dialog(
                                backgroundColor: Colors.black,
                                insetPadding: const EdgeInsets.all(12),
                                child: Stack(
                                  children: [
                                    InteractiveViewer(
                                      child: Image.file(
                                        File(p),
                                        fit: BoxFit.contain,
                                        width: double.infinity,
                                        height: double.infinity,
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: IconButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogCtx),
                                        icon: const Icon(Icons.close_rounded,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(p),
                                  width: 96,
                                  height: 112,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 96,
                                    color: _Zal.paperAlt,
                                    child: const Icon(
                                        Icons.broken_image_rounded,
                                        color: _Zal.muted),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ));
                  children.add(const SizedBox(height: 12));
                }

                if (d.notes.isNotEmpty) {
                  children.add(
                      Text('ЗАМЕТКИ ДНЯ', style: _caps(color: _Zal.sage)));
                  children.add(const SizedBox(height: 8));
                  for (final n in d.notes) {
                    children.add(Transform.rotate(
                      angle: n.timeMin.isEven ? -0.006 : 0.006,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: _Zal.sageSoft,
                          borderRadius: BorderRadius.circular(14),
                          border:
                          Border.all(color: _Zal.sage.withOpacity(.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatDayMinutes(n.timeMin),
                              style: GoogleFonts.manrope(
                                  color: _Zal.sage,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800),
                            ),
                            if (n.text.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                n.text,
                                style: GoogleFonts.inter(
                                    color: _Zal.ink,
                                    fontSize: 12,
                                    height: 1.45),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ));
                  }
                }

                if (d.segments.isNotEmpty) {
                  children.add(
                      Text('СОБЫТИЯ ДНЯ', style: _caps(color: _Zal.sage)));
                  children.add(const SizedBox(height: 8));
                  for (final s in d.segments) {
                    final color = segmentTypeColor(s.type);
                    children.add(Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: _surface(radius: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 9),
                          Text(s.type.emoji,
                              style: const TextStyle(fontSize: 15)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              (s.title?.trim().isNotEmpty ?? false)
                                  ? s.title!
                                  : s.type.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (s.effectiveStartMin != null)
                            Text(
                              formatDayMinutes(s.effectiveStartMin!),
                              style: GoogleFonts.manrope(
                                  color: _Zal.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800),
                            ),
                          if (s.isDone)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(Icons.check_circle_rounded,
                                  size: 14, color: _Zal.sage),
                            ),
                        ],
                      ),
                    ));
                  }
                }

                if (!d.notesAvailable && d.segments.isNotEmpty) {
                  children.add(Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Заметки этого дня недоступны в текущей версии '
                          'ленты — показаны события.',
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 9.5,
                          fontStyle: FontStyle.italic),
                    ),
                  ));
                }

                children.add(const SizedBox(height: 10));
                children.add(SizedBox(
                  width: double.infinity,
                  child: _actionBtn(
                    Icons.content_copy_rounded,
                    'Скопировать сводку дня',
                    _Zal.sage,
                        () {
                      final b = StringBuffer(
                        'Что было ${target.day} '
                            '${_monthsGen[target.month - 1]} ${target.year}:\n',
                      );
                      for (final s in d.segments) {
                        b.writeln(
                          '${s.effectiveStartMin != null ? formatDayMinutes(s.effectiveStartMin!) : '—'} '
                              '${s.type.emoji} '
                              '${(s.title?.trim().isNotEmpty ?? false) ? s.title! : s.type.displayName}'
                              '${s.isDone ? ' ✓' : ''}',
                        );
                      }
                      for (final n in d.notes) {
                        if (n.text.isNotEmpty) {
                          b.writeln(
                            '📝 ${formatDayMinutes(n.timeMin)} — ${n.text}',
                          );
                        }
                      }
                      Clipboard.setData(
                        ClipboardData(text: b.toString().trim()),
                      );
                      _snack('Сводка дня скопирована');
                    },
                  ),
                ));
              }
              children.add(const SizedBox(height: 14));
              return ListView(
                physics: const BouncingScrollPhysics(),
                children: children,
              );
            },
          );
        }

        Widget body;
        switch (t) {
          case 0:
            body = prepTab();
            break;
          case 1:
            body = capsuleTab();
            break;
          case 2:
            body = signalsTab();
            break;
          default:
            body = timeTab();
        }

        return Padding(
          padding: EdgeInsets.only(bottom: insets),
          child: Container(
            height: MediaQuery.sizeOf(ctx).height * .92,
            decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cat.color.withOpacity(.12),
                          border: Border.all(
                              color: cat.color.withOpacity(.4), width: 1.4),
                        ),
                        child: Center(
                          child: Text(e.emoji,
                              style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('СТУДИЯ ДАТЫ',
                                style: _caps(color: _Zal.sage, size: 7.5)),
                            const SizedBox(height: 2),
                            Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.4),
                            ),
                            Text(
                              '${date.day} ${_monthsGen[date.month - 1]} '
                                  '${date.year}',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded,
                            size: 20, color: _Zal.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        tabBtn(0, Icons.checklist_rounded, 'ПОДГОТОВКА'),
                        tabBtn(1, Icons.mail_rounded, 'КАПСУЛА'),
                        tabBtn(2, Icons.notifications_active_rounded,
                            'СИГНАЛЫ'),
                        tabBtn(3, Icons.history_rounded, 'МАШИНА ВРЕМЕНИ'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: _reduce ? 0 : 240),
                      child: KeyedSubtree(key: ValueKey(t), child: body),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
    capCtrl.dispose();
    if (mounted) setState(() {});
  }

  // ── студия: задача ──

  Widget _taskTile(
      ReminderEvent e,
      DateTime date,
      _PrepTask task,
      void Function(void Function()) setSheet,
      ) {
    final due = DateTime(date.year, date.month, date.day - task.offset);
    final dLeft = _calDays(due, DateTime.now());
    String chip;
    Color bg;
    Color fg;
    if (task.done) {
      chip = 'ГОТОВО';
      bg = _Zal.sageSoft;
      fg = _Zal.sage;
    } else if (dLeft < 0) {
      chip = 'ПРОСРОЧЕНО';
      bg = _Zal.rose.withOpacity(.16);
      fg = _Zal.rose;
    } else if (dLeft == 0) {
      chip = 'СЕГОДНЯ';
      bg = _Zal.lime;
      fg = _Zal.forest;
    } else if (dLeft <= 3) {
      chip = '$dLeft ДН';
      bg = _Zal.yellow.withOpacity(.18);
      fg = _Zal.gold;
    } else {
      chip = '$dLeft ДН';
      bg = _Zal.paperAlt;
      fg = _Zal.muted;
    }
    final plan = _planFor(e.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(11, 10, 6, 10),
      decoration: _surface(
          radius: 16, border: task.done ? _Zal.sage.withOpacity(.35) : null),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              _savePlan(
                e.id,
                _PrepPlan(
                  budget: plan.budget,
                  tasks: plan.tasks.map((x) {
                    return x.id == task.id
                        ? _PrepTask(
                      id: x.id,
                      title: x.title,
                      offset: x.offset,
                      cost: x.cost,
                      done: !x.done,
                    )
                        : x;
                  }).toList(),
                ),
              );
              setSheet(() {});
            },
            child: AnimatedContainer(
              duration: Duration(milliseconds: _reduce ? 0 : 220),
              curve: Curves.easeOutBack,
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.done ? _Zal.sage : _Zal.paper,
                border: Border.all(
                    color:
                    task.done ? _Zal.sage : _Zal.muted.withOpacity(.5),
                    width: 1.7),
              ),
              child: task.done
                  ? const Icon(Icons.check_rounded,
                  size: 17, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: task.done ? _Zal.muted : _Zal.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    decoration:
                    task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'дедлайн ${due.day} ${_monthsGen[due.month - 1]} · '
                      '${task.offset == 0 ? 'в день Х' : 'за ${task.offset} ${_plural(task.offset, 'день', 'дня', 'дней')}'}'
                      '${task.cost != null ? ' · ${_money(task.cost!)}' : ''}',
                  style:
                  GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
            child: Text(
              chip,
              style: GoogleFonts.inter(
                  color: fg,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .4),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                size: 17, color: _Zal.muted),
            color: _Zal.paper,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (v) {
              if (v == 'edit') _taskForm(e, task, setSheet);
              if (v == 'delete') {
                _savePlan(
                  e.id,
                  _PrepPlan(
                    budget: plan.budget,
                    tasks: plan.tasks.where((x) => x.id != task.id).toList(),
                  ),
                );
                setSheet(() {});
                _snack('Задача удалена');
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text('Изменить',
                    style:
                    GoogleFonts.inter(fontSize: 12, color: _Zal.ink)),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text('Удалить',
                    style:
                    GoogleFonts.inter(fontSize: 12, color: _Zal.rose)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _taskForm(
      ReminderEvent e,
      _PrepTask? editing,
      void Function(void Function()) parentSheet,
      ) async {
    final titleCtrl = TextEditingController(text: editing?.title ?? '');
    final costCtrl = TextEditingController(
        text: editing?.cost == null ? '' : editing!.cost!.round().toString());
    var offset = editing?.offset ?? 7;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: _SheetHandle()),
                  const SizedBox(height: 13),
                  Text(
                    editing == null ? 'Новая задача' : 'Изменить задачу',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: titleCtrl,
                    onChanged: (_) => setSheet(() {}),
                    style:
                    GoogleFonts.inter(color: _Zal.ink, fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Что сделать?',
                      hintStyle: GoogleFonts.inter(color: _Zal.muted),
                      filled: true,
                      fillColor: _Zal.paper,
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('ДЕДЛАЙН', style: _caps()),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final off in [14, 7, 3, 1, 0])
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheet(() => offset = off);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                              offset == off ? _Zal.forest : _Zal.paper,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: offset == off
                                      ? _Zal.forest
                                      : _Zal.line),
                            ),
                            child: Text(
                              off == 0 ? 'в день Х' : 'за $off дн',
                              style: GoogleFonts.inter(
                                  color:
                                  offset == off ? _Zal.lime : _Zal.ink,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: costCtrl,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    style:
                    GoogleFonts.inter(color: _Zal.ink, fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Стоимость, ₽ (необязательно)',
                      hintStyle: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 12.5),
                      filled: true,
                      fillColor: _Zal.paper,
                      contentPadding: const EdgeInsets.all(14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: titleCtrl.text.trim().isEmpty
                          ? null
                          : () {
                        HapticFeedback.lightImpact();
                        final cost = double.tryParse(
                            costCtrl.text.trim().replaceAll(',', '.'));
                        final plan = _planFor(e.id);
                        final task = _PrepTask(
                          id: editing?.id ??
                              't${DateTime.now().millisecondsSinceEpoch}',
                          title: titleCtrl.text.trim(),
                          offset: offset,
                          cost: cost,
                          done: editing?.done ?? false,
                        );
                        final tasks = editing == null
                            ? [...plan.tasks, task]
                            : plan.tasks
                            .map((x) => x.id == task.id ? task : x)
                            .toList();
                        _savePlan(
                          e.id,
                          _PrepPlan(budget: plan.budget, tasks: tasks),
                        );
                        Navigator.pop(ctx);
                        parentSheet(() {});
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _Zal.forest,
                        disabledBackgroundColor: _Zal.line,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: _Zal.muted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        'СОХРАНИТЬ',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w900,
                            fontSize: 10.5,
                            letterSpacing: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    costCtrl.dispose();
  }

  // ── студия: капсула ──

  Widget _infoCard(IconData icon, String title, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: _surface(radius: 16),
    child: Column(
      children: [
        Icon(icon, size: 30, color: _Zal.muted),
        const SizedBox(height: 10),
        Text(
          title,
          style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              color: _Zal.muted, fontSize: 11, height: 1.45),
        ),
      ],
    ),
  );

  Widget _composeCap(
      ReminderEvent e,
      DateTime target,
      int days,
      TextEditingController ctrl,
      void Function(void Function()) setSheet,
      ) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: _surface(radius: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('✉️', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ПИСЬМО СЕБЕ В БУДУЩЕЕ',
                        style: _caps(color: _Zal.sage),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Вскроется только ${target.day} '
                            '${_monthsGen[target.month - 1]} ${target.year}',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 6,
              onChanged: (_) => setSheet(() {}),
              style: GoogleFonts.inter(
                color: _Zal.ink,
                fontSize: 13.5,
                height: 1.55,
              ),
              decoration: InputDecoration(
                hintText: 'Привет, будущий я! Сейчас у меня…\n'
                    'К этой дате я хочу успеть…\n'
                    'И помни, что…',
                hintStyle: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 12.5,
                  height: 1.55,
                ),
                filled: true,
                fillColor: _Zal.paperAlt,
                contentPadding: const EdgeInsets.all(15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.lock_clock_rounded,
                  size: 14,
                  color: _Zal.gold,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Досрочно не открыть — печать снимется только в дату '
                        'события. Через $days '
                        '${_plural(days, 'день', 'дня', 'дней')}.',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: ctrl.text.trim().isEmpty
                    ? null
                    : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      backgroundColor: _Zal.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      title: Text(
                        'Запечатать письмо?',
                        style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      content: Text(
                        'Оно откроется только ${target.day} '
                            '${_monthsGen[target.month - 1]} ${target.year}. '
                            'Прочитать раньше не получится даже тебе.',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: Text(
                            'Ещё подумаю',
                            style: GoogleFonts.inter(color: _Zal.muted),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: Text(
                            'Запечатать 🔥',
                            style: GoogleFonts.inter(
                              color: _Zal.gold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  HapticFeedback.mediumImpact();
                  _sealCap(e.id, target, ctrl.text.trim());
                  ctrl.clear();
                  setSheet(() {});
                  _snack('Запечатано. Встретимся в дату события 🕯');
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _Zal.wax,
                  disabledBackgroundColor: _Zal.line,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: _Zal.muted,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  'ЗАПЕЧАТАТЬ 🔥',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _waxSeal(double size, {bool glowing = false}) => AnimatedBuilder(
    animation: _pulse,
    builder: (_, __) => SizedBox(
      width: size + 26,
      height: size + 26,
      child: CustomPaint(
        painter: _WaxPainter(_reduce ? .5 : _pulse.value, glowing),
      ),
    ),
  );

  Widget _lockedCap(_Cap cap, DateTime target, int days) {
    final sealed = DateTime.fromMillisecondsSinceEpoch(cap.sealedAt);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _surface(radius: 16, border: _Zal.wax.withOpacity(.35)),
      child: Column(
        children: [
          Text('ЗАПЕЧАТАНО', style: _caps(color: _Zal.wax, size: 9, sp: 2)),
          const SizedBox(height: 12),
          _waxSeal(96),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Opacity(
                opacity: .7,
                child: Column(
                  children: [
                    for (final w in [.92, .78, .88, .6])
                      FractionallySizedBox(
                        widthFactor: w,
                        child: Container(
                          height: 8,
                          margin: const EdgeInsets.only(bottom: 7),
                          decoration: BoxDecoration(
                              color: _Zal.line,
                              borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$days',
            style: GoogleFonts.manrope(
                color: _Zal.wax,
                fontSize: 44,
                fontWeight: FontWeight.w900,
                height: 1,
                letterSpacing: -1.5),
          ),
          Text(
            '${_plural(days, 'ДЕНЬ', 'ДНЯ', 'ДНЕЙ')} ДО ВСКРЫТИЯ',
            style: _caps(size: 8),
          ),
          const SizedBox(height: 10),
          Text(
            'запечатано ${sealed.day} ${_monthsGen[sealed.month - 1]} '
                '${sealed.year} · откроется ${target.day} '
                '${_monthsGen[target.month - 1]}',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
                color: _Zal.paperAlt,
                borderRadius: BorderRadius.circular(14)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_rounded, size: 15, color: _Zal.muted),
                const SizedBox(width: 7),
                Text(
                  'Печать держит слово',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _openableCap(
      ReminderEvent e,
      DateTime target,
      void Function(void Function()) setSheet,
      ) =>
      Container(
        padding: const EdgeInsets.all(18),
        decoration: _surface(radius: 16, border: _Zal.sage.withOpacity(.5)),
        child: Column(
          children: [
            Text('ПОРА ВСКРЫВАТЬ',
                style: _caps(color: _Zal.sage, size: 9, sp: 2)),
            const SizedBox(height: 12),
            _waxSeal(96, glowing: true),
            const SizedBox(height: 12),
            Text(
              'Дата настала. Письмо ждало тебя.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () {
                  _ConfettiBurst.fire(context);
                  _openCap(e.id, target);
                  setSheet(() {});
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _Zal.forest,
                  foregroundColor: _Zal.lime,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: Text(
                  'ВСКРЫТЬ КАПСУЛУ 🔓',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                      letterSpacing: 1),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _openedCap(ReminderEvent e, _Cap cap, VoidCallback newCapsule) {
    final sealed = DateTime.fromMillisecondsSinceEpoch(cap.sealedAt);
    final opened =
    DateTime.fromMillisecondsSinceEpoch(cap.openedAt ?? cap.opensAt);
    final waited = _calDays(opened, sealed);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _surface(radius: 16, border: _Zal.gold.withOpacity(.35)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📜', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ПИСЬМО ИЗ ПРОШЛОГО',
                        style: _caps(color: _Zal.gold)),
                    const SizedBox(height: 2),
                    Text(
                      'ждало тебя $waited '
                          '${_plural(waited, 'день', 'дня', 'дней')}',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: _Zal.paperAlt,
                borderRadius: BorderRadius.circular(14)),
            child: Text(
              cap.text,
              style: GoogleFonts.inter(
                  color: _Zal.ink, fontSize: 13.5, height: 1.65),
            ),
          ),
          const SizedBox(height: 9),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '— ты, ${sealed.day} ${_monthsGen[sealed.month - 1]} '
                  '${sealed.year}',
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 10.5,
                  fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  Icons.content_copy_rounded,
                  'Скопировать',
                  _Zal.sage,
                      () {
                    Clipboard.setData(ClipboardData(text: cap.text));
                    _snack('Письмо скопировано');
                  },
                ),
              ),
              if (e.yearly) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _actionBtn(
                    Icons.mail_rounded,
                    'Новая капсула',
                    _Zal.gold,
                    newCapsule,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(
      IconData icon, String label, Color color, VoidCallback onTap) =>
      Material(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _Zal.line)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      );

  // ── машина времени: загрузка ──

  Future<_PastDay> _loadPast(DateTime target) async {
    DayFeedProvider? feed;
    try {
      feed = context.read<DayFeedProvider>();
    } catch (_) {}
    if (feed == null) {
      return const _PastDay(
        providerFound: false,
        notesAvailable: false,
        segments: [],
        notes: [],
        photos: [],
      );
    }
    final key = dayKeyOf(target);
    List<DaySegment> segs = [];
    try {
      segs = (await feed.segmentsBetween(target, target))
          .where((s) => s.dayKey == key)
          .toList()
        ..sort((a, b) =>
            (a.effectiveStartMin ?? 0).compareTo(b.effectiveStartMin ?? 0));
    } catch (_) {}
    List<DayNote> notes = [];
    var notesOk = false;
    final dyn = feed as dynamic;
    Future<List<DayNote>?> probe(Future<dynamic> Function() f) async {
      try {
        final r = await f();
        if (r is List) {
          return r
              .whereType<DayNote>()
              .where((n) => n.dayKey == key)
              .toList();
        }
      } catch (_) {}
      return null;
    }

    var res = await probe(() => dyn.notesBetween(target, target));
    res ??= await probe(() => dyn.notesForDay(key));
    res ??= await probe(() => dyn.loadNotes(key));
    if (res != null) {
      notes = res..sort((a, b) => a.timeMin.compareTo(b.timeMin));
      notesOk = true;
    }
    final photos = <String>[];
    for (final n in notes) {
      final p = n.photoPath;
      if (p != null && p.isNotEmpty && await File(p).exists()) {
        photos.add(p);
      }
    }
    return _PastDay(
      providerFound: true,
      notesAvailable: notesOk,
      segments: segs,
      notes: notes,
      photos: photos,
    );
  }

  // ---------- ADD / EDIT ----------

  Future<void> _editSheet(ReminderEvent? editing) async {
    HapticFeedback.selectionClick();
    final titleCtrl = TextEditingController(text: editing?.title ?? '');
    final noteCtrl = TextEditingController(text: editing?.note ?? '');
    var emoji = editing?.emoji ?? '🎂';
    var cat = editing?.cat ?? 'personal';
    if (!_customCats.contains(cat)) cat = 'personal';
    var date = editing?.date ?? DateTime.now();
    var yearly = editing?.yearly ?? true;
    var important = editing != null && _important.contains(editing.id);
    const emojis = [
      '🎂', '🎉', '💍', '❤️', '✈️', '🏠', '🎓', '💼', '🏆', '🎁',
      '🌸', '⭐', '🎄', '🥂', '👶', '🐾', '🚗', '📅', '🎯', '🕊️',
      '🌊', '🔥', '🍀', '🎈',
    ];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final insets = MediaQuery.of(ctx).viewInsets.bottom;
        final canSave = titleCtrl.text.trim().isNotEmpty;
        return Padding(
          padding: EdgeInsets.only(bottom: insets),
          child: Container(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * .92),
            decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          editing == null ? 'Новая дата' : 'Изменить дату',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.5),
                        ),
                      ),
                      Text(emoji, style: const TextStyle(fontSize: 26)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: titleCtrl,
                            onChanged: (_) => setSheet(() {}),
                            style: GoogleFonts.inter(
                                color: _Zal.ink, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Например: День рождения мамы',
                              hintStyle:
                              GoogleFonts.inter(color: _Zal.muted),
                              filled: true,
                              fillColor: _Zal.paper,
                              contentPadding: const EdgeInsets.all(15),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text('ЭМОДЗИ', style: _caps()),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final em in emojis)
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setSheet(() => emoji = em);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 180),
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: emoji == em
                                          ? _Zal.lime
                                          : _Zal.paper,
                                      borderRadius:
                                      BorderRadius.circular(11),
                                      border: Border.all(
                                          color: emoji == em
                                              ? _Zal.sage
                                              : _Zal.line,
                                          width: emoji == em ? 1.6 : 1),
                                    ),
                                    child: Center(
                                      child: Text(em,
                                          style: const TextStyle(
                                              fontSize: 18)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text('КАТЕГОРИЯ', style: _caps()),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final key in _customCats)
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setSheet(() => cat = key);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 9),
                                    decoration: BoxDecoration(
                                      color: cat == key
                                          ? _Zal.forest
                                          : _Zal.paper,
                                      borderRadius:
                                      BorderRadius.circular(11),
                                      border: Border.all(
                                          color: cat == key
                                              ? _Zal.forest
                                              : _Zal.line),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                              color: _cats[key]!.color,
                                              shape: BoxShape.circle),
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          _cats[key]!.label,
                                          style: GoogleFonts.inter(
                                              color: cat == key
                                                  ? _Zal.lime
                                                  : _Zal.ink,
                                              fontSize: 11,
                                              fontWeight:
                                              FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text('ДАТА', style: _caps()),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              _quickDate('Сегодня', DateTime.now(), date,
                                      (d) => setSheet(() => date = d)),
                              _quickDate(
                                  'Через неделю',
                                  DateTime.now()
                                      .add(const Duration(days: 7)),
                                  date,
                                      (d) => setSheet(() => date = d)),
                              _quickDate(
                                  'Новый год',
                                  DateTime(DateTime.now().year + 1, 1, 1),
                                  date,
                                      (d) => setSheet(() => date = d)),
                            ],
                          ),
                          const SizedBox(height: 9),
                          _MiniCalendar(
                            key: ValueKey(
                                '${date.year}-${date.month}-${date.day}'),
                            selected: date,
                            onChanged: (d) => setSheet(() => date = d),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 6),
                            decoration: _surface(radius: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.repeat_rounded,
                                    size: 16, color: _Zal.sage),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'Повторять каждый год',
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Switch(
                                  value: yearly,
                                  activeColor: _Zal.sage,
                                  onChanged: (v) =>
                                      setSheet(() => yearly = v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setSheet(() => important = !important);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 13, vertical: 13),
                              decoration: _surface(
                                  radius: 14,
                                  border: important
                                      ? _Zal.gold.withOpacity(.5)
                                      : null),
                              child: Row(
                                children: [
                                  Icon(
                                      important
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 18,
                                      color: important
                                          ? _Zal.gold
                                          : _Zal.muted),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Важное — показывать всегда',
                                      style: GoogleFonts.inter(
                                          color: _Zal.ink,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (important)
                                    Text('ВКЛ',
                                        style: _caps(
                                            color: _Zal.gold, size: 8)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: noteCtrl,
                            maxLines: 2,
                            style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 12.5,
                                height: 1.4),
                            decoration: InputDecoration(
                              hintText:
                              'Заметка: что подготовить, кого позвать…',
                              hintStyle: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 12),
                              filled: true,
                              fillColor: _Zal.paper,
                              contentPadding: const EdgeInsets.all(14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: canSave
                          ? () {
                        HapticFeedback.lightImpact();
                        final now = DateTime.now();
                        final ev = ReminderEvent(
                          id: editing?.id ??
                              'c_${now.millisecondsSinceEpoch}',
                          title: titleCtrl.text.trim(),
                          emoji: emoji,
                          cat: cat,
                          date: DateTime(
                              date.year, date.month, date.day),
                          yearly: yearly,
                          custom: true,
                          note: noteCtrl.text.trim().isEmpty
                              ? null
                              : noteCtrl.text.trim(),
                          createdAt: editing?.createdAt ??
                              now.millisecondsSinceEpoch,
                        );
                        _upsert(ev);
                        _setStar(ev.id, important);
                        Navigator.pop(ctx);
                        _snack(editing == null
                            ? 'Дата добавлена в орбиту ✨'
                            : 'Дата обновлена');
                      }
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _Zal.forest,
                        disabledBackgroundColor: _Zal.line,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: _Zal.muted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      child: Text(
                        editing == null
                            ? 'ДОБАВИТЬ В ОРБИТУ'
                            : 'СОХРАНИТЬ',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
    titleCtrl.dispose();
    noteCtrl.dispose();
  }

  Widget _quickDate(
      String label, DateTime d, DateTime selected, ValueChanged<DateTime> onTap) {
    final active = d.year == selected.year &&
        d.month == selected.month &&
        d.day == selected.day;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(DateTime(d.year, d.month, d.day));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _Zal.lime : _Zal.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? _Zal.sage : _Zal.line),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
              color: _Zal.forest,
              fontSize: 10.5,
              fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  // ---------- BUILD ----------

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: _Zal.canvas,
        body: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: _Zal.sage),
          ),
        ),
      );
    }
    final now = DateTime.now();
    final occs = _occurrencesFor(_custom, now, sky: _skyOn);
    final future = occs.where((o) => o.days >= 0).toList()
      ..sort((a, b) => a.days != b.days
          ? a.days.compareTo(b.days)
          : a.e.title.compareTo(b.e.title));
    final hero = future.first;
    final next = future.skip(1).take(8).toList();
    final soon =
    future.where((o) => o.days >= 1 && o.days <= 7).take(3).toList();
    final starred = occs
        .where((o) => _important.contains(o.e.id) && o.days >= 0)
        .toList()
      ..sort((a, b) => a.days.compareTo(b.days));
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _Zal.canvas,
        systemStatusBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FloatingActionButton(
            onPressed: () => _editSheet(null),
            backgroundColor: _Zal.forest,
            foregroundColor: Colors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19)),
            child: const Icon(Icons.add_rounded, size: 27),
          ),
        ),
        body: RawScrollbar(
          controller: _mainScroll,
          thickness: 5,
          radius: const Radius.circular(8),
          thumbColor: _Zal.sage.withOpacity(.5),
          child: ListView(
            controller: _mainScroll,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.fromLTRB(0, topInset, 0, 120),
            children: [
              _header(occs),
              if (soon.isNotEmpty)
                _Reveal(delay: 0, reduce: _reduce, child: _peek(soon)),
              _Reveal(delay: 70, reduce: _reduce, child: _hero(hero)),
              if (starred.isNotEmpty)
                _Reveal(
                    delay: 140,
                    reduce: _reduce,
                    child: _importantBand(starred)),
              if (next.isNotEmpty)
                _Reveal(
                    delay: 210,
                    reduce: _reduce,
                    child: _nextStrip(next)),
              _Reveal(
                  delay: 280,
                  reduce: _reduce,
                  child: _orbit(future, hero, now)),
              _controls(occs),
              _list(occs),
              _addCta(),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// БАННЕР ДЛЯ ГЛАВНОГО ЭКРАНА
// ============================================================

class RemindersPeekBanner extends StatefulWidget {
  const RemindersPeekBanner({super.key});
  @override
  State<RemindersPeekBanner> createState() => _RemindersPeekBannerState();
}

class _RemindersPeekBannerState extends State<RemindersPeekBanner> {
  late final Future<List<_Occ>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_Occ>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    List<ReminderEvent> custom = [];
    try {
      final raw = prefs.getString(_kCustom);
      if (raw != null) {
        custom = (jsonDecode(raw) as List)
            .map((j) => ReminderEvent.fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    final occs = _occurrencesFor(custom, DateTime.now())
        .where((o) => o.days >= 0)
        .toList()
      ..sort((a, b) => a.days.compareTo(b.days));
    return occs.take(3).toList();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_Occ>>(
    future: _future,
    builder: (ctx, snap) {
      if (!snap.hasData || snap.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final items = snap.data!;
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const RemindersScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.lime, _Zal.sageSoft],
            ),
            border: Border.all(color: _Zal.sage.withOpacity(.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                    color: _Zal.forest, shape: BoxShape.circle),
                child: Center(
                  child: Text(items.first.e.emoji,
                      style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'БЛИЖАЙШИЕ ДАТЫ',
                      style: GoogleFonts.inter(
                          color: _Zal.forest,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      items
                          .map((o) =>
                      '${o.e.title} — ${o.days == 0 ? 'сегодня 🎉' : o.days == 1 ? 'завтра' : '${o.days} дн'}')
                          .join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 10.5,
                          height: 1.3,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: _Zal.forest),
            ],
          ),
        ),
      );
    },
  );
}

// ============================================================
// МИНИ-КАЛЕНДАРЬ
// ============================================================

class _MiniCalendar extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  const _MiniCalendar(
      {super.key, required this.selected, required this.onChanged});
  @override
  State<_MiniCalendar> createState() => _MiniCalendarState();
}

class _MiniCalendarState extends State<_MiniCalendar> {
  late int _y;
  late int _m;

  @override
  void initState() {
    super.initState();
    _y = widget.selected.year;
    _m = widget.selected.month;
  }

  void _shift(int months) {
    HapticFeedback.selectionClick();
    setState(() {
      final t = _m - 1 + months;
      _y += t ~/ 12;
      _m = (t % 12 + 12) % 12 + 1;
      if (t < 0 && t % 12 != 0) _y -= 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final first = DateTime(_y, _m, 1);
    final days = DateTime(_y, _m + 1, 0).day;
    final offset = first.weekday - 1;
    final rows = ((offset + days) / 7).ceil();

    Widget nav(IconData icon, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(icon, size: 18, color: _Zal.sage),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              nav(Icons.keyboard_double_arrow_left_rounded,
                      () => _shift(-12)),
              nav(Icons.chevron_left_rounded, () => _shift(-1)),
              Expanded(
                child: Center(
                  child: Text(
                    '${_monthsNom[_m - 1]} · $_y',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              nav(Icons.chevron_right_rounded, () => _shift(1)),
              nav(Icons.keyboard_double_arrow_right_rounded,
                      () => _shift(12)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in _weekShort)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: rows * 36.0,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7),
              itemCount: rows * 7,
              itemBuilder: (_, i) {
                final day = i - offset + 1;
                if (day < 1 || day > days) return const SizedBox();
                final d = DateTime(_y, _m, day);
                final sel = d.year == widget.selected.year &&
                    d.month == widget.selected.month &&
                    d.day == widget.selected.day;
                final today = d.year == now.year &&
                    d.month == now.month &&
                    d.day == now.day;
                final weekend = d.weekday >= 6;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onChanged(d);
                  },
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? _Zal.forest : Colors.transparent,
                        shape: BoxShape.circle,
                        border: today && !sel
                            ? Border.all(
                            color: _Zal.sage.withOpacity(.5))
                            : null,
                      ),
                      child: Text(
                        '$day',
                        style: GoogleFonts.inter(
                            color: sel
                                ? _Zal.lime
                                : (weekend ? _Zal.rose : _Zal.ink),
                            fontSize: 11.5,
                            fontWeight:
                            sel ? FontWeight.w900 : FontWeight.w600),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// БЮДЖЕТ
// ============================================================

class _BudgetField extends StatefulWidget {
  final double initial;
  final ValueChanged<double> onChanged;
  const _BudgetField(
      {super.key, required this.initial, required this.onChanged});
  @override
  State<_BudgetField> createState() => _BudgetFieldState();
}

class _BudgetFieldState extends State<_BudgetField> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(
        text: widget.initial > 0 ? widget.initial.round().toString() : '');
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 118,
    child: TextField(
      controller: _c,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.right,
      style: GoogleFonts.manrope(
          color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900),
      onChanged: (v) =>
          widget.onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
      decoration: InputDecoration(
        hintText: '0 ₽',
        hintStyle:
        GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
        isDense: true,
        filled: true,
        fillColor: _Zal.paperAlt,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

// ============================================================
// КОНФЕТТИ
// ============================================================

class _ConfettiBurst {
  static void fire(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    HapticFeedback.heavyImpact();
    if (reduce) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late OverlayEntry entry;
    entry = OverlayEntry(
        builder: (_) => _ConfettiAnim(onDone: () => entry.remove()));
    overlay.insert(entry);
  }
}

class _ConfettiAnim extends StatefulWidget {
  final VoidCallback onDone;
  const _ConfettiAnim({required this.onDone});
  @override
  State<_ConfettiAnim> createState() => _ConfettiAnimState();
}

class _ConfettiAnimState extends State<_ConfettiAnim>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && !_done) {
          _done = true;
          widget.onDone();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.expand(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) =>
            CustomPaint(painter: _ConfettiPainter(_c.value, 42)),
      ),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final int seed;
  _ConfettiPainter(this.t, this.seed);

  static const colors = [
    _Zal.lime, _Zal.rose, _Zal.blue, _Zal.yellow,
    _Zal.sage, _Zal.gold, _Zal.sky, Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final rnd = math.Random(seed);
    for (var i = 0; i < 80; i++) {
      final x0 = rnd.nextDouble();
      final sp = .55 + rnd.nextDouble() * .7;
      final ph = rnd.nextDouble() * 2 * math.pi;
      final sz = 3.5 + rnd.nextDouble() * 4.5;
      final sway = 18 + rnd.nextDouble() * 34;
      final spin = rnd.nextDouble() * 6 - 3;
      final y = -30 + (size.height + 90) * t * sp;
      final x = x0 * size.width + math.sin(t * 2 * math.pi * 1.6 + ph) * sway;
      final col = colors[i % colors.length]
          .withOpacity(((1 - t) * .95).clamp(0.0, 1.0));
      if (i % 5 == 0) {
        canvas.drawCircle(Offset(x, y), sz * .45, Paint()..color = col);
      } else {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(t * spin * math.pi + ph);
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: sz, height: sz * 1.7),
          Paint()..color = col,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ============================================================
// PAINTERS
// ============================================================

class _FestPainter extends CustomPainter {
  final int seed;
  final double t;
  final String mode;
  _FestPainter({required this.seed, required this.t, required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final n = mode == 'confetti' ? 40 : 24;
    const confetti = [
      _Zal.lime, _Zal.rose, _Zal.blue, _Zal.yellow, _Zal.sage, Colors.white,
    ];
    for (var i = 0; i < n; i++) {
      final bx = rnd.nextDouble();
      final by = rnd.nextDouble();
      final sp = .4 + rnd.nextDouble() * .8;
      final sz = 1.2 + rnd.nextDouble() * 2.2;
      final ph = rnd.nextDouble() * 2 * math.pi;
      final fall = (mode == 'spark' || mode == 'stars') ? .16 : 1.0;
      final y = ((by + t * sp * fall) % 1.0) * size.height;
      final x = bx * size.width +
          math.sin(t * 2 * math.pi + ph) * (mode == 'snow' ? 8 : 4);
      if (mode == 'snow') {
        canvas.drawCircle(
          Offset(x, y),
          sz,
          Paint()..color = Colors.white.withOpacity(.22 + .3 * rnd.nextDouble()),
        );
      } else if (mode == 'stars') {
        final a = .2 + .45 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 2 + ph));
        final col = [Colors.white, _Zal.lime, const Color(0xFFB9C4FF)][i % 3];
        canvas.drawCircle(
            Offset(x, y), sz * .7, Paint()..color = col.withOpacity(a));
        if (i % 4 == 0) {
          final p = Paint()
            ..color = col.withOpacity(a * .7)
            ..strokeWidth = .8;
          canvas.drawLine(
              Offset(x - sz * 2.2, y), Offset(x + sz * 2.2, y), p);
          canvas.drawLine(
              Offset(x, y - sz * 2.2), Offset(x, y + sz * 2.2), p);
        }
      } else if (mode == 'spark') {
        final a = .18 + .3 * (0.5 + 0.5 * math.sin(t * 2 * math.pi + ph));
        final col = [_Zal.lime, _Zal.gold, Colors.white][i % 3];
        final p = Path()
          ..moveTo(x, y - sz * 2)
          ..lineTo(x + sz, y)
          ..lineTo(x, y + sz * 2)
          ..lineTo(x - sz, y)
          ..close();
        canvas.drawPath(p, Paint()..color = col.withOpacity(a));
      } else {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(t * 4 * math.pi + ph);
        canvas.drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: sz * 2, height: sz * 3.4),
          Paint()..color = confetti[i % confetti.length].withOpacity(.75),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_FestPainter old) =>
      old.t != t || old.seed != seed || old.mode != mode;
}

class _RingPainter extends CustomPainter {
  final double frac;
  final Color color;
  _RingPainter(this.frac, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: size.width / 2 - 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = _Zal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    if (frac <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * frac.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color.withOpacity(.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.frac != frac || old.color != color;
}

class _ODot {
  final Offset p;
  final Color c;
  final bool star;
  final _Occ o;
  const _ODot(this.p, this.c, this.star, this.o);
}

class _OrbitPainter extends CustomPainter {
  final List<_ODot> dots;
  final double todayA;
  final double heroA;
  final double t;
  final double size;
  _OrbitPainter({
    required this.dots,
    required this.todayA,
    required this.heroA,
    required this.t,
    required this.size,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final R = size / 2 - 30;
    final rect = Rect.fromCircle(center: c, radius: R);
    const season = [
      _Zal.blue, _Zal.blue, _Zal.sage, _Zal.sage, _Zal.sage, _Zal.lime,
      _Zal.lime, _Zal.lime, _Zal.peach, _Zal.peach, _Zal.peach, _Zal.blue,
    ];
    for (var m = 0; m < 12; m++) {
      canvas.drawArc(
        rect,
        (m / 12) * 2 * math.pi - math.pi / 2 + .015,
        2 * math.pi / 12 - .03,
        false,
        Paint()
          ..color = season[m].withOpacity(.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      final a = ((m + .5) / 12) * 2 * math.pi - math.pi / 2;
      final lp = c + Offset(math.cos(a), math.sin(a)) * (R + 17);
      final tp = TextPainter(
        text: TextSpan(
          text: _monthsShort[m],
          style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 6.5,
              fontWeight: FontWeight.w900,
              letterSpacing: .5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, lp - Offset(tp.width / 2, tp.height / 2));
    }
    final sweep = (heroA - todayA + 2 * math.pi) % (2 * math.pi);
    if (sweep > .02) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: R - 11),
        todayA,
        sweep,
        false,
        Paint()
          ..color = _Zal.sage.withOpacity(.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
    final inner = R - 22;
    for (var i = 0; i < 48; i++) {
      final a = (i / 48) * 2 * math.pi + t * .12;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * inner,
        .7,
        Paint()..color = _Zal.line,
      );
    }
    final tip = c + Offset(math.cos(todayA), math.sin(todayA)) * (R + 5);
    canvas.drawLine(
      c + Offset(math.cos(todayA), math.sin(todayA)) * (R - 26),
      tip,
      Paint()
        ..color = _Zal.forest
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
        tip, 6 + t * 3, Paint()..color = _Zal.sage.withOpacity(.28 - t * .14));
    canvas.drawCircle(tip, 4, Paint()..color = _Zal.lime);
    canvas.drawCircle(
      tip,
      4,
      Paint()
        ..color = _Zal.forest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    for (final d in dots) {
      canvas.drawCircle(
          d.p, d.star ? 5.5 : 4.2, Paint()..color = d.c.withOpacity(.95));
      canvas.drawCircle(
        d.p,
        d.star ? 5.5 : 4.2,
        Paint()
          ..color = _Zal.paper
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      if (d.star) {
        canvas.drawCircle(
          d.p,
          8.5,
          Paint()
            ..color = _Zal.gold.withOpacity(.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.t != t ||
          old.todayA != todayA ||
          old.heroA != heroA ||
          !identical(old.dots, dots);
}

class _WaxPainter extends CustomPainter {
  final double t;
  final bool glowing;
  _WaxPainter(this.t, this.glowing);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 13;
    if (glowing) {
      canvas.drawCircle(
          c, r + 8 + t * 5, Paint()..color = _Zal.sage.withOpacity(.22 - t * .12));
    }
    final rnd = math.Random(7);
    final blob = Path();
    for (var i = 0; i <= 24; i++) {
      final a = i / 24 * 2 * math.pi;
      final rr = r * (0.94 + rnd.nextDouble() * 0.1);
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? blob.moveTo(p.dx, p.dy) : blob.lineTo(p.dx, p.dy);
    }
    blob.close();
    canvas.drawShadow(blob, const Color(0xFF344333), 3, false);
    canvas.drawPath(
      blob,
      Paint()
        ..shader = ui.Gradient.radial(
          c - Offset(r * .3, r * .3),
          r * 1.7,
          [_Zal.wax, _Zal.waxDark],
        ),
    );
    canvas.drawCircle(
      c,
      r * .68,
      Paint()
        ..color = _Zal.gold.withOpacity(.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: '✉',
        style: TextStyle(fontSize: 30, color: Color(0xFFF3D9B8)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    for (var i = 0; i < 36; i++) {
      final a = i / 36 * 2 * math.pi + t * .35;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r + 9),
        .9,
        Paint()..color = (glowing ? _Zal.sage : _Zal.wax).withOpacity(.5),
      );
    }
  }

  @override
  bool shouldRepaint(_WaxPainter old) =>
      old.t != t || old.glowing != glowing;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final l = math.min(6.0, metric.length - d);
        canvas.drawPath(metric.extractPath(d, d + l), paint);
        d += l + 4;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

// ============================================================
// СЛУЖЕБНЫЕ ВИДЖЕТЫ
// ============================================================

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 4,
    decoration: BoxDecoration(
        color: _Zal.line, borderRadius: BorderRadius.circular(5)),
  );
}

class _Reveal extends StatefulWidget {
  final Widget child;
  final int delay;
  final bool reduce;
  const _Reveal(
      {required this.child, required this.delay, required this.reduce});
  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: widget.reduce ? 0 : 480));
    _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    if (widget.reduce) {
      _c.value = 1;
    } else {
      Future.delayed(Duration(milliseconds: widget.delay), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: SlideTransition(
      position: Tween<Offset>(
          begin: const Offset(0, .05), end: Offset.zero)
          .animate(_a),
      child: widget.child,
    ),
  );
}

// ============================================================
// ПУБЛИЧНЫЙ API — для иконки-взрыва и баннера на главном
// ============================================================

class ReminderUpcoming {
  final ReminderEvent event;
  final DateTime date;
  final int days;
  final bool important;

  const ReminderUpcoming({
    required this.event,
    required this.date,
    required this.days,
    required this.important,
  });

  String get id => event.id;
  String get title => event.title;
  String get emoji => event.emoji;
  bool get custom => event.custom;
  bool get yearly => event.yearly;
  bool get isToday => days == 0;
  Color get color => _cats[event.cat]?.color ?? const Color(0xFF5C9975);
  String get categoryLabel => _cats[event.cat]?.label ?? 'Другое';
  String get greeting => _greetingFor(event);
}

class RemindersApi {
  static Future<List<ReminderUpcoming>> upcoming({int limit = 8}) async {
    final prefs = await SharedPreferences.getInstance();
    List<ReminderEvent> custom = [];
    try {
      final raw = prefs.getString(_kCustom);
      if (raw != null) {
        custom = (jsonDecode(raw) as List)
            .map((j) => ReminderEvent.fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    final important = (prefs.getStringList(_kImportant) ?? []).toSet();
    final sky = prefs.getBool(_kSky) ?? true;
    final occs = _occurrencesFor(custom, DateTime.now(), sky: sky)
        .where((o) => o.days >= 0)
        .toList()
      ..sort((a, b) => a.days != b.days
          ? a.days.compareTo(b.days)
          : a.e.title.compareTo(b.e.title));
    return occs
        .take(limit)
        .map((o) => ReminderUpcoming(
      event: o.e,
      date: o.date,
      days: o.days,
      important: important.contains(o.e.id),
    ))
        .toList();
  }

  static Future<int> soonCount({int within = 7}) async {
    final all = await upcoming(limit: 64);
    return all.where((e) => e.days >= 0 && e.days <= within).length;
  }

  static Future<void> setImportant(String id, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_kImportant) ?? []).toSet();
    value ? set.add(id) : set.remove(id);
    await prefs.setStringList(_kImportant, set.toList());
  }
}
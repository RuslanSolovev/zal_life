// Точный будильник и напоминания Ленты дня.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
// ignore: misspelled_identifier
import 'package:timezone/data/latest_all.dart' as tzData;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../database/day_feed_database.dart';
import '../models/day_reminder.dart';

const _kWakeId = 'wake_alarm';
const _kBedtimeId = 'bedtime_reminder';
const _kChannelAlarm = 'day_alarm';
const _kChannelRemind = 'day_remind';

class DayAlarmService extends ChangeNotifier {
  static final DayAlarmService instance = DayAlarmService._();
  DayAlarmService._();

  final DayFeedDatabase _db = DayFeedDatabase();
  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();
  final Uuid _uuid = const Uuid();

  bool _ready = false;
  bool _exactAllowed = true;
  String _dayKey = '';
  List<DayReminder> _all = [];

  bool get ready => _ready;
  bool get exactAllowed => _exactAllowed;
  DayReminder? get wakeAlarm =>
      _all.where((r) => r.kind == ReminderKind.wake).isEmpty
          ? null
          : _all.firstWhere((r) => r.kind == ReminderKind.wake);
  DayReminder? get bedtime =>
      _all.where((r) => r.kind == ReminderKind.bedtime).isEmpty
          ? null
          : _all.firstWhere((r) => r.kind == ReminderKind.bedtime);
  List<DayReminder> get dayReminders => _all
      .where((r) => r.kind == ReminderKind.custom && r.dayKey == _dayKey)
      .toList()
    ..sort((a, b) => a.timeMin.compareTo(b.timeMin));

  // ═══ INIT ═══
  Future<void> init() async {
    if (_ready) return;
    try {
      tzData.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        try {
          tz.setLocalLocation(tz.getLocation('Europe/Moscow'));
        } catch (_) {
          tz.setLocalLocation(tz.getLocation('UTC'));
        }
      }

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(settings,
          onDidReceiveNotificationResponse: _onResponse);

      await _plugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      _ready = true;
      await _refreshExact();
      await _rescheduleAll();
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ DayAlarmService.init: $e');
    }
  }

  Future<void> _refreshExact() async {
    try {
      _exactAllowed = await Permission.scheduleExactAlarm.isGranted;
    } catch (_) {
      _exactAllowed = true;
    }
  }

  Future<void> ensureExactPermission() async {
    try {
      final status = await Permission.scheduleExactAlarm.request();
      _exactAllowed = status.isGranted;
      if (_exactAllowed) await _rescheduleAll();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadDay(String dayKey) async {
    _dayKey = dayKey;
    final rows = await _db.query('day_reminders');
    _all = rows.map(DayReminder.fromMap).toList();
    notifyListeners();
  }

  // ═══ ДЕТАЛИ УВЕДОМЛЕНИЙ ═══
  AndroidNotificationDetails get _alarmDetails =>
      const AndroidNotificationDetails(
        _kChannelAlarm,
        'Будильник Ленты дня',
        channelDescription: 'Точный будильник подъёма и тесты',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(''),
        actions: [
          AndroidNotificationAction('alarm_dismiss', 'Встать',
              showsUserInterface: true),
          AndroidNotificationAction('alarm_snooze', 'Ещё 9 мин',
              showsUserInterface: true),
        ],
      );

  AndroidNotificationDetails get _remindDetails =>
      const AndroidNotificationDetails(
        _kChannelRemind,
        'Напоминания дня',
        channelDescription: 'Отбой и напоминания к отрезкам дня',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      );

  NotificationDetails _details(bool alarm) => NotificationDetails(
    android: alarm ? _alarmDetails : _remindDetails,
    iOS: const DarwinNotificationDetails(),
  );

  // ═══ ВРЕМЯ ═══
  tz.TZDateTime _nextTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    var delta = (weekday - t.weekday) % 7;
    if (delta < 0) delta += 7;
    t = t.add(Duration(days: delta));
    if (!t.isAfter(now)) t = t.add(const Duration(days: 7));
    return t;
  }

  tz.TZDateTime _atDate(String dayKey, int timeMin) {
    final p = dayKey.split('-');
    final h = (timeMin % 1440) ~/ 60;
    final m = timeMin % 60;
    final base = tz.TZDateTime(
        tz.local, int.parse(p[0]), int.parse(p[1]), int.parse(p[2]), h, m);
    return timeMin >= 1440 ? base.add(const Duration(days: 1)) : base;
  }

  AndroidScheduleMode get _mode => _exactAllowed
      ? AndroidScheduleMode.alarmClock
      : AndroidScheduleMode.exactAllowWhileIdle;

  // ═══ ПЛАНИРОВАНИЕ ═══
  Future<void> _scheduleWake(DayReminder r) async {
    for (int wd = 1; wd <= 7; wd++) {
      final id = 1100 + wd;
      await _plugin.cancel(id);
      if (!r.enabled || !r.weekdays.contains(wd)) continue;
      final when =
      _nextWeekdayTime(wd, (r.timeMin % 1440) ~/ 60, r.timeMin % 60);
      await _plugin.zonedSchedule(
        id,
        'Подъём',
        r.title,
        when,
        _details(true),
        androidScheduleMode: _mode,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'wake',
      );
    }
  }

  Future<void> _scheduleBedtime(DayReminder r) async {
    await _plugin.cancel(1900);
    if (!r.enabled) return;
    await _plugin.zonedSchedule(
      1900,
      'Пора готовиться ко сну',
      r.title,
      _nextTime((r.timeMin % 1440) ~/ 60, r.timeMin % 60),
      _details(false),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'bedtime',
    );
  }

  Future<void> _scheduleCustom(DayReminder r) async {
    await _plugin.cancel(r.notificationId);
    if (!r.enabled || r.dayKey == null) return;
    final when = _atDate(r.dayKey!, r.timeMin);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      r.notificationId,
      'Лента дня',
      r.title,
      when,
      _details(false),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'custom:${r.id}',
    );
  }

  Future<void> _rescheduleAll() async {
    if (!_ready) return;
    for (final r in _all) {
      switch (r.kind) {
        case ReminderKind.wake:
          await _scheduleWake(r);
          break;
        case ReminderKind.bedtime:
          await _scheduleBedtime(r);
          break;
        case ReminderKind.custom:
          await _scheduleCustom(r);
          break;
      }
    }
  }

  // ═══ ПУБЛИЧНОЕ API ═══
  Future<void> setWakeAlarm({
    required int timeMin,
    required List<int> weekdays,
    required bool enabled,
  }) async {
    final existing = wakeAlarm;
    final row = existing ??
        DayReminder(
            id: _kWakeId,
            timeMin: timeMin,
            title: 'Новый день начинается',
            kind: ReminderKind.wake,
            notificationId: 1100);
    final updated = row.copyWith(
        timeMin: timeMin, weekdays: weekdays, enabled: enabled);
    await _db.insert('day_reminders', updated.toMap());
    final i = _all.indexWhere((r) => r.id == updated.id);
    i == -1 ? _all.add(updated) : _all[i] = updated;
    await _scheduleWake(updated);
    notifyListeners();
  }

  Future<void> setBedtime({required int timeMin, required bool enabled}) async {
    final existing = bedtime;
    final row = existing ??
        DayReminder(
            id: _kBedtimeId,
            timeMin: timeMin,
            title: 'Экран в сторону — восстановление важнее',
            kind: ReminderKind.bedtime,
            notificationId: 1900);
    final updated = row.copyWith(timeMin: timeMin, enabled: enabled);
    await _db.insert('day_reminders', updated.toMap());
    final i = _all.indexWhere((r) => r.id == updated.id);
    i == -1 ? _all.add(updated) : _all[i] = updated;
    await _scheduleBedtime(updated);
    notifyListeners();
  }

  Future<void> addReminder({
    required String dayKey,
    required int timeMin,
    required String title,
  }) async {
    final reminder = DayReminder(
      id: _uuid.v4(),
      dayKey: dayKey,
      timeMin: timeMin,
      title: title,
      kind: ReminderKind.custom,
      notificationId: 2000 + (DateTime.now().microsecondsSinceEpoch % 80000),
    );
    await _db.insert('day_reminders', reminder.toMap());
    _all.add(reminder);
    await _scheduleCustom(reminder);
    notifyListeners();
  }

  Future<void> removeReminder(String id) async {
    final i = _all.indexWhere((r) => r.id == id);
    if (i == -1) return;
    final r = _all[i];
    if (r.kind == ReminderKind.wake) {
      for (int wd = 1; wd <= 7; wd++) {
        await _plugin.cancel(1100 + wd);
      }
    } else if (r.kind == ReminderKind.bedtime) {
      await _plugin.cancel(1900);
    } else {
      await _plugin.cancel(r.notificationId);
    }
    await _db.delete('day_reminders', where: 'id = ?', whereArgs: [id]);
    _all.removeAt(i);
    notifyListeners();
  }

  Future<void> testAlarm() async {
    if (!_ready) await init();
    final when = tz.TZDateTime.now(tz.local).add(const Duration(minutes: 2));
    await _plugin.zonedSchedule(
      9999,
      'Тест будильника',
      'Если ты это видишь и слышишь — точный будильник работает',
      when,
      _details(true),
      androidScheduleMode: _mode,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'test',
    );
    notifyListeners();
  }

  // ═══ ОТВЕТЫ НА УВЕДОМЛЕНИЯ ═══
  void _onResponse(NotificationResponse response) {
    switch (response.actionId) {
      case 'alarm_snooze':
        final when =
        tz.TZDateTime.now(tz.local).add(const Duration(minutes: 9));
        _plugin.zonedSchedule(
          9500,
          'Ещё 9 минут',
          'Досыпаешь — будильник вернётся',
          when,
          _details(true),
          androidScheduleMode: _mode,
          uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'snooze',
        );
        break;
      case 'alarm_dismiss':
      default:
        break;
    }
  }
}
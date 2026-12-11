// ZAL LIFE — Лента дня. v4: day_templates (шаблоны дней).
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DayFeedDatabase {
  static final DayFeedDatabase _instance = DayFeedDatabase._internal();
  static Database? _database;
  DayFeedDatabase._internal();
  factory DayFeedDatabase() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'day_feed.db');
    return openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    debugPrint('📦 Создание БД Ленты дня версии $version');

    await db.execute('''CREATE TABLE day_plans (
      dayKey TEXT PRIMARY KEY,
      templateId TEXT,
      wakePlannedMin INTEGER, wakeActualMin INTEGER,
      sleepPlannedMin INTEGER, sleepActualMin INTEGER,
      sleepGoalMin INTEGER DEFAULT 480,
      score INTEGER, summary TEXT,
      createdAt TEXT NOT NULL, updatedAt TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE day_segments (
      id TEXT PRIMARY KEY,
      dayKey TEXT NOT NULL,
      type TEXT NOT NULL,
      source TEXT DEFAULT 'manual',
      status TEXT DEFAULT 'planned',
      title TEXT,
      plannedStartMin INTEGER, plannedEndMin INTEGER,
      actualStartMin INTEGER, actualEndMin INTEGER,
      linkKind TEXT, linkId TEXT,
      met REAL, rating INTEGER, comment TEXT,
      photos TEXT DEFAULT '[]',
      extra TEXT DEFAULT '{}',
      orderIndex INTEGER DEFAULT 0,
      createdAt TEXT NOT NULL, updatedAt TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE day_notes (
      id TEXT PRIMARY KEY,
      dayKey TEXT NOT NULL,
      timeMin INTEGER NOT NULL,
      text TEXT NOT NULL,
      photoPath TEXT,
      createdAt TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE day_steps_hourly (
      dayKey TEXT NOT NULL,
      hour INTEGER NOT NULL,
      steps INTEGER DEFAULT 0,
      PRIMARY KEY (dayKey, hour)
    )''');

    await db.execute('''CREATE TABLE work_profiles (
      id TEXT PRIMARY KEY,
      presetId TEXT NOT NULL,
      name TEXT NOT NULL,
      met REAL NOT NULL,
      updatedAt TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE day_reminders (
      id TEXT PRIMARY KEY,
      dayKey TEXT,
      timeMin INTEGER NOT NULL,
      title TEXT NOT NULL,
      kind TEXT DEFAULT 'custom',
      weekdays TEXT DEFAULT '',
      enabled INTEGER DEFAULT 1,
      notificationId INTEGER NOT NULL,
      createdAt TEXT NOT NULL
    )''');

    await db.execute('''CREATE TABLE day_templates (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      emoji TEXT DEFAULT '📅',
      accentColorValue INTEGER DEFAULT 4287330356,
      wakePlannedMin INTEGER,
      sleepPlannedMin INTEGER,
      sleepGoalMin INTEGER DEFAULT 480,
      segments TEXT DEFAULT '[]',
      isWorkday INTEGER DEFAULT 0,
      workProfileId TEXT,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL
    )''');

    await _createIndexes(db);
    await _seedDefaultTemplates(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('🔄 Миграция Ленты дня: $oldVersion → $newVersion');

    if (oldVersion < 2) {
      await db.execute('''CREATE TABLE IF NOT EXISTS work_profiles (
        id TEXT PRIMARY KEY,
        presetId TEXT NOT NULL,
        name TEXT NOT NULL,
        met REAL NOT NULL,
        updatedAt TEXT NOT NULL
      )''');
    }

    if (oldVersion < 3) {
      await db.execute('''CREATE TABLE IF NOT EXISTS day_reminders (
        id TEXT PRIMARY KEY,
        dayKey TEXT,
        timeMin INTEGER NOT NULL,
        title TEXT NOT NULL,
        kind TEXT DEFAULT 'custom',
        weekdays TEXT DEFAULT '',
        enabled INTEGER DEFAULT 1,
        notificationId INTEGER NOT NULL,
        createdAt TEXT NOT NULL
      )''');
    }

    if (oldVersion < 4) {
      debugPrint('🔧 v4: Таблица day_templates + стандартные шаблоны');
      await db.execute('''CREATE TABLE IF NOT EXISTS day_templates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        emoji TEXT DEFAULT '📅',
        accentColorValue INTEGER DEFAULT 4287330356,
        wakePlannedMin INTEGER,
        sleepPlannedMin INTEGER,
        sleepGoalMin INTEGER DEFAULT 480,
        segments TEXT DEFAULT '[]',
        isWorkday INTEGER DEFAULT 0,
        workProfileId TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )''');
      await _seedDefaultTemplates(db);
    }

    await _createIndexes(db);
  }

  Future<void> _seedDefaultTemplates(Database db) async {
    final now = DateTime.now().toIso8601String();

    // Рабочий день
    await db.insert('day_templates', {
      'id': 'tpl_workday',
      'name': 'Рабочий день',
      'emoji': '💼',
      'accentColorValue': 0xFFFFB17A,
      'wakePlannedMin': 420,
      'sleepPlannedMin': 1380,
      'sleepGoalMin': 480,
      'segments': jsonEncode([
        {
          'id': 'tpl_work_commute1',
          'dayKey': 'template',
          'type': 'commute',
          'source': 'manual',
          'status': 'planned',
          'title': 'Дорога на работу',
          'plannedStartMin': 480,
          'plannedEndMin': 540,
          'linkKind': null,
          'linkId': null,
          'met': null,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 0,
          'createdAt': now,
          'updatedAt': now,
        },
        {
          'id': 'tpl_work_job',
          'dayKey': 'template',
          'type': 'work',
          'source': 'manual',
          'status': 'planned',
          'title': 'Работа',
          'plannedStartMin': 540,
          'plannedEndMin': 1080,
          'linkKind': null,
          'linkId': null,
          'met': 1.5,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 1,
          'createdAt': now,
          'updatedAt': now,
        },
        {
          'id': 'tpl_work_lunch',
          'dayKey': 'template',
          'type': 'meal',
          'source': 'manual',
          'status': 'planned',
          'title': 'Обед',
          'plannedStartMin': 780,
          'plannedEndMin': 810,
          'linkKind': null,
          'linkId': null,
          'met': null,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 2,
          'createdAt': now,
          'updatedAt': now,
        },
        {
          'id': 'tpl_work_commute2',
          'dayKey': 'template',
          'type': 'commute',
          'source': 'manual',
          'status': 'planned',
          'title': 'Дорога домой',
          'plannedStartMin': 1080,
          'plannedEndMin': 1140,
          'linkKind': null,
          'linkId': null,
          'met': null,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 3,
          'createdAt': now,
          'updatedAt': now,
        },
        {
          'id': 'tpl_work_dinner',
          'dayKey': 'template',
          'type': 'meal',
          'source': 'manual',
          'status': 'planned',
          'title': 'Ужин',
          'plannedStartMin': 1200,
          'plannedEndMin': 1230,
          'linkKind': null,
          'linkId': null,
          'met': null,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 4,
          'createdAt': now,
          'updatedAt': now,
        },
      ]),
      'isWorkday': 1,
      'workProfileId': null,
      'createdAt': now,
      'updatedAt': now,
    });

    // Выходной
    await db.insert('day_templates', {
      'id': 'tpl_weekend',
      'name': 'Выходной',
      'emoji': '🌴',
      'accentColorValue': 0xFF8CD9B4,
      'wakePlannedMin': 540,
      'sleepPlannedMin': 1410,
      'sleepGoalMin': 480,
      'segments': jsonEncode([
        {
          'id': 'tpl_weekend_breakfast',
          'dayKey': 'template',
          'type': 'meal',
          'source': 'manual',
          'status': 'planned',
          'title': 'Завтрак',
          'plannedStartMin': 600,
          'plannedEndMin': 630,
          'linkKind': null,
          'linkId': null,
          'met': null,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 0,
          'createdAt': now,
          'updatedAt': now,
        },
      ]),
      'isWorkday': 0,
      'workProfileId': null,
      'createdAt': now,
      'updatedAt': now,
    });

    // Тренировочный день
    await db.insert('day_templates', {
      'id': 'tpl_training',
      'name': 'Тренировка',
      'emoji': '💪',
      'accentColorValue': 0xFFD4FF83,
      'wakePlannedMin': 420,
      'sleepPlannedMin': 1380,
      'sleepGoalMin': 480,
      'segments': jsonEncode([
        {
          'id': 'tpl_training_work',
          'dayKey': 'template',
          'type': 'work',
          'source': 'manual',
          'status': 'planned',
          'title': 'Работа',
          'plannedStartMin': 540,
          'plannedEndMin': 1080,
          'linkKind': null,
          'linkId': null,
          'met': 1.5,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 0,
          'createdAt': now,
          'updatedAt': now,
        },
        {
          'id': 'tpl_training_gym',
          'dayKey': 'template',
          'type': 'workout',
          'source': 'manual',
          'status': 'planned',
          'title': 'Тренировка',
          'plannedStartMin': 1140,
          'plannedEndMin': 1260,
          'linkKind': null,
          'linkId': null,
          'met': 5.0,
          'rating': null,
          'comment': null,
          'photos': '[]',
          'extra': '{}',
          'orderIndex': 1,
          'createdAt': now,
          'updatedAt': now,
        },
      ]),
      'isWorkday': 1,
      'workProfileId': null,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_day_segments_day ON day_segments(dayKey)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_day_notes_day ON day_notes(dayKey)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_day_reminders_day ON day_reminders(dayKey)');
  }

  Future<void> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    await db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> query(String table,
      {String? where,
        List<Object?>? whereArgs,
        String? orderBy,
        int? limit}) async {
    final db = await database;
    return db.query(table,
        where: where, whereArgs: whereArgs, orderBy: orderBy, limit: limit);
  }

  Future<int> update(String table, Map<String, dynamic> values,
      {String? where, List<Object?>? whereArgs}) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String table,
      {String? where, List<Object?>? whereArgs}) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> upsertHourlySteps(String dayKey, Map<int, int> hourly) async {
    if (hourly.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final e in hourly.entries) {
      batch.insert('day_steps_hourly',
          {'dayKey': dayKey, 'hour': e.key, 'steps': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
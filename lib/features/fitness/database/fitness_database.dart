// features/fitness/database/fitness_database.dart
//
// ZAL LIFE — FITNESS DATABASE
// v24: 📸 poseCategory (ракурс) в fitness_photos
//      + восстановление незавершённой сессии после перезапуска.

import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

import '../models/enums.dart';
import 'fitness_seed_data.dart';

class FitnessDatabase {
  static final FitnessDatabase _instance = FitnessDatabase._internal();
  static Database? _database;

  FitnessDatabase._internal();

  factory FitnessDatabase() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // ============================================================
  // SQL: ЛЕСЕНКА
  // Один источник правды для _onCreate и _onUpgrade —
  // схема не разъедется между свежей установкой и миграцией.
  // ============================================================

  static const String _createLadderSessions = '''
CREATE TABLE ladder_sessions (
  id TEXT PRIMARY KEY,
  createdAt TEXT NOT NULL,
  finishedAt TEXT,
  mode TEXT DEFAULT 'solo',
  exercise TEXT NOT NULL,
  exerciseId TEXT,
  direction TEXT DEFAULT 'up',
  failRule TEXT DEFAULT 'stop',
  status TEXT DEFAULT 'running',
  startRung INTEGER DEFAULT 1,
  topRung INTEGER DEFAULT 10,
  turned INTEGER DEFAULT 0,
  currentRung INTEGER DEFAULT 1,
  currentPlayerIndex INTEGER DEFAULT 0,
  livesPerPlayer INTEGER DEFAULT 3,
  restEndsAt TEXT,
  attemptStartedAt TEXT,
  pausedAt TEXT,
  peakRung INTEGER DEFAULT 0,
  totalReps INTEGER DEFAULT 0,
  durationSec INTEGER DEFAULT 0,
  restSec INTEGER DEFAULT 0,
  workSec INTEGER DEFAULT 0,
  tonnage REAL DEFAULT 0,
  bodyWeight REAL,
  players TEXT DEFAULT '[]',
  attempts TEXT DEFAULT '[]',
  winnerId TEXT,
  fitnessLogId TEXT,
  note TEXT,
  judged INTEGER DEFAULT 0
)''';

  // ============================================================
  // УДАЛЕНИЕ ФАЙЛОВ БД
  // ============================================================

  Future<void> deleteDatabaseFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'fitness_app.db');

    try {
      if (_database != null && _database!.isOpen) {
        await _database!.close();
        _database = null;
      }

      final dbFile = File(path);
      if (await dbFile.exists()) await dbFile.delete();

      final walFile = File('$path-wal');
      if (await walFile.exists()) await walFile.delete();

      final shmFile = File('$path-shm');
      if (await shmFile.exists()) await shmFile.delete();

      debugPrint('✅ Все файлы БД фитнеса очищены');
    } catch (e) {
      debugPrint('⚠️ Ошибка удаления БД фитнеса: $e');
    }
  }

  // ============================================================
  // ИНИЦИАЛИЗАЦИЯ
  // ============================================================

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'fitness_app.db');

    return await openDatabase(
      path,
      version: 24, // 🆕 v24: poseCategory в fitness_photos
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    debugPrint('📦 Создание базы фитнеса версии $version');

    await db.execute('''
CREATE TABLE exercises (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  muscleGroups TEXT DEFAULT '[]',
  imageUrl TEXT,
  exerciseType TEXT DEFAULT 'strength',
  isCustom INTEGER DEFAULT 0,
  videoUrl TEXT,
  techniqueTips TEXT,
  commonMistakes TEXT,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL,
  defaultFormat TEXT
)''');

    await db.execute('''
CREATE TABLE workout_programs (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT DEFAULT 'weekly',
  days TEXT DEFAULT '[]',
  templateName TEXT,
  description TEXT,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL,
  emoji TEXT DEFAULT '💪',
  accentColorValue INTEGER DEFAULT 4294929975,
  difficulty TEXT DEFAULT 'medium',
  goal TEXT DEFAULT 'general',
  sessionDurationMinutes INTEGER DEFAULT 60,
  backgroundImage TEXT,
  startDate TEXT
)''');

    await db.execute('''
CREATE TABLE workout_days (
  id TEXT PRIMARY KEY,
  programId TEXT NOT NULL,
  dayNumber INTEGER DEFAULT 1,
  date TEXT,
  exercises TEXT DEFAULT '[]',
  isRestDay INTEGER DEFAULT 0,
  notes TEXT,
  status TEXT DEFAULT 'pending',
  FOREIGN KEY (programId) REFERENCES workout_programs(id) ON DELETE CASCADE
)''');

    await db.execute('''
CREATE TABLE workout_logs (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  programId TEXT,
  dayNumber INTEGER,
  status TEXT DEFAULT 'completed',
  comment TEXT,
  startTime TEXT,
  endTime TEXT,
  exercisesLog TEXT DEFAULT '[]',
  totalRestTime INTEGER,
  totalVolume REAL,
  avgRpe REAL,
  bodyWeight TEXT,
  createdAt TEXT NOT NULL,
  moodEnergy INTEGER,
  moodSleep INTEGER,
  moodMotivation INTEGER,
  moodNotes TEXT,
  workoutPhotoPath TEXT,
  totalByMetric TEXT
)''');

    await db.execute('''
CREATE TABLE progress_records (
  id TEXT PRIMARY KEY,
  exerciseId TEXT NOT NULL,
  date TEXT NOT NULL,
  bestWeight REAL DEFAULT 0.0,
  bestReps INTEGER DEFAULT 0,
  estimated1RM REAL DEFAULT 0.0,
  totalVolume REAL DEFAULT 0.0,
  totalSets INTEGER DEFAULT 0,
  avgRpe REAL,
  bestDistance REAL,
  bestPace REAL,
  bestDuration INTEGER,
  bestRounds INTEGER,
  bestHoldSeconds INTEGER,
  FOREIGN KEY (exerciseId) REFERENCES exercises(id) ON DELETE CASCADE
)''');

    await db.execute('''
CREATE TABLE user_fitness_profile (
  id TEXT PRIMARY KEY,
  name TEXT DEFAULT 'Атлет',
  avatarUrl TEXT,
  bodyWeightHistory TEXT DEFAULT '[]',
  goal TEXT DEFAULT 'general',
  level TEXT DEFAULT 'intermediate',
  gender TEXT DEFAULT 'male',
  height REAL,
  age INTEGER,
  createdAt TEXT NOT NULL,
  updatedAt TEXT NOT NULL
)''');

    await db.execute('''
CREATE TABLE workout_templates (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  type TEXT DEFAULT 'weekly',
  days TEXT DEFAULT '[]',
  category TEXT DEFAULT 'custom',
  recommendedLevel TEXT DEFAULT 'intermediate'
)''');

    await db.execute('''
CREATE TABLE fitness_photos (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  imageUrl TEXT NOT NULL,
  label TEXT,
  weight REAL,
  notes TEXT,
  createdAt TEXT NOT NULL,
  chest REAL,
  waist REAL,
  hips REAL,
  biceps REAL,
  thigh REAL,
  calf REAL,
  neck REAL,
  forearm REAL,
  poseCategory TEXT
)''');

    await db.execute('''
CREATE TABLE wellbeing_notes (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  energyLevel INTEGER DEFAULT 5,
  sleepQuality INTEGER DEFAULT 5,
  motivationLevel INTEGER DEFAULT 5,
  painAreas TEXT DEFAULT '[]',
  notes TEXT,
  createdAt TEXT NOT NULL
)''');

    await db.execute('''
CREATE TABLE program_sessions (
  id TEXT PRIMARY KEY,
  programId TEXT NOT NULL,
  startDate TEXT NOT NULL,
  endDate TEXT,
  currentDayIndex INTEGER DEFAULT 0,
  difficulty TEXT DEFAULT 'standard',
  status TEXT DEFAULT 'active',
  daySessions TEXT DEFAULT '[]',
  streak INTEGER DEFAULT 0,
  longestStreak INTEGER DEFAULT 0,
  totalVolumeCompleted REAL DEFAULT 0,
  totalWorkoutsCompleted INTEGER DEFAULT 0,
  totalWorkoutsSkipped INTEGER DEFAULT 0,
  averageRpe REAL DEFAULT 0,
  completedAt TEXT,
  summaryData TEXT DEFAULT '{}',
  totalByMetricCompleted TEXT DEFAULT '{}',
  FOREIGN KEY (programId) REFERENCES workout_programs(id) ON DELETE CASCADE
)''');

    await db.execute('''
CREATE TABLE fitness_targets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  type TEXT NOT NULL,
  exerciseId TEXT,
  targetValue REAL NOT NULL,
  currentValue REAL DEFAULT 0,
  startValue REAL DEFAULT 0,
  unit TEXT NOT NULL,
  deadline TEXT,
  createdAt TEXT NOT NULL,
  completedAt TEXT,
  status TEXT DEFAULT 'active',
  accentColor INTEGER DEFAULT 4294929975,
  extra TEXT DEFAULT '{}',
  entries TEXT DEFAULT '[]'
)''');

    // 🆕 v23: лесенка
    await db.execute(_createLadderSessions);

    await _createIndexes(db);
    await FitnessSeedData.seedDefaultExercises(db);
    await FitnessSeedData.seedDefaultTemplates(db);
  }

  // ============================================================
  // МИГРАЦИИ
  // ============================================================

  Future<void> _onUpgrade(
      Database db,
      int oldVersion,
      int newVersion,
      ) async {
    debugPrint('🔄 Миграция фитнес БД: $oldVersion → $newVersion');

    try {
      if (oldVersion < 2) {
        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (!tableNames.contains('fitness_photos')) {
          await db.execute('''
CREATE TABLE fitness_photos (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  imageUrl TEXT NOT NULL,
  label TEXT,
  weight REAL,
  notes TEXT,
  createdAt TEXT NOT NULL
)''');
        }

        if (!tableNames.contains('wellbeing_notes')) {
          await db.execute('''
CREATE TABLE wellbeing_notes (
  id TEXT PRIMARY KEY,
  date TEXT NOT NULL,
  energyLevel INTEGER DEFAULT 5,
  sleepQuality INTEGER DEFAULT 5,
  motivationLevel INTEGER DEFAULT 5,
  painAreas TEXT DEFAULT '[]',
  notes TEXT,
  createdAt TEXT NOT NULL
)''');
        }

        if (!tableNames.contains('workout_templates')) {
          await db.execute('''
CREATE TABLE workout_templates (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  type TEXT DEFAULT 'weekly',
  days TEXT DEFAULT '[]',
  category TEXT DEFAULT 'custom',
  recommendedLevel TEXT DEFAULT 'intermediate'
)''');
          await FitnessSeedData.seedDefaultTemplates(db);
        }
      }

      if (oldVersion < 3) {
        await FitnessSeedData.seedDefaultTemplates(db);
      }

      if (oldVersion < 4) {
        debugPrint('🔧 v4: Пересоздаём шаблоны');
        await db.delete('workout_templates');
        await FitnessSeedData.seedDefaultTemplates(db);
      }

      if (oldVersion < 5) {
        debugPrint('🔧 v5: Добавляем обхваты тела в fitness_photos');

        final columns = await db.rawQuery('PRAGMA table_info(fitness_photos)');
        final columnNames =
        columns.map((c) => c['name'] as String).toList();

        final newColumns = {
          'chest': 'REAL',
          'waist': 'REAL',
          'hips': 'REAL',
          'biceps': 'REAL',
          'thigh': 'REAL',
          'calf': 'REAL',
          'neck': 'REAL',
          'forearm': 'REAL',
        };

        for (final entry in newColumns.entries) {
          if (!columnNames.contains(entry.key)) {
            try {
              await db.execute(
                'ALTER TABLE fitness_photos '
                    'ADD COLUMN ${entry.key} ${entry.value}',
              );
            } catch (e) {
              debugPrint('  ⚠️ Ошибка добавления ${entry.key}: $e');
            }
          }
        }
      }

      if (oldVersion < 6) {
        debugPrint('🔧 v6: Настроение и фото в workout_logs');

        final columns = await db.rawQuery('PRAGMA table_info(workout_logs)');
        final columnNames =
        columns.map((c) => c['name'] as String).toList();

        final newColumns = {
          'moodEnergy': 'INTEGER',
          'moodSleep': 'INTEGER',
          'moodMotivation': 'INTEGER',
          'moodNotes': 'TEXT',
          'workoutPhotoPath': 'TEXT',
        };

        for (final entry in newColumns.entries) {
          if (!columnNames.contains(entry.key)) {
            try {
              await db.execute(
                'ALTER TABLE workout_logs '
                    'ADD COLUMN ${entry.key} ${entry.value}',
              );
            } catch (e) {
              debugPrint('  ⚠️ Ошибка: $e');
            }
          }
        }
      }

      if (oldVersion < 7) {
        debugPrint('🔧 v7: Таблица program_sessions');

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (!tableNames.contains('program_sessions')) {
          await db.execute('''
CREATE TABLE program_sessions (
  id TEXT PRIMARY KEY,
  programId TEXT NOT NULL,
  startDate TEXT NOT NULL,
  endDate TEXT,
  currentDayIndex INTEGER DEFAULT 0,
  difficulty TEXT DEFAULT 'standard',
  status TEXT DEFAULT 'active',
  daySessions TEXT DEFAULT '[]',
  streak INTEGER DEFAULT 0,
  longestStreak INTEGER DEFAULT 0,
  totalVolumeCompleted REAL DEFAULT 0,
  totalWorkoutsCompleted INTEGER DEFAULT 0,
  totalWorkoutsSkipped INTEGER DEFAULT 0,
  averageRpe REAL DEFAULT 0,
  completedAt TEXT,
  summaryData TEXT DEFAULT '{}'
)''');
        }
      }

      if (oldVersion < 8) {
        debugPrint('🔧 v8: Таблица fitness_targets');

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (!tableNames.contains('fitness_targets')) {
          await db.execute('''
CREATE TABLE fitness_targets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  type TEXT NOT NULL,
  exerciseId TEXT,
  targetValue REAL NOT NULL,
  currentValue REAL DEFAULT 0,
  startValue REAL DEFAULT 0,
  unit TEXT NOT NULL,
  deadline TEXT,
  createdAt TEXT NOT NULL,
  completedAt TEXT,
  status TEXT DEFAULT 'active',
  accentColor INTEGER DEFAULT 4294929975,
  extra TEXT DEFAULT '{}'
)''');
        }
      }

      if (oldVersion < 9) {
        debugPrint('🔧 v9: Колонка entries в fitness_targets');

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (tableNames.contains('fitness_targets')) {
          final columns =
          await db.rawQuery('PRAGMA table_info(fitness_targets)');
          final columnNames =
          columns.map((c) => c['name'] as String).toList();

          if (!columnNames.contains('entries')) {
            try {
              await db.execute(
                "ALTER TABLE fitness_targets "
                    "ADD COLUMN entries TEXT DEFAULT '[]'",
              );
            } catch (e) {
              debugPrint('  ⚠️ Ошибка: $e');
            }
          }
        }
      }

      if (oldVersion < 10) {
        debugPrint('🔧 v10: Новые поля в workout_programs');

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (tableNames.contains('workout_programs')) {
          final columns =
          await db.rawQuery('PRAGMA table_info(workout_programs)');
          final columnNames =
          columns.map((c) => c['name'] as String).toList();

          final newColumns = {
            'emoji': "TEXT DEFAULT '💪'",
            'accentColorValue': 'INTEGER DEFAULT 4294929975',
            'difficulty': "TEXT DEFAULT 'medium'",
            'goal': "TEXT DEFAULT 'general'",
            'sessionDurationMinutes': 'INTEGER DEFAULT 60',
          };

          for (final entry in newColumns.entries) {
            if (!columnNames.contains(entry.key)) {
              try {
                await db.execute(
                  'ALTER TABLE workout_programs '
                      'ADD COLUMN ${entry.key} ${entry.value}',
                );
              } catch (e) {
                debugPrint('  ⚠️ Ошибка: $e');
              }
            }
          }
        }
      }

      if (oldVersion < 11) {
        debugPrint('🔧 v11: Пересобираем стандартные упражнения');

        try {
          await db.delete('exercises', where: 'isCustom = ?', whereArgs: [0]);
        } catch (e) {
          debugPrint('  ⚠️ Ошибка удаления: $e');
        }

        await FitnessSeedData.seedDefaultExercises(db);
        await db.delete('workout_templates');
        await FitnessSeedData.seedDefaultTemplates(db);
      }

      // v12–v15: одно условие (эквивалент цепочки < 12 || < 13 || < 14 || < 15)
      if (oldVersion < 15) {
        debugPrint(
          '🔧 v12–v15: Пересобираем 50 упражнений с расширенными описаниями',
        );

        try {
          await db.delete('exercises', where: 'isCustom = ?', whereArgs: [0]);
        } catch (e) {
          debugPrint('  ⚠️ Ошибка удаления: $e');
        }

        await FitnessSeedData.seedDefaultExercises(db);
      }

      if (oldVersion < 16) {
        debugPrint('🔧 v16: format-метрики (кардио/бокс/статика)');

        await _safeAddColumn(db, 'exercises', 'defaultFormat', 'TEXT');
        await _safeAddColumn(db, 'progress_records', 'bestDistance', 'REAL');
        await _safeAddColumn(db, 'progress_records', 'bestPace', 'REAL');
        await _safeAddColumn(db, 'progress_records', 'bestDuration', 'INTEGER');
        await _safeAddColumn(db, 'progress_records', 'bestRounds', 'INTEGER');
        await _safeAddColumn(
            db, 'progress_records', 'bestHoldSeconds', 'INTEGER');
        await _safeAddColumn(db, 'workout_logs', 'totalByMetric', 'TEXT');

        await _safeAddColumn(
          db,
          'program_sessions',
          'totalByMetricCompleted',
          "TEXT DEFAULT '{}'",
        );

        final formatUpdates = <String, String>{
          'ex_default_022': 'hold',
          'ex_default_051': 'hold',
          'ex_default_054': 'timedSets',
          'ex_default_089': 'timedSets',
          'ex_default_108': 'timedSets',
        };

        for (final entry in formatUpdates.entries) {
          try {
            await db.update(
              'exercises',
              {'defaultFormat': entry.value},
              where: 'id = ? AND isCustom = 0',
              whereArgs: [entry.key],
            );
          } catch (e) {
            debugPrint('  ⚠️ ${entry.key}: $e');
          }
        }
      }

      if (oldVersion < 17) {
        debugPrint('🔧 v17: defaultFormat для всех стандартных');

        try {
          final rows = await db.query(
            'exercises',
            where:
            "isCustom = 0 AND (defaultFormat IS NULL OR defaultFormat = '')",
          );

          int fixed = 0;

          for (final row in rows) {
            final id = row['id'] as String;
            final name = (row['name'] as String?) ?? '';
            final typeStr = (row['exerciseType'] as String?) ?? 'strength';

            final exerciseType = ExerciseType.values.firstWhere(
                  (t) => t.name == typeStr,
              orElse: () => ExerciseType.strength,
            );

            final format = exerciseType.inferFormatFromName(name);

            try {
              await db.update(
                'exercises',
                {'defaultFormat': format.name},
                where: 'id = ?',
                whereArgs: [id],
              );
              fixed++;
            } catch (e) {
              debugPrint('  ⚠️ $id: $e');
            }
          }

          debugPrint('  ✅ defaultFormat: $fixed/${rows.length}');
        } catch (e) {
          debugPrint('⚠️ Ошибка v17: $e');
        }
      }

      if (oldVersion < 18) {
        debugPrint('🔧 v18: backgroundImage в workout_programs');
        await _safeAddColumn(db, 'workout_programs', 'backgroundImage', 'TEXT');
      }

      if (oldVersion < 19) {
        debugPrint(
          '🔧 v19: изображения стандартным '
              '(устарело, используется syncExerciseImages)',
        );
      }

      if (oldVersion < 20) {
        debugPrint(
          '🔧 v20: локальные assets '
              '(устарело, используется syncExerciseImages)',
        );
      }

      if (oldVersion < 21) {
        debugPrint('🔧 v21: Пересобираем ядро из 50 упражнений');

        try {
          final deleted = await db.delete(
            'exercises',
            where: 'isCustom = ?',
            whereArgs: [0],
          );
          debugPrint('  🗑️ Удалено $deleted стандартных упражнений');
        } catch (e) {
          debugPrint('  ⚠️ Ошибка удаления: $e');
        }

        await FitnessSeedData.seedDefaultExercises(db);
        await db.delete('workout_templates');
        await FitnessSeedData.seedDefaultTemplates(db);

        debugPrint('  ✅ v21 завершена (50 упражнений, 15 шаблонов)');
      }

      if (oldVersion < 22) {
        debugPrint('🔧 v22: startDate в workout_programs');
        await _safeAddColumn(db, 'workout_programs', 'startDate', 'TEXT');
      }

      // 🆕 v23: лесенка
      if (oldVersion < 23) {
        debugPrint('🔧 v23: Таблица ladder_sessions (лесенка)');

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final tableNames = tables.map((t) => t['name'] as String).toList();

        if (!tableNames.contains('ladder_sessions')) {
          await db.execute(_createLadderSessions);
          debugPrint('  ✅ ladder_sessions создана');
        }
      }

      // 🆕 v24: Ракурс фото (poseCategory)
      if (oldVersion < 24) {
        debugPrint('🔧 v24: poseCategory в fitness_photos');
        await _safeAddColumn(db, 'fitness_photos', 'poseCategory', 'TEXT');
      }
    } catch (e) {
      debugPrint('⚠️ Ошибка миграции фитнес БД: $e');
    }

    await _createIndexes(db);
  }

  // ============================================================
  // ХЕЛПЕРЫ СХЕМЫ
  // ============================================================

  Future<void> _safeAddColumn(
      Database db,
      String table,
      String column,
      String type,
      ) async {
    try {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [table],
      );

      if (tables.isEmpty) return;

      final columns = await db.rawQuery('PRAGMA table_info($table)');
      final names = columns.map((c) => c['name'] as String).toList();

      if (names.contains(column)) return;

      await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
    } catch (e) {
      debugPrint('  ⚠️ Ошибка добавления $table.$column: $e');
    }
  }

  Future<void> _createIndexes(Database db) async {
    try {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_exercises_type '
            'ON exercises(exerciseType)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_exercises_custom '
            'ON exercises(isCustom)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_workout_days_program '
            'ON workout_days(programId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_workout_days_date '
            'ON workout_days(date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_workout_logs_date '
            'ON workout_logs(date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_workout_logs_program '
            'ON workout_logs(programId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_progress_exercise '
            'ON progress_records(exerciseId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_progress_date '
            'ON progress_records(date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_fitness_photos_date '
            'ON fitness_photos(date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_wellbeing_date '
            'ON wellbeing_notes(date)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_program_sessions_status '
            'ON program_sessions(status)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_program_sessions_program '
            'ON program_sessions(programId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_program_sessions_start '
            'ON program_sessions(startDate)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_fitness_targets_status '
            'ON fitness_targets(status)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_fitness_targets_type '
            'ON fitness_targets(type)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_fitness_targets_exercise '
            'ON fitness_targets(exerciseId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_fitness_targets_created '
            'ON fitness_targets(createdAt)',
      );

      // 🆕 v23: лесенка
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_ladder_created '
            'ON ladder_sessions(createdAt)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_ladder_status '
            'ON ladder_sessions(status)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_ladder_exercise '
            'ON ladder_sessions(exercise)',
      );
    } catch (e) {
      debugPrint('⚠️ Ошибка создания индексов фитнес: $e');
    }
  }

  // ============================================================
  // ОБЩИЕ МЕТОДЫ
  // ============================================================

  Future<void> insert(
      String table,
      Map<String, dynamic> data,
      ) async {
    final db = await database;
    await db.insert(
      table,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> query(
      String table, {
        bool? distinct,
        String? where,
        List<Object?>? whereArgs,
        String? groupBy,
        String? having,
        String? orderBy,
        int? limit,
        int? offset,
      }) async {
    final db = await database;

    return await db.query(
      table,
      distinct: distinct ?? false,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> update(
      String table,
      Map<String, dynamic> values, {
        String? where,
        List<Object?>? whereArgs,
      }) async {
    final db = await database;
    return await db.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> delete(
      String table, {
        String? where,
        List<Object?>? whereArgs,
      }) async {
    final db = await database;
    return await db.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<void> deleteAll(String table) async {
    final db = await database;
    await db.delete(table);
  }

  Future<int> count(
      String table, {
        String? where,
        List<Object?>? whereArgs,
      }) async {
    final db = await database;

    final result = await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      columns: ['COUNT(*) as count'],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ============================================================
  // АВТОСИНХРОНИЗАЦИЯ ИЗОБРАЖЕНИЙ
  // ============================================================

  /// Синхронизирует изображения стандартных упражнений с кодом.
  ///
  /// Обновляет только null, пустые значения и assets/exercise_presets/.
  /// Пользовательские изображения не перезаписываются.
  Future<void> syncExerciseImages() async {
    final db = await database;

    final Map<String, String> imageMapping = {
      'ex_default_001': 'assets/exercise_presets/1.jpg',
      'ex_default_002': 'assets/exercise_presets/zim_gantelei_leoja.jpg',
      'ex_default_004': 'assets/exercise_presets/otjimanie.jpg',
      'ex_default_031': 'assets/exercise_presets/zim_gantelei_sidy.jpg',
      'ex_default_034': 'assets/exercise_presets/zim_htangi_na_naklonnoi.jpg',
      'ex_default_032': 'assets/exercise_presets/svedenie_ruk_v_krosovere.jpg',
      'ex_default_005': 'assets/exercise_presets/podtygivanie.jpg',
      'ex_default_006': 'assets/exercise_presets/tyaga_htangi_v_naklone.jpg',
      'ex_default_007': 'assets/exercise_presets/tyga_verhnego_bloka.jpg',
      'ex_default_008': 'assets/exercise_presets/10.jpg',
      'ex_default_035':
      'assets/exercise_presets/tyga_gorizontalnogo_bloka.jpg',
      'ex_default_038': 'assets/exercise_presets/tyga_ganteli_k_poesy.jpg',
      'ex_default_042': 'assets/exercise_presets/ruminskay_tyaga.jpg',
      'ex_default_009': 'assets/exercise_presets/gim_shtangi_stoy.jpg',
      'ex_default_010': 'assets/exercise_presets/17.jpg',
      'ex_default_039': 'assets/exercise_presets/16.jpg',
      'ex_default_040': 'assets/exercise_presets/mahi_ganteli_v_naklone.jpg',
      'ex_default_108': 'assets/exercise_presets/tyga_kanata_k_licy.jpg',
      'ex_default_012': 'assets/exercise_presets/14.jpg',
      'ex_default_013': 'assets/exercise_presets/gim_nogami.jpg',
      'ex_default_014': 'assets/exercise_presets/vipadi_s_gantelymi.jpg',
      'ex_default_015':
      'assets/exercise_presets/sgibanie_nog_v_trnagore.jpg',
      'ex_default_016': 'assets/exercise_presets/ikri.jpg',
      'ex_default_043': 'assets/exercise_presets/bolgar_vipadi.jpg',
      'ex_default_078': 'assets/exercise_presets/hip_trast.jpg',
      'ex_default_079': 'assets/exercise_presets/shag_vverh.jpg',
      'ex_default_017': 'assets/exercise_presets/shtanga_na_bicepc.jpg',
      'ex_default_018': 'assets/exercise_presets/franc_gim.jpg',
      'ex_default_019': 'assets/exercise_presets/molotki.jpg',
      'ex_default_020': 'assets/exercise_presets/brusiy.jpg',
      'ex_default_046': 'assets/exercise_presets/24.jpg',
      'ex_default_082': 'assets/exercise_presets/25.jpg',
      'ex_default_084': 'assets/exercise_presets/obrat_otgim.jpg',
      'ex_default_021': 'assets/exercise_presets/30.jpg',
      'ex_default_022': 'assets/exercise_presets/planka.jpg',
      'ex_default_023': 'assets/exercise_presets/podem_nog_vvise.jpg',
      'ex_default_051': 'assets/exercise_presets/29.jpg',
      'ex_default_087': 'assets/exercise_presets/26.jpg',
      'ex_default_089': 'assets/exercise_presets/alpinist.jpg',
      'ex_default_090': 'assets/exercise_presets/press_rolik.jpg',
      'ex_default_024': 'assets/exercise_presets/beg_na_dorogki.jpg',
      'ex_default_025': 'assets/exercise_presets/velik.jpg',
      'ex_default_026': 'assets/exercise_presets/plavat.jpg',
      'ex_default_054': 'assets/exercise_presets/skakalka.jpg',
      'ex_default_058': 'assets/exercise_presets/berpi.jpg',
      'ex_default_091': 'assets/exercise_presets/grebly.jpg',
      'ex_default_027': 'assets/exercise_presets/36.jpg',
      'ex_default_028': 'assets/exercise_presets/40.jpg',
      'ex_default_029': 'assets/exercise_presets/42.jpg',
      'ex_default_030': 'assets/exercise_presets/41.jpg',
    };

    int updated = 0;

    for (final entry in imageMapping.entries) {
      try {
        final rows = await db.query(
          'exercises',
          columns: ['imageUrl'],
          where: 'id = ? AND isCustom = 0',
          whereArgs: [entry.key],
          limit: 1,
        );

        if (rows.isEmpty) continue;

        final currentUrl = rows.first['imageUrl'] as String?;
        final newUrl = entry.value;

        if (currentUrl == null ||
            currentUrl.isEmpty ||
            currentUrl.startsWith('assets/exercise_presets/')) {
          if (currentUrl != newUrl) {
            await db.update(
              'exercises',
              {'imageUrl': newUrl},
              where: 'id = ?',
              whereArgs: [entry.key],
            );
            updated++;
          }
        }
      } catch (e) {
        debugPrint('  ⚠️ syncExerciseImages ${entry.key}: $e');
      }
    }

    if (updated > 0) {
      debugPrint('🖼️ syncExerciseImages: обновлено $updated изображений');
    }
  }
}
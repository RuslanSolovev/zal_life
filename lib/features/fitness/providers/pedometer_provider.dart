// lib/features/fitness/providers/pedometer_provider.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:pedometer/pedometer.dart' as ios_pedometer;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════════════════════════════════════════════════════════════
// MODELS
// ═══════════════════════════════════════════════════════════════════════

class StepDay {
  final DateTime date;
  final int steps;

  const StepDay({
    required this.date,
    required this.steps,
  });
}

class DailyQuest {
  final String id;
  final String title;
  final String subtitle;
  final bool isCompleted;
  final double progress;

  const DailyQuest({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.progress,
  });
}

class Achievement {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final bool unlocked;

  const Achievement({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
    required this.unlocked,
  });
}

// ═══════════════════════════════════════════════════════════════════════
// PEDOMETER PROVIDER
// ═══════════════════════════════════════════════════════════════════════

class PedometerProvider extends ChangeNotifier
    with WidgetsBindingObserver {
  // ─────────────────────────────────────────────────────────────────────
  // STORAGE
  // ─────────────────────────────────────────────────────────────────────

  static const _kSteps = 'pedo_steps';
  static const _kDate = 'pedo_date';
  static const _kGoal = 'pedo_goal';
  static const _kHistoryPrefix = 'pedo_hist_';
  static const _kHourly = 'pedo_hourly';
  static const _kHeight = 'user_height';
  static const _kWeight = 'user_weight';
  static const _kCadence1 = 'pedo_cadence1';
  static const _kCadence2 = 'pedo_cadence2';
  static const _kCadence3 = 'pedo_cadence3';
  static const _kAckAchievements = 'pedo_ack_ach';
  static const _kSnapshot = 'pedo_snapshot_v1';

  // ─────────────────────────────────────────────────────────────────────
  // NATIVE CHANNELS
  // ─────────────────────────────────────────────────────────────────────

  static const _bootChannel =
  MethodChannel('com.example.zal_life/boot');

  static const _stepsChannel =
  MethodChannel('com.example.zal_life/steps');

  // Совпадает с каналом в ios/Runner/AppDelegate.swift.
  static const _iosHealthChannel =
  MethodChannel('com.example.zal_life/ios_health');

  // ─────────────────────────────────────────────────────────────────────
  // DAILY STATE
  // ─────────────────────────────────────────────────────────────────────

  int _steps = 0;
  int _goal = 10000;
  String _todayKey = '';

  int _nativeToday = 0;
  int _nativeTotal = 0;

  bool _androidStarted = false;

  Timer? _androidPollTimer;

  DateTime _lastStreamUpdate = DateTime.now();

  // ─────────────────────────────────────────────────────────────────────
  // iOS STATE
  // ─────────────────────────────────────────────────────────────────────

  StreamSubscription<ios_pedometer.StepCount>? _iosStepsSub;

  int _iosBaseline = -1;

  bool _iosHealthAvailable = false;
  bool _iosHealthInitialized = false;
  bool _iosHealthRequestInProgress = false;

  bool _iosHealthBackgroundDeliveryEnabled = false;

  String? _iosHealthError;

  // ─────────────────────────────────────────────────────────────────────
  // WALKING / CADENCE
  // ─────────────────────────────────────────────────────────────────────

  bool _isWalking = false;
  DateTime? _lastStepTime;

  final List<DateTime> _recentStepTimes = [];

  int _cadence = 0;

  int _zone1Seconds = 0;
  int _zone2Seconds = 0;
  int _zone3Seconds = 0;

  Timer? _cadenceTimer;
  Timer? _watchdogTimer;

  DateTime? _walkStartTime;

  bool _isContinuousWalk = false;

  Duration _walkDuration = Duration.zero;

  Timer? _walkTimer;

  // ─────────────────────────────────────────────────────────────────────
  // GENERAL STATE
  // ─────────────────────────────────────────────────────────────────────

  bool _available = true;
  bool _permissionDenied = false;

  String? _error;

  DateTime? _lastPersist;

  bool _initialized = false;
  bool _dataLoaded = false;
  bool _disposed = false;

  double _heightCm = 175.0;
  double _weightKg = 70.0;

  Map<int, int> _hourlySteps = {};

  List<StepDay> _history = [];

  final Set<int> _shownMilestones = {};

  final Set<String> _acknowledgedAchievements = {};

  // ─────────────────────────────────────────────────────────────────────
  // SNAPSHOT / HOURLY CORRECTION
  // ─────────────────────────────────────────────────────────────────────

  int _snapshotTotal = 0;
  int _snapshotTimeMs = 0;

  Map<int, int> _snapshotHourly = {};

  String _snapshotDay = '';

  Map<int, int> _hourlyAdd = {};

  int _correctionSubHour = -1;
  int _correctionSubVal = 0;

  bool _hasCorrection = false;

  // ═════════════════════════════════════════════════════════════════════
  // GETTERS
  // ═════════════════════════════════════════════════════════════════════

  int get steps => _steps;

  int get goal => _goal;

  double get progress =>
      _goal > 0 ? (_steps / _goal).clamp(0.0, 1.0) : 0.0;

  int get remaining => (_goal - _steps).clamp(0, _goal);

  bool get goalReached => _steps >= _goal;

  bool get isWalking => _isWalking;

  bool get available => _available;

  bool get permissionDenied => _permissionDenied;

  bool get isDataLoaded => _dataLoaded;

  String? get error => _error;

  double get heightCm => _heightCm;

  double get weightKg => _weightKg;

  bool get healthKitAvailable => _iosHealthAvailable;

  bool get healthKitBackgroundDeliveryEnabled =>
      _iosHealthBackgroundDeliveryEnabled;

  String? get healthKitError => _iosHealthError;

  Map<int, int> get hourlySteps => Map.unmodifiable(_hourlySteps);

  Map<int, int> get correctedHourlySteps {
    if (!_hasCorrection) {
      return Map.unmodifiable(_hourlySteps);
    }

    final result = Map<int, int>.from(_hourlySteps);

    if (_correctionSubHour >= 0 && _correctionSubVal > 0) {
      final value =
          (result[_correctionSubHour] ?? 0) - _correctionSubVal;

      result[_correctionSubHour] = value < 0 ? 0 : value;
    }

    _hourlyAdd.forEach((hour, add) {
      result[hour] = (result[hour] ?? 0) + add;
    });

    return Map.unmodifiable(result);
  }

  bool isHourCorrected(int hour) =>
      _hasCorrection && (_hourlyAdd[hour] ?? 0) > 0;

  bool get hasHourlyCorrection => _hasCorrection;

  List<StepDay> get history => List.unmodifiable(_history);

  int get cadence {
    final now = DateTime.now();

    _recentStepTimes.removeWhere(
          (time) => now.difference(time).inSeconds > 60,
    );

    if (_recentStepTimes.isEmpty) {
      return _isWalking ? 90 : 0;
    }

    return _recentStepTimes.length;
  }

  double get zone1Minutes => _zone1Seconds / 60.0;

  double get zone2Minutes => _zone2Seconds / 60.0;

  double get zone3Minutes => _zone3Seconds / 60.0;

  bool get isContinuousWalk => _isContinuousWalk;

  Duration get walkDuration => _walkDuration;

  double get distanceKm =>
      _steps * (_heightCm * 0.415) / 100000.0;

  double get calories => _steps * (_weightKg * 0.0005);

  int get activeMinutes => (_steps / 100).round();

  bool get isOnFire => _steps > (_goal * 1.5);

  double get averageSpeed {
    if (activeMinutes == 0) return 0.0;

    return (distanceKm / (activeMinutes / 60.0))
        .clamp(0.0, 20.0);
  }

  /// Исторические дни без сегодняшнего дня + актуальные шаги за сегодня.
  ///
  /// Это предотвращает двойное прибавление сегодняшнего дня,
  /// который также присутствует в _history.
  int get totalStepsAllTime {
    final archivedSteps = _history
        .where((day) => _dateKey(day.date) != _todayKey)
        .fold<int>(0, (sum, day) => sum + day.steps);

    final localTotal = archivedSteps + _steps;

    // На Android нативный сервис также хранит общий счётчик.
    if (Platform.isAndroid) {
      return math.max(localTotal, _nativeTotal);
    }

    return localTotal;
  }

  double get totalDistanceKmAllTime =>
      totalStepsAllTime * (_heightCm * 0.415) / 100000.0;

  double get totalCaloriesAllTime =>
      totalStepsAllTime * (_weightKg * 0.0005);

  int get weeklySteps {
    final days = _history.length > 7
        ? _history.sublist(_history.length - 7)
        : _history;

    return days.fold<int>(0, (sum, day) => sum + day.steps);
  }

  double get weeklyDistance {
    final days = _history.length > 7
        ? _history.sublist(_history.length - 7)
        : _history;

    final steps = days.fold<int>(
      0,
          (sum, day) => sum + day.steps,
    );

    return steps * (_heightCm * 0.415) / 100000.0;
  }

  int get bestDaySteps {
    if (_history.isEmpty) return _steps;

    final maximum = _history.fold<int>(
      0,
          (value, day) => day.steps > value ? day.steps : value,
    );

    return math.max(maximum, _steps);
  }

  int get activityScore {
    double score = 0;

    score += progress * 40;
    score += (distanceKm / 8.0).clamp(0.0, 1.0) * 20;
    score += (calories / 500.0).clamp(0.0, 1.0) * 20;
    score += (activeMinutes / 30.0).clamp(0.0, 1.0) * 20;

    return score.round().clamp(0, 100);
  }

  int get currentStreak {
    if (_history.isEmpty) {
      return _steps >= _goal ? 1 : 0;
    }

    final sorted = List<StepDay>.from(_history)
      ..sort((a, b) => a.date.compareTo(b.date));

    int streak = 0;

    for (int i = sorted.length - 2; i >= 0; i--) {
      if (sorted[i].steps >= _goal) {
        streak++;
      } else {
        break;
      }
    }

    if (_steps >= _goal) {
      streak++;
    }

    return streak;
  }

  int get level => (totalStepsAllTime / 50000).floor() + 1;

  double get levelProgress =>
      (totalStepsAllTime % 50000) / 50000;

  int get stepsToNextLevel =>
      50000 - (totalStepsAllTime % 50000);

  int get achievementPoints =>
      achievements.where((item) => item.unlocked).length * 10;

  double get monthlyProjection {
    if (_history.length < 2) {
      return totalDistanceKmAllTime;
    }

    final average = weeklyDistance / 7;
    final now = DateTime.now();

    return average * DateTime(now.year, now.month + 1, 0).day;
  }

  int get lastWeekSteps {
    if (_history.length < 8) return 0;

    final end = _history.length - 7;
    final start = math.max(0, end - 7);

    return _history
        .sublist(start, end)
        .fold<int>(0, (sum, day) => sum + day.steps);
  }

  int get weekDiffPercent {
    final previous = lastWeekSteps;

    if (previous == 0) {
      return weeklySteps > 0 ? 100 : 0;
    }

    return ((weeklySteps - previous) / previous * 100).round();
  }

  int? get pendingMilestone {
    const milestones = [
      1000,
      2000,
      5000,
      10000,
      15000,
      20000,
      30000,
    ];

    for (final value in milestones.reversed) {
      if (_steps >= value && !_shownMilestones.contains(value)) {
        return value;
      }
    }

    return null;
  }

  List<Achievement> get newAchievements => achievements
      .where(
        (item) =>
    item.unlocked &&
        !_acknowledgedAchievements.contains(item.id),
  )
      .toList();

  Future<void> acknowledgeMilestone(int milestone) async {
    _shownMilestones.add(milestone);
  }

  Future<void> acknowledgeAchievements() async {
    final pending = newAchievements;

    if (pending.isEmpty) return;

    for (final item in pending) {
      _acknowledgedAchievements.add(item.id);
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      _kAckAchievements,
      _acknowledgedAchievements.toList(),
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // SAFE NOTIFY
  // ═════════════════════════════════════════════════════════════════════

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  // ═════════════════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═════════════════════════════════════════════════════════════════════

  Future<void> init() async {
    if (_initialized) return;

    _initialized = true;

    WidgetsBinding.instance.addObserver(this);

    if (Platform.isAndroid) {
      try {
        if (await Permission.activityRecognition.isDenied) {
          await Permission.activityRecognition.request();
        }

        if (await Permission.sensors.isDenied) {
          await Permission.sensors.request();
        }

        if (await Permission.notification.isDenied) {
          await Permission.notification.request();
        }
      } catch (e) {
        debugPrint('[Pedometer] Permission request: $e');
      }
    }

    await _loadFromPrefs();
    await _loadSnapshot();

    if (_snapshotTimeMs == 0) {
      _snapshotDay = _todayKey;
      _snapshotTotal = _steps;
      _snapshotTimeMs = DateTime.now().millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);

      unawaited(_persistSnapshot());
    }

    if (Platform.isAndroid) {
      await _pullPendingHistory();

      Map<dynamic, dynamic>? status;

      try {
        status = await _stepsChannel.invokeMethod<Map>(
          'getSensorStatus',
        );
      } catch (e) {
        debugPrint('[Pedometer] getSensorStatus unavailable: $e');
      }

      if (status != null) {
        final hasPermission =
            status['activityRecognition'] as bool? ?? false;

        final hasSensor =
            status['stepCounter'] as bool? ?? false;

        if (!hasPermission) {
          _permissionDenied = true;
          _available = false;

          _error = 'Нет разрешения на физическую активность. '
              'Разрешите в настройках → Разрешения.';

          _dataLoaded = true;
          _safeNotify();

          debugPrint('[Pedometer/Android] Activity recognition denied');
          return;
        }

        if (!hasSensor) {
          _available = false;
          _error = 'Устройство не поддерживает датчик шагов';

          _dataLoaded = true;
          _safeNotify();

          debugPrint('[Pedometer/Android] No step sensor');
          return;
        }
      }
    }

    await _startTracking();

    _startCadenceTimer();

    if (Platform.isAndroid) {
      _startWatchdog();
    }

    _dataLoaded = true;
    _safeNotify();
  }

  Future<void> _startTracking() async {
    try {
      if (Platform.isIOS) {
        await _initializeIOS();
      } else {
        await _initAndroid();
      }

      _lastStreamUpdate = DateTime.now();
    } catch (e) {
      _available = false;
      _error = '$e';

      _safeNotify();

      debugPrint('[Pedometer] Start error: $e');
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // APP LIFECYCLE
  // ═════════════════════════════════════════════════════════════════════

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _snapshotDay = _todayKey;
      _snapshotTotal = _steps;
      _snapshotTimeMs = DateTime.now().millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);

      unawaited(_persistSnapshot());
      unawaited(_persist());
    } else if (state == AppLifecycleState.resumed) {
      if (Platform.isIOS) {
        // При возвращении в приложение запрашиваем свежую статистику.
        unawaited(_refreshIOSHealthKit());
        _startIOSMotionStream();
      } else if (_androidStarted) {
        _refreshFromNative().catchError((error) {
          debugPrint('[Pedometer/Android] resume refresh: $error');
        });

        unawaited(_pullPendingHistory());

        _stepsChannel
            .invokeMethod<bool>('isServiceRunning')
            .then((running) {
          if (running == false && !_disposed) {
            debugPrint(
              '[Pedometer/Android] Service died, reconnecting',
            );

            _androidStarted = false;
            _initAndroid();
          }
        }).catchError((_) {});
      }
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // ANDROID
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _initAndroid() async {
    if (_androidStarted) return;

    try {
      _stepsChannel.setMethodCallHandler(_handleNativeCall);

      Map<dynamic, dynamic>? status;

      try {
        status = await _stepsChannel.invokeMethod<Map>(
          'getSensorStatus',
        );
      } catch (e) {
        debugPrint(
          '[Pedometer/Android] getSensorStatus unavailable: $e',
        );
      }

      if (status != null) {
        final hasPermission =
            status['activityRecognition'] as bool? ?? false;

        final hasSensor =
            status['stepCounter'] as bool? ?? false;

        if (!hasPermission) {
          _permissionDenied = true;
          _available = false;

          _error = 'Нет разрешения на физическую активность. '
              'Разрешите в настройках → Разрешения.';

          _safeNotify();
          return;
        }

        if (!hasSensor) {
          _available = false;
          _error = 'Устройство не поддерживает датчик шагов';

          _safeNotify();
          return;
        }
      }

      await _refreshFromNative();
      await _pullPendingHistory();

      try {
        await _stepsChannel.invokeMethod('start');
      } on PlatformException catch (e) {
        if (e.code == 'NO_PERMISSION') {
          _permissionDenied = true;
          _available = false;
          _error = e.message ?? 'Нет разрешения на активность';

          _safeNotify();
          return;
        }

        rethrow;
      }

      final running =
          await _stepsChannel.invokeMethod<bool>(
            'isServiceRunning',
          ) ??
              false;

      if (!running) {
        _available = false;
        _error =
        'Сервис шагомера не запустился. Проверьте разрешения.';

        _safeNotify();
        return;
      }

      _androidStarted = true;

      _startAndroidPolling();

      debugPrint('[Pedometer/Android] Connected to native service');
    } on MissingPluginException catch (e) {
      debugPrint('[Pedometer/Android] Channel missing: $e');

      _error = 'Нативный сервис не собран. Пересоберите APK.';
      _available = false;

      _safeNotify();

      rethrow;
    }
  }

  Future<void> _refreshFromNative() async {
    final today =
        await _stepsChannel.invokeMethod<int>('getToday') ?? 0;

    final total =
        await _stepsChannel.invokeMethod<int>('getTotal') ?? 0;

    _lastStreamUpdate = DateTime.now();

    _applyNativeSteps(today, total);
  }

  Future<void> refreshFromNative() async {
    if (!Platform.isAndroid || !_androidStarted) return;

    try {
      await _refreshFromNative();
      await _pullPendingHistory();
    } catch (e) {
      debugPrint('[Pedometer] refreshFromNative: $e');
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onSteps') {
      _lastStreamUpdate = DateTime.now();

      final arguments = call.arguments as Map?;

      if (arguments == null) return null;

      _applyNativeSteps(
        (arguments['today'] as num?)?.toInt() ?? 0,
        (arguments['total'] as num?)?.toInt() ?? 0,
      );
    }

    return null;
  }

  void _applyNativeSteps(int today, int total) {
    _nativeToday = today;
    _nativeTotal = total;

    final now = DateTime.now();
    final key = _dateKey(now);

    if (key != _todayKey) {
      if (_todayKey.isNotEmpty) {
        unawaited(_persistHistory(_todayKey, _steps));
      }

      _todayKey = key;
      _hourlySteps = {};
      _steps = 0;

      _zone1Seconds = 0;
      _zone2Seconds = 0;
      _zone3Seconds = 0;

      _shownMilestones.clear();

      _hasCorrection = false;
      _hourlyAdd = {};
      _correctionSubHour = -1;
      _correctionSubVal = 0;

      unawaited(_persistCadenceZones());

      Future.microtask(_pullPendingHistory);
    }

    final delta = today - _steps;

    if (delta > 0) {
      _maybeApplyCorrection(delta, now);

      _hourlySteps[now.hour] =
          (_hourlySteps[now.hour] ?? 0) + delta;

      _lastStepTime = now;

      final cap = math.min(delta, 200);

      for (int i = 0; i < cap; i++) {
        _recentStepTimes.add(now);
      }

      _recentStepTimes.removeWhere(
            (time) => now.difference(time).inSeconds > 60,
      );

      _cadence = _recentStepTimes.length;

      _updateWalkingState();

      _snapshotTotal = today;
      _snapshotTimeMs = now.millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);
      _snapshotDay = key;

      unawaited(_persistSnapshot());
    } else if (delta < 0) {
      debugPrint(
        '[Pedometer/Android] Native today dropped '
            '($today < $_steps) — trusting native',
      );

      _hourlySteps = {};

      _hasCorrection = false;
      _hourlyAdd = {};
      _correctionSubHour = -1;
      _correctionSubVal = 0;
    }

    final changed = _steps != today;

    _steps = today;

    if (changed) {
      _persistThrottled();
      unawaited(_loadHistory());
      _safeNotify();
    }
  }

  void _maybeApplyCorrection(int delta, DateTime now) {
    if (delta < 100) return;
    if (_snapshotTimeMs == 0) return;
    if (_snapshotDay != _todayKey) return;

    final gapMs =
        now.millisecondsSinceEpoch - _snapshotTimeMs;

    if (gapMs < 30 * 60000) return;

    final currentHour = now.hour;
    final currentHourSteps =
        _hourlySteps[currentHour] ?? 0;

    if (currentHourSteps < delta) return;

    final startTime =
    DateTime.fromMillisecondsSinceEpoch(_snapshotTimeMs);

    final totalMinutes = gapMs / 60000.0;

    if (totalMinutes <= 0) return;

    final additions = <int, int>{};

    var cursor = startTime;

    while (cursor.isBefore(now)) {
      final nextHour = DateTime(
        cursor.year,
        cursor.month,
        cursor.day,
        cursor.hour + 1,
      );

      final end = nextHour.isAfter(now) ? now : nextHour;

      final minutes =
          end.difference(cursor).inMilliseconds / 60000.0;

      if (minutes > 0) {
        final portion =
        (delta * minutes / totalMinutes).round();

        if (portion > 0) {
          additions[cursor.hour] =
              (additions[cursor.hour] ?? 0) + portion;
        }
      }

      cursor = end;
    }

    if (additions.isEmpty) return;

    _correctionSubHour = currentHour;
    _correctionSubVal = delta;
    _hourlyAdd = additions;
    _hasCorrection = true;

    debugPrint(
      '[Pedometer] Hourly correction applied: '
          '-$delta from hour $currentHour, distributed: $additions',
    );
  }

  Future<void> _pullPendingHistory() async {
    if (!Platform.isAndroid) return;

    try {
      final pending =
          await _stepsChannel.invokeMethod<Map<dynamic, dynamic>>(
            'getPendingHistory',
          ) ??
              {};

      if (pending.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();

      for (final entry in pending.entries) {
        final dateKey = entry.key.toString();

        final count =
            (entry.value as num?)?.toInt() ?? 0;

        if (count <= 0) continue;

        final existing =
            prefs.getInt('$_kHistoryPrefix$dateKey') ?? 0;

        if (count > existing) {
          await prefs.setInt(
            '$_kHistoryPrefix$dateKey',
            count,
          );
        }

        await _stepsChannel.invokeMethod(
          'clearPendingHistory',
          {'date': dateKey},
        );
      }

      await _loadHistory();

      _safeNotify();

      debugPrint(
        '[Pedometer] Pulled ${pending.length} pending days',
      );
    } catch (e) {
      debugPrint('[Pedometer] pullPending: $e');
    }
  }

  void _startAndroidPolling() {
    _androidPollTimer?.cancel();

    _androidPollTimer = Timer.periodic(
      const Duration(seconds: 15),
          (_) async {
        try {
          await _refreshFromNative();
        } catch (_) {}
      },
    );
  }

  void _startWatchdog() {
    _watchdogTimer?.cancel();

    _watchdogTimer = Timer.periodic(
      const Duration(minutes: 5),
          (_) async {
        final silence =
        DateTime.now().difference(_lastStreamUpdate);

        if (silence.inMinutes < 30) return;

        debugPrint(
          '[Pedometer/Android] Watchdog: '
              'silent ${silence.inMinutes}m — reconnect',
        );

        try {
          await _stepsChannel.invokeMethod('start');
          await _refreshFromNative();
        } catch (e) {
          debugPrint(
            '[Pedometer/Android] Watchdog reconnect: $e',
          );
        }
      },
    );
  }

  // ═════════════════════════════════════════════════════════════════════
  // PERMISSIONS
  // ═════════════════════════════════════════════════════════════════════

  Future<void> checkPermissionStatus() async {
    if (Platform.isAndroid) {
      try {
        final status =
        await _stepsChannel.invokeMethod<Map>(
          'getSensorStatus',
        );

        if (status != null) {
          final hasPermission =
              status['activityRecognition'] as bool? ?? true;

          _permissionDenied = !hasPermission;

          if (!hasPermission) {
            _available = false;
          }

          _safeNotify();
          return;
        }
      } catch (_) {}
    }

    try {
      final status =
      await Permission.activityRecognition.status;

      _permissionDenied =
          status.isDenied || status.isPermanentlyDenied;

      if (_permissionDenied) {
        _available = false;
      }

      _safeNotify();
    } catch (_) {}
  }

  // ═════════════════════════════════════════════════════════════════════
  // iOS — HEALTHKIT + COREMOTION
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _initializeIOS() async {
    if (_iosHealthRequestInProgress) return;

    _iosHealthRequestInProgress = true;

    try {
      _iosHealthChannel.setMethodCallHandler(
        _handleIOSHealthCall,
      );

      // Сначала проверяем, доступен ли HealthKit.
      try {
        _iosHealthAvailable =
            await _iosHealthChannel.invokeMethod<bool>(
              'isAvailable',
            ) ??
                false;
      } on PlatformException catch (e) {
        _iosHealthError = e.message ?? e.code;
        _iosHealthAvailable = false;
      } on MissingPluginException catch (e) {
        _iosHealthError = e.message;
        _iosHealthAvailable = false;
      }

      if (_iosHealthAvailable) {
        // Сначала читаем сохранённый снимок — это полезно,
        // если приложение вернулось из фона.
        await _readCachedIOSHealth();

        // Затем запрашиваем разрешение и свежие данные.
        await _requestIOSHealthAuthorization();
      } else {
        debugPrint(
          '[Pedometer/iOS] HealthKit unavailable: $_iosHealthError',
        );
      }

      // CoreMotion остаётся дополнительным источником обновлений.
      _startIOSMotionStream();

      _available = true;
      _error = null;
    } catch (e) {
      _iosHealthError = '$e';

      debugPrint('[Pedometer/iOS] Initialization error: $e');

      // Даже если HealthKit недоступен, пробуем CoreMotion.
      _startIOSMotionStream();
    } finally {
      _iosHealthRequestInProgress = false;
      _safeNotify();
    }
  }

  Future<void> _requestIOSHealthAuthorization() async {
    if (!_iosHealthAvailable) return;

    try {
      final result =
      await _iosHealthChannel.invokeMethod<dynamic>(
        'requestAuthorization',
      );

      if (result is Map) {
        _applyIOSHealthSnapshot(result);

        _iosHealthBackgroundDeliveryEnabled =
            result['backgroundDeliveryEnabled'] as bool? ?? false;

        final deliveryError =
        result['backgroundDeliveryError']?.toString();

        if (deliveryError != null &&
            deliveryError.isNotEmpty) {
          _iosHealthError = deliveryError;
        }
      }

      _iosHealthInitialized = true;

      debugPrint(
        '[Pedometer/iOS] HealthKit authorization request completed',
      );
    } on PlatformException catch (e) {
      _iosHealthError = e.message ?? e.code;

      debugPrint(
        '[Pedometer/iOS] HealthKit authorization error: $_iosHealthError',
      );
    } on MissingPluginException catch (e) {
      _iosHealthError = e.message;

      debugPrint(
        '[Pedometer/iOS] HealthKit channel missing: $e',
      );
    }
  }

  Future<void> _readCachedIOSHealth() async {
    if (!_iosHealthAvailable) return;

    try {
      final result =
      await _iosHealthChannel.invokeMethod<dynamic>(
        'readCachedToday',
      );

      if (result is Map) {
        _applyIOSHealthSnapshot(result);
      }
    } catch (e) {
      debugPrint(
        '[Pedometer/iOS] Cached HealthKit read failed: $e',
      );
    }
  }

  Future<void> _refreshIOSHealthKit() async {
    if (!Platform.isIOS || !_iosHealthAvailable) return;

    try {
      final result =
      await _iosHealthChannel.invokeMethod<dynamic>(
        'refreshToday',
      );

      if (result is Map) {
        _applyIOSHealthSnapshot(result);
      }
    } on PlatformException catch (e) {
      _iosHealthError = e.message ?? e.code;

      debugPrint(
        '[Pedometer/iOS] HealthKit refresh error: $_iosHealthError',
      );
    } on MissingPluginException catch (e) {
      _iosHealthError = e.message;

      debugPrint(
        '[Pedometer/iOS] HealthKit refresh channel missing: $e',
      );
    }
  }

  Future<dynamic> _handleIOSHealthCall(MethodCall call) async {
    if (call.method == 'onHealthSteps') {
      final arguments = call.arguments;

      if (arguments is Map) {
        _applyIOSHealthSnapshot(arguments);
      }
    }

    return null;
  }

  /// Принимает снимок из AppDelegate.swift:
  ///
  /// {
  ///   "date": "yyyy-MM-dd",
  ///   "steps": 1234,
  ///   "hourly": {"8": 120, "9": 340}
  /// }
  ///
  /// HealthKit и CoreMotion не складываются.
  /// Для дневного значения используется максимум из источников,
  /// чтобы повторное получение снимка не добавляло шаги второй раз.
  void _applyIOSHealthSnapshot(Map<dynamic, dynamic> snapshot) {
    final now = DateTime.now();

    final receivedDate = snapshot['date']?.toString() ?? '';

    final receivedSteps =
        (snapshot['steps'] as num?)?.toInt() ?? 0;

    if (receivedSteps < 0) return;

    final currentDate = _dateKey(now);

    if (receivedDate.isNotEmpty &&
        receivedDate != currentDate) {
      debugPrint(
        '[Pedometer/iOS] Ignoring snapshot for another date: '
            '$receivedDate',
      );
      return;
    }

    _handleDayRollover(now);

    final previousSteps = _steps;

    // Не прибавляем HealthKit к CoreMotion.
    // Это два источника одного и того же дневного счётчика.
    final mergedSteps = math.max(_steps, receivedSteps);

    final hourlyRaw = snapshot['hourly'];

    final parsedHourly = <int, int>{};

    if (hourlyRaw is Map) {
      for (final entry in hourlyRaw.entries) {
        final hour = int.tryParse(entry.key.toString());
        final count = (entry.value as num?)?.toInt();

        if (hour == null || count == null) continue;
        if (hour < 0 || hour > 23 || count < 0) continue;

        parsedHourly[hour] = count;
      }
    }

    // Часовую статистику HealthKit используем только тогда,
    // когда её сумма не меньше локального дневного значения.
    final hourlyTotal = parsedHourly.values.fold<int>(
      0,
          (sum, value) => sum + value,
    );

    if (parsedHourly.isNotEmpty &&
        hourlyTotal >= mergedSteps &&
        receivedSteps >= previousSteps) {
      _hourlySteps = parsedHourly;
    } else if (receivedSteps > previousSteps &&
        parsedHourly.isEmpty) {
      // Если часовая разбивка не пришла, не теряем локальную.
      debugPrint(
        '[Pedometer/iOS] HealthKit snapshot has no hourly data',
      );
    }

    if (mergedSteps > _steps) {
      final delta = mergedSteps - _steps;

      _steps = mergedSteps;

      _lastStepTime = now;

      final cap = math.min(delta, 200);

      for (int i = 0; i < cap; i++) {
        _recentStepTimes.add(now);
      }

      _recentStepTimes.removeWhere(
            (time) => now.difference(time).inSeconds > 60,
      );

      _cadence = _recentStepTimes.length;

      _updateWalkingState();

      _persistThrottled();

      unawaited(_persistHistory(_todayKey, _steps));
      unawaited(_loadHistory());

      debugPrint(
        '[Pedometer/iOS] Steps updated from HealthKit: $_steps',
      );
    } else if (parsedHourly.isNotEmpty &&
        receivedSteps == _steps) {
      // Обновилась разбивка по часам, но общий счётчик прежний.
      _safeNotify();
    }

    _snapshotDay = _todayKey;
    _snapshotTotal = _steps;
    _snapshotTimeMs = now.millisecondsSinceEpoch;
    _snapshotHourly = Map<int, int>.from(_hourlySteps);

    unawaited(_persistSnapshot());

    _lastStreamUpdate = now;

    _safeNotify();
  }

  void _startIOSMotionStream() {
    _iosBaseline = -1;

    _iosStepsSub?.cancel();

    _iosStepsSub =
        ios_pedometer.Pedometer.stepCountStream.listen(
          _onStepsIOS,
          onError: (error) {
            debugPrint('[Pedometer/iOS] CoreMotion error: $error');

            // Ошибка CoreMotion не должна сбрасывать данные HealthKit.
            _error = '$error';

            _safeNotify();
          },
        );
  }

  void _onStepsIOS(ios_pedometer.StepCount event) {
    _lastStreamUpdate = DateTime.now();

    final now = DateTime.now();

    _handleDayRollover(now);

    if (_iosBaseline < 0) {
      // Поток CoreMotion может возвращать накопленное значение
      // с начала суток. Учитываем уже имеющееся значение провайдера.
      _iosBaseline = event.steps - _steps;

      return;
    }

    final streamToday = event.steps - _iosBaseline;

    if (streamToday < 0) {
      _iosBaseline = event.steps - _steps;
      return;
    }

    // CoreMotion и HealthKit не суммируем.
    // Если CoreMotion показывает больше, обновляем локальный счётчик.
    if (streamToday <= _steps) return;

    final delta = streamToday - _steps;

    _steps = streamToday;

    _hourlySteps[now.hour] =
        (_hourlySteps[now.hour] ?? 0) + delta;

    _lastStepTime = now;

    final cap = math.min(delta, 200);

    for (int i = 0; i < cap; i++) {
      _recentStepTimes.add(now);
    }

    _recentStepTimes.removeWhere(
          (time) => now.difference(time).inSeconds > 60,
    );

    _cadence = _recentStepTimes.length;

    _updateWalkingState();

    _snapshotTotal = _steps;
    _snapshotTimeMs = now.millisecondsSinceEpoch;
    _snapshotHourly = Map<int, int>.from(_hourlySteps);
    _snapshotDay = _todayKey;

    _persistThrottled();

    unawaited(_persistHistory(_todayKey, _steps));
    unawaited(_persistSnapshot());
    unawaited(_loadHistory());

    _safeNotify();
  }

  /// Общая обработка смены календарного дня.
  void _handleDayRollover(DateTime now) {
    final key = _dateKey(now);

    if (key == _todayKey) return;

    if (_todayKey.isNotEmpty) {
      unawaited(_persistHistory(_todayKey, _steps));
    }

    _todayKey = key;

    _steps = 0;
    _nativeToday = 0;

    _hourlySteps = {};

    _iosBaseline = -1;

    _zone1Seconds = 0;
    _zone2Seconds = 0;
    _zone3Seconds = 0;

    _shownMilestones.clear();

    _hasCorrection = false;
    _hourlyAdd = {};

    _correctionSubHour = -1;
    _correctionSubVal = 0;

    _snapshotDay = key;
    _snapshotTotal = 0;
    _snapshotTimeMs = now.millisecondsSinceEpoch;
    _snapshotHourly = {};

    unawaited(_persistCadenceZones());
    unawaited(_persistSnapshot());
    unawaited(_loadHistory());

    debugPrint('[Pedometer] New day: $key');
  }

  // ═════════════════════════════════════════════════════════════════════
  // CADENCE / WALKING
  // ═════════════════════════════════════════════════════════════════════

  void _startCadenceTimer() {
    _cadenceTimer?.cancel();

    _cadenceTimer = Timer.periodic(
      const Duration(seconds: 5),
          (_) {
        if (_disposed) return;

        final wasWalking = _isWalking;
        final oldCadence = _cadence;

        _updateWalkingState();

        if (_isWalking || _recentStepTimes.isNotEmpty) {
          _cadence = cadence;

          if (_cadence < 100) {
            _zone1Seconds += 5;
          } else if (_cadence <= 120) {
            _zone2Seconds += 5;
          } else {
            _zone3Seconds += 5;
          }

          unawaited(_persistCadenceZones());

          if (wasWalking != _isWalking ||
              oldCadence != _cadence) {
            _safeNotify();
          }
        }
      },
    );
  }

  void _updateWalkingState() {
    final now = DateTime.now();

    if (_lastStepTime != null &&
        now.difference(_lastStepTime!).inSeconds < 10) {
      if (!_isWalking) {
        _isWalking = true;
        _walkStartTime ??= now;

        _safeNotify();
      }

      if (_walkStartTime != null &&
          now.difference(_walkStartTime!).inMinutes >= 5 &&
          !_isContinuousWalk) {
        _isContinuousWalk = true;

        _walkTimer?.cancel();

        _walkTimer = Timer.periodic(
          const Duration(seconds: 1),
              (_) {
            if (_disposed) return;

            _walkDuration += const Duration(seconds: 1);

            _safeNotify();
          },
        );
      }
    } else if (_isWalking) {
      _isWalking = false;
      _walkStartTime = null;

      if (_isContinuousWalk) {
        _isContinuousWalk = false;

        _walkTimer?.cancel();

        _walkDuration = Duration.zero;
      }

      _safeNotify();
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // PERSISTENCE
  // ═════════════════════════════════════════════════════════════════════

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    _todayKey = _dateKey(DateTime.now());

    _heightCm = prefs.getDouble(_kHeight) ?? 175.0;
    _weightKg = prefs.getDouble(_kWeight) ?? 70.0;

    if (_acknowledgedAchievements.isEmpty) {
      _acknowledgedAchievements.addAll(
        prefs.getStringList(_kAckAchievements) ?? [],
      );
    }

    final savedDate = prefs.getString(_kDate);

    if (savedDate != _todayKey) {
      if (savedDate != null) {
        await prefs.setInt(
          '$_kHistoryPrefix$savedDate',
          prefs.getInt(_kSteps) ?? 0,
        );
      }

      _steps = 0;
      _hourlySteps = {};

      _zone1Seconds = 0;
      _zone2Seconds = 0;
      _zone3Seconds = 0;

      _shownMilestones.clear();

      await prefs.setString(_kDate, _todayKey);
      await prefs.setInt(_kSteps, 0);

      await prefs.remove(_kHourly);
      await prefs.remove(_kCadence1);
      await prefs.remove(_kCadence2);
      await prefs.remove(_kCadence3);
    } else {
      _steps = prefs.getInt(_kSteps) ?? 0;

      _zone1Seconds = prefs.getInt(_kCadence1) ?? 0;
      _zone2Seconds = prefs.getInt(_kCadence2) ?? 0;
      _zone3Seconds = prefs.getInt(_kCadence3) ?? 0;

      final rawHourly = prefs.getString(_kHourly);

      if (rawHourly != null && rawHourly.isNotEmpty) {
        try {
          final decoded =
          jsonDecode(rawHourly) as Map<String, dynamic>;

          _hourlySteps = decoded.map(
                (key, value) => MapEntry(
              int.parse(key),
              (value as num).toInt(),
            ),
          );
        } catch (_) {
          _hourlySteps = {};
        }
      }
    }

    _goal = prefs.getInt(_kGoal) ?? 10000;

    await _loadHistory();
  }

  Future<void> _loadSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final raw = prefs.getString(_kSnapshot);

      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw);

      if (decoded is! Map<String, dynamic>) return;

      _snapshotTotal =
          (decoded['total'] as num?)?.toInt() ?? 0;

      _snapshotTimeMs =
          (decoded['t'] as num?)?.toInt() ?? 0;

      _snapshotDay = decoded['day'] as String? ?? '';

      final hours = decoded['hours'];

      if (hours is Map<String, dynamic>) {
        _snapshotHourly = hours.map(
              (key, value) => MapEntry(
            int.tryParse(key) ?? 0,
            (value as num).toInt(),
          ),
        );
      }
    } catch (e) {
      debugPrint('[Pedometer] loadSnapshot: $e');
    }
  }

  Future<void> _persistSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        _kSnapshot,
        jsonEncode({
          'day': _snapshotDay,
          'total': _snapshotTotal,
          't': _snapshotTimeMs,
          'hours': _snapshotHourly.map(
                (key, value) => MapEntry(key.toString(), value),
          ),
        }),
      );
    } catch (e) {
      debugPrint('[Pedometer] persistSnapshot: $e');
    }
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();

    final keys = prefs
        .getKeys()
        .where((key) => key.startsWith(_kHistoryPrefix))
        .toList()
      ..sort();

    _history = [];

    for (final key in keys) {
      final dateString =
      key.replaceFirst(_kHistoryPrefix, '');

      final parts = dateString.split('-');

      if (parts.length != 3) continue;

      try {
        final date = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );

        _history.add(
          StepDay(
            date: date,
            steps: prefs.getInt(key) ?? 0,
          ),
        );
      } catch (_) {}
    }

    final today = DateTime.now();
    final todayKey = _dateKey(today);

    bool foundToday = false;

    for (int i = 0; i < _history.length; i++) {
      if (_dateKey(_history[i].date) == todayKey) {
        _history[i] = StepDay(
          date: _history[i].date,
          steps: _steps,
        );

        foundToday = true;
        break;
      }
    }

    if (!foundToday) {
      _history.add(
        StepDay(
          date: today,
          steps: _steps,
        ),
      );
    }

    _history.sort((a, b) => a.date.compareTo(b.date));
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt(_kSteps, _steps);
      await prefs.setString(_kDate, _todayKey);

      await prefs.setString(
        _kHourly,
        jsonEncode(
          _hourlySteps.map(
                (key, value) => MapEntry(key.toString(), value),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[Pedometer] persist: $e');
    }
  }

  void _persistThrottled() {
    final now = DateTime.now();

    if (_lastPersist == null ||
        now.difference(_lastPersist!).inSeconds >= 5) {
      _lastPersist = now;

      unawaited(_persist());
    }
  }

  Future<void> _persistHistory(
      String dateKey,
      int count,
      ) async {
    if (dateKey.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(
      '$_kHistoryPrefix$dateKey',
      count,
    );
  }

  Future<void> _persistCadenceZones() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_kCadence1, _zone1Seconds);
    await prefs.setInt(_kCadence2, _zone2Seconds);
    await prefs.setInt(_kCadence3, _zone3Seconds);
  }

  // ═════════════════════════════════════════════════════════════════════
  // PUBLIC API
  // ═════════════════════════════════════════════════════════════════════

  Future<void> setGoal(int value) async {
    if (value < 100) return;

    _goal = value;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_kGoal, value);

    _safeNotify();
  }

  Future<void> setCalibration(
      double height,
      double weight,
      ) async {
    _heightCm = height;
    _weightKg = weight;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(_kHeight, height);
    await prefs.setDouble(_kWeight, weight);

    _safeNotify();
  }

  Future<void> retryPermission() async {
    _permissionDenied = false;
    _error = null;
    _available = true;

    _initialized = false;
    _androidStarted = false;

    _androidPollTimer?.cancel();
    _watchdogTimer?.cancel();

    await _iosStepsSub?.cancel();

    await init();
  }

  Future<void> openSystemSettings() => openAppSettings();

  Future<void> requestBatteryOptimization() async {
    if (!Platform.isAndroid) return;

    try {
      await _bootChannel.invokeMethod(
        'requestIgnoreBatteryOptimizations',
      );
    } catch (e) {
      debugPrint('[Pedometer] battery: $e');
    }
  }

  /// Принудительное обновление данных.
  ///
  /// Можно вызывать при ручном обновлении экрана шагомера.
  Future<void> refresh() async {
    if (Platform.isAndroid) {
      await refreshFromNative();
    } else if (Platform.isIOS) {
      await _refreshIOSHealthKit();
    }
  }

  // ═════════════════════════════════════════════════════════════════════
  // QUESTS
  // ═════════════════════════════════════════════════════════════════════

  List<DailyQuest> get quests {
    final hour = DateTime.now().hour;

    final morning = _hourlySteps.entries
        .where((entry) => entry.key < 10)
        .fold<int>(0, (sum, entry) => sum + entry.value);

    final night = _hourlySteps.entries
        .where((entry) => entry.key >= 22)
        .fold<int>(0, (sum, entry) => sum + entry.value);

    return [
      DailyQuest(
        id: 'morning',
        title: 'Ранняя птичка',
        subtitle: 'Сделай 1000 шагов до 10:00',
        isCompleted: morning >= 1000,
        progress: (morning / 1000).clamp(0.0, 1.0),
      ),
      DailyQuest(
        id: 'half',
        title: 'Половина пути',
        subtitle: 'Достигни 50% дневной цели',
        isCompleted: _steps >= (_goal / 2),
        progress: (_steps / (_goal / 2)).clamp(0.0, 1.0),
      ),
      DailyQuest(
        id: 'full',
        title: 'Цель дня',
        subtitle: 'Выполни дневную норму',
        isCompleted: _steps >= _goal,
        progress: (_steps / _goal).clamp(0.0, 1.0),
      ),
      DailyQuest(
        id: 'fast',
        title: 'Скороход',
        subtitle: 'Удерживай темп > 120 шаг/мин',
        isCompleted: cadence > 120,
        progress: (cadence / 120).clamp(0.0, 1.0),
      ),
      DailyQuest(
        id: 'night',
        title: 'Ночной гуляка',
        subtitle: 'Пройди 500 шагов после 22:00',
        isCompleted: night >= 500,
        progress: (night / 500).clamp(0.0, 1.0),
      ),
      if (hour >= 18)
        DailyQuest(
          id: 'evening',
          title: 'Вечерний рывок',
          subtitle: 'Доберись до цели до конца дня',
          isCompleted: _steps >= _goal,
          progress: (_steps / _goal).clamp(0.0, 1.0),
        ),
    ];
  }

  // ═════════════════════════════════════════════════════════════════════
  // ACHIEVEMENTS
  // ═════════════════════════════════════════════════════════════════════

  List<Achievement> get achievements {
    final totalSteps = totalStepsAllTime;
    final totalCalories = totalCaloriesAllTime;

    final maxHistoryDay = _history.fold<int>(
      0,
          (maximum, day) =>
      day.steps > maximum ? day.steps : maximum,
    );

    final maxDay = math.max(maxHistoryDay, _steps);

    return [
      Achievement(
        id: 'first',
        emoji: '👟',
        title: 'Первый шаг',
        description: '1 шаг',
        unlocked: totalSteps > 0,
      ),
      Achievement(
        id: '5k',
        emoji: '🚶',
        title: '5 000',
        description: '5 000 за день',
        unlocked: maxDay >= 5000,
      ),
      Achievement(
        id: '10k',
        emoji: '🔥',
        title: '10 000',
        description: '10 000 за день',
        unlocked: maxDay >= 10000,
      ),
      Achievement(
        id: '15k',
        emoji: '⚡',
        title: '15 000',
        description: '15 000 за день',
        unlocked: maxDay >= 15000,
      ),
      Achievement(
        id: '20k',
        emoji: '🏃',
        title: '20 000',
        description: '20 000 за день',
        unlocked: maxDay >= 20000,
      ),
      Achievement(
        id: 'st3',
        emoji: '✨',
        title: 'Серия 3',
        description: '3 дня подряд',
        unlocked: currentStreak >= 3,
      ),
      Achievement(
        id: 'st7',
        emoji: '🌟',
        title: 'Серия 7',
        description: '7 дней подряд',
        unlocked: currentStreak >= 7,
      ),
      Achievement(
        id: 'st30',
        emoji: '👑',
        title: 'Серия 30',
        description: '30 дней подряд',
        unlocked: currentStreak >= 30,
      ),
      Achievement(
        id: 'd10',
        emoji: '🚩',
        title: '10 км',
        description: '10 км суммарно',
        unlocked: totalDistanceKmAllTime >= 10,
      ),
      Achievement(
        id: 'd100',
        emoji: '🌍',
        title: '100 км',
        description: '100 км суммарно',
        unlocked: totalDistanceKmAllTime >= 100,
      ),
      Achievement(
        id: 'mar',
        emoji: '🏅',
        title: 'Марафон',
        description: '42 км суммарно',
        unlocked: totalDistanceKmAllTime >= 42.2,
      ),
      Achievement(
        id: 's100k',
        emoji: '💯',
        title: '100 000',
        description: '100 000 шагов всего',
        unlocked: totalSteps >= 100000,
      ),
      Achievement(
        id: 'c5k',
        emoji: '🔥',
        title: '5 000 ккал',
        description: '5 000 ккал сожжено',
        unlocked: totalCalories >= 5000,
      ),
      Achievement(
        id: 'c10k',
        emoji: '💥',
        title: '10 000 ккал',
        description: '10 000 ккал сожжено',
        unlocked: totalCalories >= 10000,
      ),
    ];
  }

  // ═════════════════════════════════════════════════════════════════════
  // DATE
  // ═════════════════════════════════════════════════════════════════════

  String _dateKey(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ═════════════════════════════════════════════════════════════════════
  // DISPOSE
  // ═════════════════════════════════════════════════════════════════════

  @override
  void dispose() {
    _disposed = true;

    WidgetsBinding.instance.removeObserver(this);

    _walkTimer?.cancel();
    _cadenceTimer?.cancel();
    _androidPollTimer?.cancel();
    _watchdogTimer?.cancel();

    _iosStepsSub?.cancel();

    _stepsChannel.setMethodCallHandler(null);
    _iosHealthChannel.setMethodCallHandler(null);

    super.dispose();
  }
}
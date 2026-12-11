// features/fitness/providers/pedometer_provider.dart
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

class StepDay {
  final DateTime date;
  final int steps;
  const StepDay({required this.date, required this.steps});
}

class DailyQuest {
  final String id, title, subtitle;
  final bool isCompleted;
  final double progress;
  const DailyQuest({
    required this.id, required this.title, required this.subtitle,
    required this.isCompleted, required this.progress,
  });
}

class Achievement {
  final String id, emoji, title, description;
  final bool unlocked;
  const Achievement({
    required this.id, required this.emoji, required this.title,
    required this.description, required this.unlocked,
  });
}

class PedometerProvider extends ChangeNotifier with WidgetsBindingObserver {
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

  static const _bootChannel = MethodChannel('com.example.zal_life/boot');
  static const _stepsChannel = MethodChannel('com.example.zal_life/steps');

  int _steps = 0;
  int _goal = 10000;
  String _todayKey = '';

  int _nativeToday = 0;
  int _nativeTotal = 0;
  bool _androidStarted = false;
  Timer? _androidPollTimer;
  DateTime _lastStreamUpdate = DateTime.now();

  StreamSubscription<ios_pedometer.StepCount>? _iosStepsSub;
  int _iosBaseline = -1;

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

  // ── Снимок состояния для коррекции часов после фона ────────────────
  int _snapshotTotal = 0;
  int _snapshotTimeMs = 0;
  Map<int, int> _snapshotHourly = {};
  String _snapshotDay = '';

  // ── Активная коррекция: "расклейка" слипшегося куска ─────────────
  Map<int, int> _hourlyAdd = {};
  int _correctionSubHour = -1;
  int _correctionSubVal = 0;
  bool _hasCorrection = false;

  // ─── Геттеры ───
  int get steps => _steps;
  int get goal => _goal;
  double get progress => _goal > 0 ? (_steps / _goal).clamp(0.0, 1.0) : 0.0;
  int get remaining => (_goal - _steps).clamp(0, _goal);
  bool get goalReached => _steps >= _goal;
  bool get isWalking => _isWalking;
  bool get available => _available;
  bool get permissionDenied => _permissionDenied;
  bool get isDataLoaded => _dataLoaded;
  String? get error => _error;
  double get heightCm => _heightCm;
  double get weightKg => _weightKg;

  Map<int, int> get hourlySteps => _hourlySteps;

  Map<int, int> get correctedHourlySteps {
    if (!_hasCorrection) return Map.unmodifiable(_hourlySteps);
    final result = Map<int, int>.from(_hourlySteps);
    if (_correctionSubHour >= 0 && _correctionSubVal > 0) {
      final v = (result[_correctionSubHour] ?? 0) - _correctionSubVal;
      result[_correctionSubHour] = v < 0 ? 0 : v;
    }
    _hourlyAdd.forEach((hour, add) {
      result[hour] = (result[hour] ?? 0) + add;
    });
    return Map.unmodifiable(result);
  }

  bool isHourCorrected(int hour) =>
      _hasCorrection && (_hourlyAdd[hour] ?? 0) > 0;

  bool get hasHourlyCorrection => _hasCorrection;

  List<StepDay> get history => _history;

  int get cadence {
    final now = DateTime.now();
    _recentStepTimes.removeWhere((t) => now.difference(t).inSeconds > 60);
    if (_recentStepTimes.isEmpty) return _isWalking ? 90 : 0;
    return _recentStepTimes.length;
  }

  double get zone1Minutes => _zone1Seconds / 60.0;
  double get zone2Minutes => _zone2Seconds / 60.0;
  double get zone3Minutes => _zone3Seconds / 60.0;
  bool get isContinuousWalk => _isContinuousWalk;
  Duration get walkDuration => _walkDuration;

  double get distanceKm => (_steps * (_heightCm * 0.415) / 100000.0);
  double get calories => _steps * (_weightKg * 0.0005);
  int get activeMinutes => (_steps / 100).round();
  bool get isOnFire => _steps > (_goal * 1.5);

  double get averageSpeed {
    if (activeMinutes == 0) return 0.0;
    return (distanceKm / (activeMinutes / 60.0)).clamp(0.0, 20.0);
  }

  double get totalDistanceKmAllTime => _history.fold<double>(
      0, (s, d) => s + (d.steps * (_heightCm * 0.415) / 100000.0));

  int get totalStepsAllTime {
    final s = _history.fold<int>(0, (a, d) => a + d.steps);
    return math.max(s, _nativeTotal);
  }

  double get totalCaloriesAllTime => _history.fold<double>(
      0, (s, d) => s + (d.steps * (_weightKg * 0.0005)));

  int get weeklySteps {
    final l = _history.length > 7 ? _history.sublist(_history.length - 7) : _history;
    return l.fold<int>(0, (s, d) => s + d.steps);
  }

  double get weeklyDistance {
    final l = _history.length > 7 ? _history.sublist(_history.length - 7) : _history;
    return l.fold<double>(0, (s, d) => s + (d.steps * (_heightCm * 0.415) / 100000.0));
  }

  int get bestDaySteps {
    if (_history.isEmpty) return _steps;
    final m = _history.fold<int>(0, (a, d) => d.steps > a ? d.steps : a);
    return math.max(m, _steps);
  }

  int get activityScore {
    double s = 0;
    s += progress * 40;
    s += (distanceKm / 8.0).clamp(0.0, 1.0) * 20;
    s += (calories / 500.0).clamp(0.0, 1.0) * 20;
    s += (activeMinutes / 30.0).clamp(0.0, 1.0) * 20;
    return s.round().clamp(0, 100);
  }

  int get currentStreak {
    if (_history.isEmpty) return 0;
    int s = 0;
    for (int i = _history.length - 2; i >= 0; i--) {
      if (_history[i].steps >= _goal) { s++; } else { break; }
    }
    if (_steps >= _goal) s++;
    return s;
  }

  int get level => (totalStepsAllTime / 50000).floor() + 1;
  double get levelProgress => (totalStepsAllTime % 50000) / 50000;
  int get stepsToNextLevel => 50000 - (totalStepsAllTime % 50000);
  int get achievementPoints => achievements.where((a) => a.unlocked).length * 10;

  double get monthlyProjection {
    if (_history.length < 2) return totalDistanceKmAllTime;
    final avg = weeklyDistance / 7;
    final n = DateTime.now();
    return avg * DateTime(n.year, n.month + 1, 0).day;
  }

  int get lastWeekSteps {
    if (_history.length < 8) return 0;
    final e = _history.length - 7;
    final s = math.max(0, e - 7);
    return _history.sublist(s, e).fold<int>(0, (a, d) => a + d.steps);
  }

  int get weekDiffPercent {
    final lw = lastWeekSteps;
    if (lw == 0) return weeklySteps > 0 ? 100 : 0;
    return ((weeklySteps - lw) / lw * 100).round();
  }

  int? get pendingMilestone {
    const m = [1000, 2000, 5000, 10000, 15000, 20000, 30000];
    for (final v in m.reversed) {
      if (_steps >= v && !_shownMilestones.contains(v)) return v;
    }
    return null;
  }

  List<Achievement> get newAchievements => achievements
      .where((a) => a.unlocked && !_acknowledgedAchievements.contains(a.id))
      .toList();

  Future<void> acknowledgeMilestone(int m) async => _shownMilestones.add(m);

  Future<void> acknowledgeAchievements() async {
    final p = newAchievements;
    if (p.isEmpty) return;
    for (final a in p) _acknowledgedAchievements.add(a.id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kAckAchievements, _acknowledgedAchievements.toList());
  }

  // ═══════════════════════════════════════════════════════
  //  Безопасный notify — защита от dispose
  // ═══════════════════════════════════════════════════════
  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════
  //  INIT
  // ═══════════════════════════════════════════════════════
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);

    // ─── 1. Запрос разрешений (Android) ───
    //     НЕ проверяем isPermanentlyDenied — permission_handler врёт на Android 14+.
    //     Единственная достоверная проверка — нативная через getSensorStatus.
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

      // ─── 2. Единственная достоверная проверка — нативная ───
      Map<dynamic, dynamic>? status;
      try {
        status = await _stepsChannel.invokeMethod<Map>('getSensorStatus');
      } catch (e) {
        debugPrint('[Pedometer] getSensorStatus unavailable: $e');
      }

      if (status != null) {
        final hasPerm = status['activityRecognition'] as bool? ?? false;
        final hasSensor = status['stepCounter'] as bool? ?? false;

        if (!hasPerm) {
          _permissionDenied = true;
          _available = false;
          _error = 'Нет разрешения на физическую активность. '
              'Разрешите в настройках → Разрешения.';
          _dataLoaded = true;
          _safeNotify();
          debugPrint('[Pedometer/Android] ❌ ACTIVITY_RECOGNITION denied');
          return;
        }
        if (!hasSensor) {
          _available = false;
          _error = 'Устройство не поддерживает датчик шагов';
          _dataLoaded = true;
          _safeNotify();
          debugPrint('[Pedometer/Android] ❌ No step sensor');
          return;
        }
      }
    }

    await _startTracking();
    _startCadenceTimer();
    if (Platform.isAndroid) _startWatchdog();

    _dataLoaded = true;
    _safeNotify();
  }

  Future<void> _startTracking() async {
    try {
      if (Platform.isIOS) {
        _startIOS();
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

  // ═══════════════════════════════════════════════════════
  //  LIFECYCLE — снимок при уходе в фон, коррекция при возврате
  // ═══════════════════════════════════════════════════════
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _snapshotDay = _todayKey;
      _snapshotTotal = _steps;
      _snapshotTimeMs = DateTime.now().millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);
      _persistSnapshot();
      _persist();
    } else if (state == AppLifecycleState.resumed) {
      if (Platform.isIOS) {
        _startIOS();
      } else if (_androidStarted) {
        _refreshFromNative().catchError((e) {
          debugPrint('[Pedometer/Android] resume refresh: $e');
        });
        _pullPendingHistory();
        // проверка что сервис не был убит системой
        _stepsChannel.invokeMethod<bool>('isServiceRunning').then((running) {
          if (running == false && !_disposed) {
            debugPrint('[Pedometer/Android] ⚠️ Service died, reconnecting');
            _androidStarted = false;
            _initAndroid();
          }
        }).catchError((_) {});
      }
    }
  }

  // ═══════════════════════════════════════════════════════
  //  ANDROID
  // ═══════════════════════════════════════════════════════
  Future<void> _initAndroid() async {
    if (_androidStarted) return;
    try {
      _stepsChannel.setMethodCallHandler(_handleNativeCall);

      // ─── 1. Проверка нативного состояния ───
      Map<dynamic, dynamic>? status;
      try {
        status = await _stepsChannel.invokeMethod<Map>('getSensorStatus');
      } catch (e) {
        debugPrint('[Pedometer/Android] getSensorStatus unavailable: $e');
      }

      if (status != null) {
        final hasPerm = status['activityRecognition'] as bool? ?? false;
        final hasSensor = status['stepCounter'] as bool? ?? false;

        if (!hasPerm) {
          _permissionDenied = true;
          _available = false;
          _error = 'Нет разрешения на физическую активность. '
              'Разрешите в настройках → Разрешения.';
          _safeNotify();
          debugPrint('[Pedometer/Android] ❌ ACTIVITY_RECOGNITION denied');
          return;
        }
        if (!hasSensor) {
          _available = false;
          _error = 'Устройство не поддерживает датчик шагов';
          _safeNotify();
          debugPrint('[Pedometer/Android] ❌ No step sensor');
          return;
        }
      }

      // ─── 2. Синхронизация ───
      await _refreshFromNative();
      await _pullPendingHistory();

      // ─── 3. Старт сервиса ───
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

      // ─── 4. Проверяем что сервис реально жив ───
      final running = await _stepsChannel
          .invokeMethod<bool>('isServiceRunning') ?? false;
      if (!running) {
        _available = false;
        _error = 'Сервис шагомера не запустился. Проверьте разрешения.';
        _safeNotify();
        debugPrint('[Pedometer/Android] ❌ Service not running after start');
        return;
      }

      _androidStarted = true;
      _startAndroidPolling();
      debugPrint('[Pedometer/Android] ✅ Connected to native service');
    } on MissingPluginException catch (e) {
      debugPrint('[Pedometer/Android] ❌ Channel missing: $e');
      _error = 'Нативный сервис не собран. Пересоберите APK.';
      _available = false;
      _safeNotify();
      rethrow;
    }
  }

  Future<void> _refreshFromNative() async {
    final t = await _stepsChannel.invokeMethod<int>('getToday') ?? 0;
    final a = await _stepsChannel.invokeMethod<int>('getTotal') ?? 0;
    _lastStreamUpdate = DateTime.now();
    _applyNativeSteps(t, a);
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
      final m = call.arguments as Map?;
      if (m == null) return null;
      _applyNativeSteps(
        (m['today'] as num?)?.toInt() ?? 0,
        (m['total'] as num?)?.toInt() ?? 0,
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
      if (_todayKey.isNotEmpty) _persistHistory(_todayKey, _steps);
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
      _persistCadenceZones();
      Future.microtask(() => _pullPendingHistory());
    }

    final delta = today - _steps;
    if (delta > 0) {
      _maybeApplyCorrection(delta, now);

      _hourlySteps[now.hour] = (_hourlySteps[now.hour] ?? 0) + delta;
      _lastStepTime = now;
      final cap = math.min(delta, 200);
      for (int i = 0; i < cap; i++) {
        _recentStepTimes.add(now);
      }
      _recentStepTimes.removeWhere((t) => now.difference(t).inSeconds > 60);
      _cadence = _recentStepTimes.length;
      _updateWalkingState();

      _snapshotTotal = today;
      _snapshotTimeMs = now.millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);
      _snapshotDay = key;
      _persistSnapshot();
    } else if (delta < 0) {
      debugPrint('[Pedometer/Android] native today dropped '
          '($today < $_steps) — trusting native');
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
      _loadHistory();
      _safeNotify();
    }
  }

  void _maybeApplyCorrection(int delta, DateTime now) {
    if (delta < 100) return;
    if (_snapshotTimeMs == 0) return;
    if (_snapshotDay != _todayKey) return;

    final gapMs = now.millisecondsSinceEpoch - _snapshotTimeMs;
    if (gapMs < 30 * 60000) return;

    final curHour = now.hour;
    final currentHourSteps = _hourlySteps[curHour] ?? 0;
    if (currentHourSteps < delta) return;

    final startTime = DateTime.fromMillisecondsSinceEpoch(_snapshotTimeMs);
    final totalMinutes = gapMs / 60000.0;
    if (totalMinutes <= 0) return;

    final adds = <int, int>{};
    var cursor = startTime;

    while (cursor.isBefore(now)) {
      final nextHour = DateTime(
        cursor.year, cursor.month, cursor.day, cursor.hour + 1,
      );
      final end = nextHour.isAfter(now) ? now : nextHour;
      final minutes = end.difference(cursor).inMilliseconds / 60000.0;
      if (minutes > 0) {
        final portion = (delta * minutes / totalMinutes).round();
        if (portion > 0) {
          adds[cursor.hour] = (adds[cursor.hour] ?? 0) + portion;
        }
      }
      cursor = end;
    }

    if (adds.isEmpty) return;

    _correctionSubHour = curHour;
    _correctionSubVal = delta;
    _hourlyAdd = adds;
    _hasCorrection = true;

    debugPrint('[Pedometer] Hourly correction applied: '
        '-$delta from hour $curHour, distributed: $adds');
  }

  Future<void> _pullPendingHistory() async {
    if (!Platform.isAndroid) return;
    try {
      final pending = await _stepsChannel
          .invokeMethod<Map<dynamic, dynamic>>('getPendingHistory') ?? {};
      if (pending.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      for (final e in pending.entries) {
        final dateKey = e.key.toString();
        final count = (e.value as num?)?.toInt() ?? 0;
        if (count <= 0) continue;
        final existing = prefs.getInt('$_kHistoryPrefix$dateKey') ?? 0;
        if (count > existing) {
          await prefs.setInt('$_kHistoryPrefix$dateKey', count);
        }
        await _stepsChannel.invokeMethod('clearPendingHistory', {'date': dateKey});
      }
      await _loadHistory();
      _safeNotify();
      debugPrint('[Pedometer] pulled ${pending.length} pending days');
    } catch (e) {
      debugPrint('[Pedometer] pullPending: $e');
    }
  }

  void _startAndroidPolling() {
    _androidPollTimer?.cancel();
    _androidPollTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      try { await _refreshFromNative(); } catch (_) {}
    });
  }

  void _startWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      final silence = DateTime.now().difference(_lastStreamUpdate);
      if (silence.inMinutes < 30) return;
      debugPrint('[Pedometer/Android] Watchdog: silent ${silence.inMinutes}m — reconnect');
      try {
        await _stepsChannel.invokeMethod('start');
        await _refreshFromNative();
      } catch (e) {
        debugPrint('[Pedometer/Android] Watchdog reconnect: $e');
      }
    });
  }

  Future<void> checkPermissionStatus() async {
    // Нативная проверка — единственный достоверный источник на Android 14+
    if (Platform.isAndroid) {
      try {
        final status = await _stepsChannel.invokeMethod<Map>('getSensorStatus');
        if (status != null) {
          final hasPerm = status['activityRecognition'] as bool? ?? true;
          _permissionDenied = !hasPerm;
          if (!hasPerm) _available = false;
          _safeNotify();
          return;
        }
      } catch (_) {}
    }
    // Fallback через permission_handler (iOS или старый Kotlin)
    try {
      final s = await Permission.activityRecognition.status;
      _permissionDenied = s.isDenied || s.isPermanentlyDenied;
      if (_permissionDenied) _available = false;
      _safeNotify();
    } catch (_) {}
  }

  // ═══════════════════════════════════════════════════════
  //  iOS
  // ═══════════════════════════════════════════════════════
  void _startIOS() {
    _iosBaseline = -1;
    _iosStepsSub?.cancel();
    _iosStepsSub = ios_pedometer.Pedometer.stepCountStream.listen(
      _onStepsIOS,
      onError: (e) {
        _available = false;
        _error = '$e';
        _safeNotify();
      },
    );
  }

  void _onStepsIOS(ios_pedometer.StepCount e) {
    _lastStreamUpdate = DateTime.now();
    final now = DateTime.now();
    final key = _dateKey(now);
    if (key != _todayKey) {
      if (_todayKey.isNotEmpty) _persistHistory(_todayKey, _steps);
      _todayKey = key;
      _hourlySteps = {};
      _steps = 0;
      _iosBaseline = -1;
      _zone1Seconds = 0;
      _zone2Seconds = 0;
      _zone3Seconds = 0;
      _shownMilestones.clear();
      _hasCorrection = false;
      _hourlyAdd = {};
      _correctionSubHour = -1;
      _correctionSubVal = 0;
      _persistCadenceZones();
    }
    if (_iosBaseline < 0) {
      _iosBaseline = e.steps - _steps;
      return;
    }
    final t = e.steps - _iosBaseline;
    final d = t - _steps;
    if (d > 0) {
      _steps = t;
      _hourlySteps[now.hour] = (_hourlySteps[now.hour] ?? 0) + d;
      _lastStepTime = now;
      final cap = math.min(d, 200);
      for (int i = 0; i < cap; i++) _recentStepTimes.add(now);
      _recentStepTimes.removeWhere((x) => now.difference(x).inSeconds > 60);
      _cadence = _recentStepTimes.length;
      _updateWalkingState();

      _snapshotTotal = _steps;
      _snapshotTimeMs = now.millisecondsSinceEpoch;
      _snapshotHourly = Map<int, int>.from(_hourlySteps);
      _snapshotDay = _todayKey;

      _persistThrottled();
      _loadHistory();
      _safeNotify();
    } else if (d < 0) {
      _iosBaseline = e.steps - _steps;
    }
  }

  // ═══════════════════════════════════════════════════════
  //  Каденс
  // ═══════════════════════════════════════════════════════
  void _startCadenceTimer() {
    _cadenceTimer?.cancel();
    _cadenceTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed) return;
      final wasWalking = _isWalking;
      final oldCadence = _cadence;
      _updateWalkingState();
      if (_isWalking || _recentStepTimes.isNotEmpty) {
        _cadence = cadence;
        if (_cadence < 100) _zone1Seconds += 5;
        else if (_cadence <= 120) _zone2Seconds += 5;
        else _zone3Seconds += 5;
        _persistCadenceZones();
        if (wasWalking != _isWalking || oldCadence != _cadence) {
          _safeNotify();
        }
      }
    });
  }

  void _updateWalkingState() {
    final now = DateTime.now();
    if (_lastStepTime != null && now.difference(_lastStepTime!).inSeconds < 10) {
      if (!_isWalking) {
        _isWalking = true;
        _walkStartTime ??= now;
        _safeNotify();
      }
      if (now.difference(_walkStartTime!).inMinutes >= 5 && !_isContinuousWalk) {
        _isContinuousWalk = true;
        _walkTimer?.cancel();
        _walkTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (_disposed) return;
          _walkDuration += const Duration(seconds: 1);
          _safeNotify();
        });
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

  // ═══════════════════════════════════════════════════════
  //  Persistence
  // ═══════════════════════════════════════════════════════
  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _todayKey = _dateKey(DateTime.now());
    _heightCm = prefs.getDouble(_kHeight) ?? 175.0;
    _weightKg = prefs.getDouble(_kWeight) ?? 70.0;

    if (_acknowledgedAchievements.isEmpty) {
      _acknowledgedAchievements.addAll(prefs.getStringList(_kAckAchievements) ?? []);
    }

    final saved = prefs.getString(_kDate);
    if (saved != _todayKey) {
      if (saved != null) {
        await prefs.setInt('$_kHistoryPrefix$saved', prefs.getInt(_kSteps) ?? 0);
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
      final h = prefs.getString(_kHourly);
      if (h != null && h.isNotEmpty) {
        try {
          final d = jsonDecode(h) as Map<String, dynamic>;
          _hourlySteps = d.map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
        } catch (_) { _hourlySteps = {}; }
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
      final d = jsonDecode(raw);
      if (d is! Map<String, dynamic>) return;
      _snapshotTotal = (d['total'] as num?)?.toInt() ?? 0;
      _snapshotTimeMs = (d['t'] as num?)?.toInt() ?? 0;
      _snapshotDay = d['day'] as String? ?? '';
      final h = d['hours'];
      if (h is Map<String, dynamic>) {
        _snapshotHourly = h.map(
              (k, v) => MapEntry(int.tryParse(k) ?? 0, (v as num).toInt()),
        );
      }
    } catch (e) {
      debugPrint('[Pedometer] loadSnapshot: $e');
    }
  }

  Future<void> _persistSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSnapshot, jsonEncode({
        'day': _snapshotDay,
        'total': _snapshotTotal,
        't': _snapshotTimeMs,
        'hours': _snapshotHourly.map((k, v) => MapEntry(k.toString(), v)),
      }));
    } catch (e) {
      debugPrint('[Pedometer] persistSnapshot: $e');
    }
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_kHistoryPrefix)).toList()..sort();
    _history = [];
    for (final k in keys) {
      final ds = k.replaceFirst(_kHistoryPrefix, '');
      final p = ds.split('-');
      if (p.length == 3) {
        try {
          final d = DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
          _history.add(StepDay(date: d, steps: prefs.getInt(k) ?? 0));
        } catch (_) {}
      }
    }
    final tKey = _dateKey(DateTime.now());
    bool found = false;
    for (int i = 0; i < _history.length; i++) {
      if (_dateKey(_history[i].date) == tKey) {
        _history[i] = StepDay(date: _history[i].date, steps: _steps);
        found = true;
        break;
      }
    }
    if (!found) _history.add(StepDay(date: DateTime.now(), steps: _steps));
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kSteps, _steps);
      await prefs.setString(_kDate, _todayKey);
      await prefs.setString(_kHourly,
          jsonEncode(_hourlySteps.map((k, v) => MapEntry(k.toString(), v))));
    } catch (e) {
      debugPrint('[Pedometer] persist: $e');
    }
  }

  void _persistThrottled() {
    final now = DateTime.now();
    if (_lastPersist == null || now.difference(_lastPersist!).inSeconds >= 5) {
      _lastPersist = now;
      _persist();
    }
  }

  Future<void> _persistHistory(String dateKey, int count) async {
    if (dateKey.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_kHistoryPrefix$dateKey', count);
  }

  Future<void> _persistCadenceZones() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCadence1, _zone1Seconds);
    await prefs.setInt(_kCadence2, _zone2Seconds);
    await prefs.setInt(_kCadence3, _zone3Seconds);
  }

  // ═══════════════════════════════════════════════════════
  //  Public API
  // ═══════════════════════════════════════════════════════
  Future<void> setGoal(int g) async {
    if (g < 100) return;
    _goal = g;
    (await SharedPreferences.getInstance()).setInt(_kGoal, g);
    _safeNotify();
  }

  Future<void> setCalibration(double h, double w) async {
    _heightCm = h;
    _weightKg = w;
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_kHeight, h);
    await p.setDouble(_kWeight, w);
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
      await _bootChannel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (e) {
      debugPrint('[Pedometer] battery: $e');
    }
  }

  // ═══════════════════════════════════════════════════════
  //  Quests / Achievements
  // ═══════════════════════════════════════════════════════
  List<DailyQuest> get quests {
    final h = DateTime.now().hour;
    final morning = _hourlySteps.entries.where((e) => e.key < 10)
        .fold(0, (s, e) => s + e.value);
    final night = _hourlySteps.entries.where((e) => e.key >= 22)
        .fold(0, (s, e) => s + e.value);
    return [
      DailyQuest(id: 'morning', title: 'Ранняя птичка',
          subtitle: 'Сделай 1000 шагов до 10:00',
          isCompleted: morning >= 1000,
          progress: (morning / 1000).clamp(0.0, 1.0)),
      DailyQuest(id: 'half', title: 'Половина пути',
          subtitle: 'Достигни 50% дневной цели',
          isCompleted: _steps >= (_goal / 2),
          progress: (_steps / (_goal / 2)).clamp(0.0, 1.0)),
      DailyQuest(id: 'full', title: 'Цель дня',
          subtitle: 'Выполни дневную норму',
          isCompleted: _steps >= _goal,
          progress: (_steps / _goal).clamp(0.0, 1.0)),
      DailyQuest(id: 'fast', title: 'Скороход',
          subtitle: 'Удерживай темп > 120 шаг/мин',
          isCompleted: cadence > 120,
          progress: (cadence / 120).clamp(0.0, 1.0)),
      DailyQuest(id: 'night', title: 'Ночной гуляка',
          subtitle: 'Пройди 500 шагов после 22:00',
          isCompleted: night >= 500,
          progress: (night / 500).clamp(0.0, 1.0)),
      if (h >= 18)
        DailyQuest(id: 'evening', title: 'Вечерний рывок',
            subtitle: 'Доберись до цели до конца дня',
            isCompleted: _steps >= _goal,
            progress: (_steps / _goal).clamp(0.0, 1.0)),
    ];
  }

  List<Achievement> get achievements {
    final ts = totalStepsAllTime;
    final tc = totalCaloriesAllTime;
    final mh = _history.fold<int>(0, (m, d) => d.steps > m ? d.steps : m);
    return [
      Achievement(id: 'first', emoji: '👟', title: 'Первый шаг',
          description: '1 шаг', unlocked: ts > 0),
      Achievement(id: '5k', emoji: '🚶', title: '5 000',
          description: '5 000 за день', unlocked: mh >= 5000),
      Achievement(id: '10k', emoji: '🔥', title: '10 000',
          description: '10 000 за день', unlocked: mh >= 10000),
      Achievement(id: '15k', emoji: '⚡', title: '15 000',
          description: '15 000 за день', unlocked: mh >= 15000),
      Achievement(id: '20k', emoji: '🏃', title: '20 000',
          description: '20 000 за день', unlocked: mh >= 20000),
      Achievement(id: 'st3', emoji: '✨', title: 'Серия 3',
          description: '3 дня подряд', unlocked: currentStreak >= 3),
      Achievement(id: 'st7', emoji: '🌟', title: 'Серия 7',
          description: '7 дней подряд', unlocked: currentStreak >= 7),
      Achievement(id: 'st30', emoji: '👑', title: 'Серия 30',
          description: '30 дней подряд', unlocked: currentStreak >= 30),
      Achievement(id: 'd10', emoji: '🚩', title: '10 км',
          description: '10 км суммарно', unlocked: totalDistanceKmAllTime >= 10),
      Achievement(id: 'd100', emoji: '🌍', title: '100 км',
          description: '100 км суммарно', unlocked: totalDistanceKmAllTime >= 100),
      Achievement(id: 'mar', emoji: '🏅', title: 'Марафон',
          description: '42 км суммарно', unlocked: totalDistanceKmAllTime >= 42.2),
      Achievement(id: 's100k', emoji: '💯', title: '100 000',
          description: '100 000 шагов всего', unlocked: ts >= 100000),
      Achievement(id: 'c5k', emoji: '🔥', title: '5 000 ккал',
          description: '5 000 ккал сожжено', unlocked: tc >= 5000),
      Achievement(id: 'c10k', emoji: '💥', title: '10 000 ккал',
          description: '10 000 ккал сожжено', unlocked: tc >= 10000),
    ];
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _walkTimer?.cancel();
    _cadenceTimer?.cancel();
    _androidPollTimer?.cancel();
    _watchdogTimer?.cancel();
    _iosStepsSub?.cancel();
    super.dispose();
  }
}
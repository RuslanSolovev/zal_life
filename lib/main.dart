import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/fitness/database/fitness_database.dart';
import 'features/fitness/providers/fitness_provider.dart';
import 'features/fitness/providers/pedometer_provider.dart';
import 'features/day_feed/providers/day_feed_provider.dart';
import 'features/nutrition/providers/nutrition_provider.dart';
import 'features/nutrition/providers/wellness_provider.dart';
import 'features/nutrition/providers/color_settings_provider.dart';
import 'features/nutrition/ui/widgets/season_vine_style.dart';
import 'features/ladder/providers/ladder_provider.dart'; // 🆕 Лесенка
import 'features/onboarding/onboarding_flow.dart';
import 'features/onboarding/services/onboarding_commit.dart';
import 'home_screen_style_selector.dart';
import 'loading_screen.dart';
import 'zal_nav_bar.dart';
import 'theme/zal_theme.dart'; // 🆕 Глобальная тема приложения

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZalLifeApp());
}

class ZalLifeApp extends StatefulWidget {
  const ZalLifeApp({super.key});
  @override
  State<ZalLifeApp> createState() => _ZalLifeAppState();
}

class _ZalLifeAppState extends State<ZalLifeApp> {
  late final ValueNotifier<double> _progressNotifier;
  late final Future<Map<String, dynamic>> _initFuture;

  @override
  void initState() {
    super.initState();
    _progressNotifier = ValueNotifier<double>(0.0);
    _initFuture = _initializeEverythingWithProgress(_progressNotifier);
  }

  @override
  void dispose() {
    _progressNotifier.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _initializeEverythingWithProgress(
      ValueNotifier<double> progress) async {
    const minLoadDuration = Duration(milliseconds: 3300);
    final stopwatch = Stopwatch()..start();

    // 🆕 ТЕМА ЗАГРУЖАЕТСЯ ПЕРВОЙ — до первого кадра приложения.
    // Иначе экраны успеют отрисоваться со старой палитрой и мигнут.
    final theme = ZalThemeProvider();
    await theme.init();
    progress.value = 0.05;

    // ВАЖНО: permission-шторм убран.
    // Уведомления и точный будильник теперь запрашиваются контекстно
    // в шаге notifications внутри OnboardingFlow (через onboarding_commit).
    // Оставляем только то, что критично для работы шагомера с самого старта.
    await _requestSensorPermissions();
    progress.value = 0.14;

    await _initSeasonVineStyle();
    progress.value = 0.26;

    await FitnessDatabase().syncExerciseImages();
    progress.value = 0.42;

    final nutrition = NutritionProvider();
    await nutrition.init();
    progress.value = 0.54;

    final fitness = FitnessProvider();
    await fitness.init();
    progress.value = 0.66;

    final pedometer = PedometerProvider();
    await pedometer.init();
    progress.value = 0.76;

    // Лента дня — агрегатор: создаётся ПОСЛЕ шагомера,
    // слушает его и архивирует шаги по часам в свою БД.
    final dayFeed = DayFeedProvider();
    await dayFeed.init(pedometer: pedometer);
    progress.value = 0.87;

    // 🆕 Лесенка — разовые тренировки-игры (турник, брусья, отжимания, присед).
    // Создаётся ПОСЛЕ фитнес-провайдера, так как использует ту же БД
    // и может ссылаться на упражнения при записи в дневник тренировок.
    final ladder = LadderProvider();
    await ladder.init();
    progress.value = 0.95;

    stopwatch.stop();
    final remaining = minLoadDuration - stopwatch.elapsed;
    if (remaining > Duration.zero) {
      await Future.delayed(remaining);
    }

    progress.value = 1.0;

    return {
      'theme': theme, // 🆕
      'nutrition': nutrition,
      'fitness': fitness,
      'pedometer': pedometer,
      'dayFeed': dayFeed,
      'ladder': ladder,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0A0A0A),
            ),
            home: LoadingScreen(progress: _progressNotifier),
          );
        }
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: const Color(0xFF0A0A0A),
              body: Center(
                child: Text(
                  'Ошибка запуска:\n${snapshot.error}',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        final data = snapshot.data!;
        return MultiProvider(
          providers: [
            // 🆕 Тема — первая, чтобы все экраны могли её читать.
            ChangeNotifierProvider<ZalThemeProvider>.value(value: data['theme']),
            ChangeNotifierProvider<FitnessProvider>.value(
                value: data['fitness']),
            ChangeNotifierProvider<NutritionProvider>.value(
                value: data['nutrition']),
            ChangeNotifierProvider<PedometerProvider>.value(
                value: data['pedometer']),
            ChangeNotifierProvider<DayFeedProvider>.value(
                value: data['dayFeed']),
            ChangeNotifierProvider<LadderProvider>.value(
                value: data['ladder']),
            ChangeNotifierProvider<WellnessProvider>(
                create: (_) => WellnessProvider()),
            ChangeNotifierProvider<ColorSettingsProvider>(
                create: (_) => ColorSettingsProvider()),
          ],
          child: const _MainAppRouter(),
        );
      },
    );
  }
}

/// Роутер приложения: решает, показывать ли онбординг или основной экран.
///
/// Логика:
///   1. При старте читаем флаг `onboarding_done_v1`.
///   2. Если флага нет — показываем `OnboardingFlow`.
///   3. После успешного завершения флоу ставим флаг и переключаемся на MainShell
///      без перезапуска провайдеров (всё состояние уже живёт в MultiProvider).
///
/// 🆕 additionally: роутер подписан на ZalThemeProvider, поэтому при
/// переключении темы пересобирается MaterialApp со всем деревом экранов.
class _MainAppRouter extends StatefulWidget {
  const _MainAppRouter();

  @override
  State<_MainAppRouter> createState() => _MainAppRouterState();
}

class _MainAppRouterState extends State<_MainAppRouter> {
  late Future<AppHomeStyle> _styleFuture;
  bool _onboardingDone = false;
  bool _checkedFlag = false;

  @override
  void initState() {
    super.initState();
    _styleFuture = AppHomeStyle.load();
    _checkOnboardingFlag();
  }

  Future<void> _checkOnboardingFlag() async {
    final done = await OnboardingCommit.isDone();
    if (!mounted) return;
    setState(() {
      _onboardingDone = done;
      _checkedFlag = true;
    });
  }

  /// Вызывается после успешного коммита в OnboardingFlow:
  /// переключаем роутер на основной экран.
  void _onOnboardingFinished() {
    if (!mounted) return;
    setState(() => _onboardingDone = true);
  }

  @override
  Widget build(BuildContext context) {
    // 🆕 Единый источник темы для всего приложения.
    final theme = context.watch<ZalThemeProvider>();

    // Пока читаем флаг — показываем канву приложения, чтобы не было вспышки.
    if (!_checkedFlag) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme.materialTheme(),
        home: Scaffold(backgroundColor: Zal.canvas),
      );
    }

    if (!_onboardingDone) {
      return MaterialApp(
        title: 'Zal Life',
        debugShowCheckedModeBanner: false,
        theme: theme.materialTheme(),
        home: OnboardingFlow(onFinished: _onOnboardingFinished),
      );
    }

    return FutureBuilder<AppHomeStyle>(
      future: _styleFuture,
      builder: (context, snapshot) {
        final style = snapshot.data ?? AppHomeStyle.darkForest;
        return MaterialApp(
          title: 'Zal Life',
          debugShowCheckedModeBanner: false,
          // 🆕 Тема берётся из провайдера, а не хардкодится.
          theme: theme.materialTheme(),
          // ВСЕ стили оборачиваются в MainShell — единый навбар для всех.
          home: MainShell(
            homeScreen: style.getScreenWidget(),
            isDark: theme.isDark,
          ),
        );
      },
    );
  }
}

// ─── ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ───

Future<void> _initSeasonVineStyle() async {
  const key = 'season_vine_style';
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(key);
  if (saved != null) {
    final match = SeasonVineStyle.values
        .where((s) => s.name == saved)
        .cast<SeasonVineStyle?>()
        .firstWhere((_) => true, orElse: () => null);
    if (match != null) {
      SeasonVineStyleController.current.value = match;
    }
  }
  SeasonVineStyleController.current.addListener(() {
    prefs.setString(key, SeasonVineStyleController.current.value.name);
  });
}

/// Разрешения, необходимые для работы шагомера с самого старта.
/// Уведомления и точный будильник перенесены в контекстный запрос
/// внутри OnboardingFlow (onboarding_commit.dart).
Future<void> _requestSensorPermissions() async {
  if (await Permission.activityRecognition.isDenied) {
    await Permission.activityRecognition.request();
  }
  if (await Permission.sensors.isDenied) {
    await Permission.sensors.request();
  }
  if (Platform.isAndroid) {
    if (!await Permission.ignoreBatteryOptimizations.isGranted) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }
}
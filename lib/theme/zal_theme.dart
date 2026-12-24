// Единый источник истины для темы всего приложения.
// Все экраны читают цвета через статический фасад `Zal`.
import 'dart:ui' show Brightness;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ZalThemeMode { light, dark, system }

@immutable
class ZalPalette {
  final Color canvas, paper, paperAlt, paperLight, paperSoft;
  final Color ink, muted, line, track;
  final Color forest, forest2, dark;
  final Color lime, limeDark;
  final Color rose, roseSoft;
  final Color sage, sageSoft;
  final Color peach, peachSoft;
  final Color blue, blueSoft;
  final Color yellow, yellowSoft;
  final Color gold;
  final Color cobalt, cyan, amber, coral, violet;
  final bool isDark;

  const ZalPalette({
    required this.canvas,
    required this.paper,
    required this.paperAlt,
    required this.paperLight,
    required this.paperSoft,
    required this.ink,
    required this.muted,
    required this.line,
    required this.track,
    required this.forest,
    required this.forest2,
    required this.dark,
    required this.lime,
    required this.limeDark,
    required this.rose,
    required this.roseSoft,
    required this.sage,
    required this.sageSoft,
    required this.peach,
    required this.peachSoft,
    required this.blue,
    required this.blueSoft,
    required this.yellow,
    required this.yellowSoft,
    required this.gold,
    required this.cobalt,
    required this.cyan,
    required this.amber,
    required this.coral,
    required this.violet,
    required this.isDark,
  });

  /// СВЕТЛАЯ — Air & Paper.
  static const ZalPalette lightPalette = ZalPalette(
    canvas: Color(0xFFF5F5F0),
    paper: Color(0xFFFFFFFF),
    paperAlt: Color(0xFFEEF0E9),
    paperLight: Color(0xFFEEF0E9),
    paperSoft: Color(0xFFEEF0E9),
    ink: Color(0xFF202720),
    muted: Color(0xFF858D83),
    line: Color(0xFFE2E6DE),
    track: Color(0xFFE9ECE6),
    forest: Color(0xFF24382B),
    forest2: Color(0xFF2F4A38),
    dark: Color(0xFF202720),
    lime: Color(0xFFD8F29A),
    limeDark: Color(0xFF9BC95C),
    rose: Color(0xFFD77D82),
    roseSoft: Color(0xFFF5E8E9),
    sage: Color(0xFF5C9975),
    sageSoft: Color(0xFFE8F0E8),
    peach: Color(0xFFC98760),
    peachSoft: Color(0xFFF5ECE6),
    blue: Color(0xFF7296C6),
    blueSoft: Color(0xFFE8EEF6),
    yellow: Color(0xFFC49B42),
    yellowSoft: Color(0xFFF5EFE0),
    gold: Color(0xFFB98A3E),
    cobalt: Color(0xFF7296C6),
    cyan: Color(0xFF6BB5C4),
    amber: Color(0xFFC49B42),
    coral: Color(0xFFD77D82),
    violet: Color(0xFF9B83D8),
    isDark: false,
  );

  /// ТЁМНАЯ — Forest Night.
  static const ZalPalette darkPalette = ZalPalette(
    canvas: Color(0xFF090C0B),
    paper: Color(0xFF141A17),
    paperAlt: Color(0xFF1A221E),
    paperLight: Color(0xFF1B2320),
    paperSoft: Color(0xFF222B27),
    ink: Color(0xFFF2F5EF),
    muted: Color(0xFF89938D),
    line: Color(0xFF27312B),
    track: Color(0xFF1E2722),
    forest: Color(0xFF17211A),
    forest2: Color(0xFF202B22),
    dark: Color(0xFF202923),
    lime: Color(0xFFD4FF83),
    limeDark: Color(0xFFB8E968),
    rose: Color(0xFFFF8F9B),
    roseSoft: Color(0xFF24191D),
    sage: Color(0xFF8CD9B4),
    sageSoft: Color(0xFF17231D),
    peach: Color(0xFFFFB17A),
    peachSoft: Color(0xFF251D17),
    blue: Color(0xFF8EB8FF),
    blueSoft: Color(0xFF1A2330),
    yellow: Color(0xFFF0D477),
    yellowSoft: Color(0xFF241F14),
    gold: Color(0xFFE2B95A),
    cobalt: Color(0xFF91A8FF),
    cyan: Color(0xFF72DCE8),
    amber: Color(0xFFFFBE78),
    coral: Color(0xFFFF929E),
    violet: Color(0xFFB7A0FF),
    isDark: true,
  );
}

/// Статический фасад. Читается из любого места — включая CustomPainter,
/// Clipper и вспомогательные функции без BuildContext.
class Zal {
  Zal._();

  static ZalPalette _p = ZalPalette.lightPalette;

  static ZalPalette get palette => _p;
  static bool get isDark => _p.isDark;
  static bool get isLight => !_p.isDark;

  static void apply(ZalPalette palette) => _p = palette;

  static Color get canvas => _p.canvas;
  static Color get paper => _p.paper;
  static Color get paperAlt => _p.paperAlt;
  static Color get paperLight => _p.paperLight;
  static Color get paperSoft => _p.paperSoft;
  static Color get ink => _p.ink;
  static Color get muted => _p.muted;
  static Color get line => _p.line;
  static Color get track => _p.track;
  static Color get forest => _p.forest;
  static Color get forest2 => _p.forest2;
  static Color get dark => _p.dark;
  static Color get lime => _p.lime;
  static Color get limeDark => _p.limeDark;
  static Color get rose => _p.rose;
  static Color get roseSoft => _p.roseSoft;
  static Color get sage => _p.sage;
  static Color get sageSoft => _p.sageSoft;
  static Color get peach => _p.peach;
  static Color get peachSoft => _p.peachSoft;
  static Color get blue => _p.blue;
  static Color get blueSoft => _p.blueSoft;
  static Color get yellow => _p.yellow;
  static Color get yellowSoft => _p.yellowSoft;
  static Color get gold => _p.gold;
  static Color get cobalt => _p.cobalt;
  static Color get cyan => _p.cyan;
  static Color get amber => _p.amber;
  static Color get coral => _p.coral;
  static Color get violet => _p.violet;

  /// Тень карточек: заметная на свету, почти невидимая в темноте.
  static Color get cardShadow => _p.isDark
      ? const Color(0xFF000000).withValues(alpha: .28)
      : const Color(0xFF344333).withValues(alpha: .035);

  /// Цвет текста/иконок поверх фотографии — не инвертируется.
  static Color get onPhoto => const Color(0xFFFFFFFF);
  static Color get onPhotoScrim => const Color(0xFF000000);
}

class ZalThemeProvider extends ChangeNotifier {
  static const _prefsKey = 'zal_theme_mode';

  ZalThemeMode _mode = ZalThemeMode.light;
  Brightness _platform = Brightness.light;
  bool _loaded = false;
  VoidCallback? _platformHook;

  ZalThemeMode get mode => _mode;
  bool get isLoaded => _loaded;
  bool get isDark => _resolve().isDark;
  bool get isLight => !isDark;
  ZalPalette get palette => _resolve();

  ZalPalette _resolve() {
    switch (_mode) {
      case ZalThemeMode.light:
        return ZalPalette.lightPalette;
      case ZalThemeMode.dark:
        return ZalPalette.darkPalette;
      case ZalThemeMode.system:
        return _platform == Brightness.dark
            ? ZalPalette.darkPalette
            : ZalPalette.lightPalette;
    }
  }

  void _publish() {
    Zal.apply(_resolve());
    notifyListeners();
  }

  Future<void> init() async {
    _platform =
        SchedulerBinding.instance.platformDispatcher.platformBrightness;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    _mode = ZalThemeMode.values.firstWhere(
          (m) => m.name == raw,
      orElse: () => ZalThemeMode.light,
    );

    _platformHook = () {
      final next =
          SchedulerBinding.instance.platformDispatcher.platformBrightness;
      if (next == _platform) return;
      _platform = next;
      if (_mode == ZalThemeMode.system) _publish();
    };
    SchedulerBinding.instance.platformDispatcher.onPlatformBrightnessChanged =
        _platformHook;

    _loaded = true;
    _publish();
  }

  Future<void> setMode(ZalThemeMode value) async {
    if (_mode == value) return;
    _mode = value;
    _publish();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, value.name);
  }

  Future<void> toggle() =>
      setMode(isDark ? ZalThemeMode.light : ZalThemeMode.dark);

  ThemeData materialTheme() {
    final p = _resolve();
    final scheme = ColorScheme(
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      primary: p.lime,
      onPrimary: p.forest,
      secondary: p.sage,
      onSecondary: p.isDark ? p.forest : Colors.white,
      tertiary: p.peach,
      onTertiary: p.forest,
      error: p.rose,
      onError: p.isDark ? p.forest : Colors.white,
      surface: p.paper,
      onSurface: p.ink,
      surfaceContainerHighest: p.paperAlt,
      onSurfaceVariant: p.muted,
      outline: p.line,
      outlineVariant: p.line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: p.ink,
      onInverseSurface: p.canvas,
      inversePrimary: p.limeDark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      cardColor: p.paper,
      dividerColor: p.line,
      splashColor: p.sage.withValues(alpha: .10),
      highlightColor: p.sage.withValues(alpha: .06),
      dialogBackgroundColor: p.paper,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.canvas,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.canvas,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.paper,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.paper,
        contentTextStyle: TextStyle(color: p.ink),
        actionTextColor: p.sage,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.sage,
        selectionColor: p.sage.withValues(alpha: .28),
        selectionHandleColor: p.sage,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.sage,
        linearTrackColor: p.track,
        circularTrackColor: p.track,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.dragged)) return p.sage;
          if (states.contains(WidgetState.hovered)) {
            return p.sage.withValues(alpha: .75);
          }
          return p.sage.withValues(alpha: .45);
        }),
        trackColor: WidgetStateProperty.all(p.track.withValues(alpha: .55)),
        trackBorderColor: WidgetStateProperty.all(p.line),
        thickness: WidgetStateProperty.all(5.0),
        radius: const Radius.circular(8),
      ),
      iconTheme: IconThemeData(color: p.ink),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1),
      popupMenuTheme: PopupMenuThemeData(
        color: p.paper,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: p.ink),
      ),
    );
  }

  @override
  void dispose() {
    if (SchedulerBinding
        .instance.platformDispatcher.onPlatformBrightnessChanged ==
        _platformHook) {
      SchedulerBinding
          .instance.platformDispatcher.onPlatformBrightnessChanged = null;
    }
    super.dispose();
  }
}
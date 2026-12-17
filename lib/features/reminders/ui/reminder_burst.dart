// features/reminders/ui/reminder_burst.dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/reminders_screen.dart';

// ============================================================
// ZAL LIFE — «ВЗРЫВ» ИКОНКИ НАПОМИНАЛКИ
// Иконка раздувается в купол с ближайшими датами и схлопывается
// обратно. Частота автопоказа настраивается на любое число дней.
// ============================================================

class _Z {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const deep = Color(0xFF16241B);
  static const moss = Color(0xFF33553F);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);
  static const rose = Color(0xFFD77D82);
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
  static const gold = Color(0xFFB98A3E);
  static const sky = Color(0xFF5B6ED6);
}

const _kEnabled = 'rem_burst_enabled_v1';
const _kInterval = 'rem_burst_interval_days_v1';
const _kLast = 'rem_burst_last_shown_v1';

const _monthsGen = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
];

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

int _calDays(DateTime a, DateTime b) => DateTime.utc(a.year, a.month, a.day)
    .difference(DateTime.utc(b.year, b.month, b.day))
    .inDays;

String _dateLabel(DateTime d) =>
    '${d.day} ${_monthsGen[d.month - 1]} ${d.year}';

String _daysLabel(int n) {
  if (n == 0) return 'сегодня';
  if (n == 1) return 'завтра';
  return '$n ${_plural(n, 'день', 'дня', 'дней')}';
}

// ── НАСТРОЙКИ АВТОПОКАЗА ───────────────────────────────────

class _BurstPrefs {
  static Future<bool> enabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kEnabled) ?? true;
  }

  static Future<int> interval() async {
    final p = await SharedPreferences.getInstance();
    return (p.getInt(_kInterval) ?? 1).clamp(1, 365);
  }

  static Future<int> last() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_kLast) ?? 0;
  }

  static Future<void> setEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kEnabled, v);
    ReminderBurst.revision.value++;
  }

  static Future<void> setInterval(int v) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kInterval, v.clamp(1, 365));
    ReminderBurst.revision.value++;
  }

  static Future<void> markShown() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kLast, DateTime.now().millisecondsSinceEpoch);
    ReminderBurst.revision.value++;
  }

  static Future<void> resetTimer() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kLast);
    ReminderBurst.revision.value++;
  }

  static Future<bool> due() async {
    if (!await enabled()) return false;
    final l = await last();
    if (l == 0) return true;
    final iv = await interval();
    return _calDays(
      DateTime.now(),
      DateTime.fromMillisecondsSinceEpoch(l),
    ) >=
        iv;
  }

  static Future<int> nextIn() async {
    final l = await last();
    if (l == 0) return 0;
    final iv = await interval();
    final passed = _calDays(
      DateTime.now(),
      DateTime.fromMillisecondsSinceEpoch(l),
    );
    return math.max(0, iv - passed);
  }
}

// ── СЕРВИС ─────────────────────────────────────────────────

class _Watcher with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final ctx = ReminderBurst._host?.call();
    if (ctx == null || !ctx.mounted) return;
    ReminderBurst.maybeAutoShow(ctx);
  }
}

class ReminderBurst {
  ReminderBurst._();

  /// Меняется при любом показе / изменении настроек — иконки
  /// перерисовываются и обновляют бейдж.
  static final revision = ValueNotifier<int>(0);

  static final _anchors = <int, GlobalKey>{};
  static BuildContext Function()? _host;
  static _Watcher? _watcher;
  static bool _showing = false;

  static bool get isShowing => _showing;

  /// Вызывается один раз из главного экрана.
  static void attach(BuildContext Function() provider) {
    _host = provider;
    _watcher ??= _Watcher();
    WidgetsBinding.instance.removeObserver(_watcher!);
    WidgetsBinding.instance.addObserver(_watcher!);
  }

  static void detach() {
    if (_watcher != null) {
      WidgetsBinding.instance.removeObserver(_watcher!);
    }
    _watcher = null;
    _host = null;
  }

  static void registerAnchor(int priority, GlobalKey key) {
    _anchors[priority] = key;
  }

  static void unregisterAnchor(int priority, GlobalKey key) {
    if (identical(_anchors[priority], key)) _anchors.remove(priority);
  }

  static Rect? _rectOf(GlobalKey? key, Size screen) {
    final ctx = key?.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final r = box.localToGlobal(Offset.zero) & box.size;
    if (r.width <= 0 || r.height <= 0) return null;
    if (r.top < 0 || r.left < 0) return null;
    if (r.bottom > screen.height || r.right > screen.width) return null;
    return r;
  }

  static Rect? _anchorRect(Size screen) {
    final keys = _anchors.keys.toList()..sort();
    for (final k in keys) {
      final r = _rectOf(_anchors[k], screen);
      if (r != null) return r;
    }
    return null;
  }

  /// Автопоказ при входе / возврате в приложение.
  static Future<void> maybeAutoShow(BuildContext context) async {
    if (_showing || !context.mounted) return;
    if (!await _BurstPrefs.due()) return;
    if (!context.mounted) return;
    await show(context);
  }

  /// Ручной показ — тап по иконке.
  static Future<void> show(BuildContext context, {GlobalKey? anchor}) async {
    if (_showing || !context.mounted) return;
    final overlay = Overlay.of(context);

    final mq = MediaQuery.of(context);
    final screen = mq.size;
    final insets = mq.padding;

    List<ReminderUpcoming> items = const [];
    try {
      items = await RemindersApi.upcoming(limit: 8);
    } catch (_) {}
    if (!context.mounted) return;

    final rect = _rectOf(anchor, screen) ??
        _anchorRect(screen) ??
        Rect.fromLTWH(screen.width - 62, insets.top + 14, 46, 46);

    _showing = true;
    HapticFeedback.mediumImpact();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _BurstLayer(
        host: context,
        anchor: rect,
        screen: screen,
        insets: insets,
        items: items,
        onFinished: () {
          entry.remove();
          _showing = false;
          revision.value++;
        },
      ),
    );
    overlay.insert(entry);
    await _BurstPrefs.markShown();
  }

  static Future<void> openSettings(BuildContext context) async {
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
    var enabled = await _BurstPrefs.enabled();
    var interval = await _BurstPrefs.interval();
    final lastMs = await _BurstPrefs.last();
    final nextIn = await _BurstPrefs.nextIn();
    if (!context.mounted) return;
    final customCtrl = TextEditingController(text: '$interval');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Z.ink.withOpacity(.34),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          String lastLabel;
          if (lastMs == 0) {
            lastLabel = 'ещё не показывалось';
          } else {
            final d = _calDays(
              DateTime.now(),
              DateTime.fromMillisecondsSinceEpoch(lastMs),
            );
            lastLabel = d == 0
                ? 'сегодня'
                : '$d ${_plural(d, 'день', 'дня', 'дней')} назад';
          }

          return Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Container(
              decoration: const BoxDecoration(
                color: _Z.canvas,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(30)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _Z.line,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Автопоказ напоминаний',
                      style: GoogleFonts.manrope(
                        color: _Z.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Купол с ближайшими датами при входе в приложение',
                      style: GoogleFonts.inter(
                        color: _Z.muted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(13, 6, 8, 6),
                      decoration: BoxDecoration(
                        color: _Z.paper,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _Z.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.rocket_launch_rounded,
                            size: 18,
                            color: _Z.sage,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Показывать при входе',
                              style: GoogleFonts.inter(
                                color: _Z.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Switch(
                            value: enabled,
                            activeColor: _Z.sage,
                            onChanged: (v) async {
                              HapticFeedback.selectionClick();
                              await _BurstPrefs.setEnabled(v);
                              setSheet(() => enabled = v);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _Z.paper,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _Z.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'ЧАСТОТА',
                                style: GoogleFonts.inter(
                                  color: _Z.muted,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.3,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'раз в $interval '
                                    '${_plural(interval, 'день', 'дня', 'дней')}',
                                style: GoogleFonts.manrope(
                                  color: _Z.forest,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: interval.clamp(1, 30).toDouble(),
                            min: 1,
                            max: 30,
                            divisions: 29,
                            activeColor: _Z.sage,
                            inactiveColor: _Z.line,
                            label: '$interval',
                            onChanged: (v) async {
                              final n = v.round();
                              setSheet(() {
                                interval = n;
                                customCtrl.text = '$n';
                              });
                              await _BurstPrefs.setInterval(n);
                            },
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final n in [1, 2, 3, 5, 7, 14, 30])
                                GestureDetector(
                                  onTap: () async {
                                    HapticFeedback.selectionClick();
                                    setSheet(() {
                                      interval = n;
                                      customCtrl.text = '$n';
                                    });
                                    await _BurstPrefs.setInterval(n);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: interval == n
                                          ? _Z.forest
                                          : _Z.paperAlt,
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$n дн',
                                      style: GoogleFonts.inter(
                                        color: interval == n
                                            ? _Z.lime
                                            : _Z.ink,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: customCtrl,
                                  keyboardType: TextInputType.number,
                                  style: GoogleFonts.inter(
                                    color: _Z.ink,
                                    fontSize: 13,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Своё число дней (1–365)',
                                    hintStyle: GoogleFonts.inter(
                                      color: _Z.muted,
                                      fontSize: 12,
                                    ),
                                    isDense: true,
                                    filled: true,
                                    fillColor: _Z.paperAlt,
                                    contentPadding:
                                    const EdgeInsets.all(13),
                                    border: OutlineInputBorder(
                                      borderRadius:
                                      BorderRadius.circular(13),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 44,
                                child: FilledButton(
                                  onPressed: () async {
                                    final n = int.tryParse(
                                      customCtrl.text.trim(),
                                    );
                                    if (n == null || n < 1) return;
                                    HapticFeedback.lightImpact();
                                    final v = n.clamp(1, 365);
                                    setSheet(() {
                                      interval = v;
                                      customCtrl.text = '$v';
                                    });
                                    await _BurstPrefs.setInterval(v);
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _Z.forest,
                                    foregroundColor: _Z.lime,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(13),
                                    ),
                                  ),
                                  child: Text(
                                    'ОК',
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: _Z.sageSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _Z.sage.withOpacity(.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: _Z.sage,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Последний показ: $lastLabel · '
                                  'следующий: '
                                  '${nextIn == 0 ? 'при ближайшем входе' : 'через $nextIn ${_plural(nextIn, 'день', 'дня', 'дней')}'}',
                              style: GoogleFonts.inter(
                                color: _Z.ink,
                                fontSize: 10.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _sheetBtn(
                            Icons.play_circle_fill_rounded,
                            'Показать сейчас',
                            _Z.forest,
                                () async {
                              Navigator.pop(ctx);
                              await Future<void>.delayed(
                                const Duration(milliseconds: 260),
                              );
                              if (context.mounted) {
                                await show(context);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _sheetBtn(
                            Icons.restart_alt_rounded,
                            'Сбросить таймер',
                            _Z.gold,
                                () async {
                              await _BurstPrefs.resetTimer();
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    customCtrl.dispose();
  }

  static Widget _sheetBtn(
      IconData icon,
      String label,
      Color color,
      VoidCallback onTap,
      ) =>
      Material(
        color: _Z.paper,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _Z.line),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: _Z.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// ── ИКОНКА ─────────────────────────────────────────────────

class ReminderBurstIcon extends StatefulWidget {
  final double size;
  final bool onPhoto;
  final int anchorPriority;

  const ReminderBurstIcon({
    super.key,
    this.size = 46,
    this.onPhoto = false,
    this.anchorPriority = 0,
  });

  @override
  State<ReminderBurstIcon> createState() => _ReminderBurstIconState();
}

class _ReminderBurstIconState extends State<ReminderBurstIcon>
    with TickerProviderStateMixin {
  final _key = GlobalKey();
  late final AnimationController _pulse;
  late final AnimationController _spin;
  int _soon = 0;
  bool _due = false;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat(reverse: true);
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 11),
    )..repeat();
    ReminderBurst.registerAnchor(widget.anchorPriority, _key);
    ReminderBurst.revision.addListener(_load);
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
        _spin.stop();
      } else {
        _pulse.repeat(reverse: true);
        _spin.repeat();
      }
    }
  }

  @override
  void dispose() {
    ReminderBurst.revision.removeListener(_load);
    ReminderBurst.unregisterAnchor(widget.anchorPriority, _key);
    _pulse.dispose();
    _spin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    int soon = 0;
    var due = false;
    try {
      soon = await RemindersApi.soonCount(within: 7);
      due = await _BurstPrefs.due();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _soon = soon;
      _due = due;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Tooltip(
      message: 'Напоминалка · ближайшие даты',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          HapticFeedback.selectionClick();
          await ReminderBurst.show(context, anchor: _key);
          _load();
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RemindersScreen()),
          );
        },
        child: SizedBox(
          key: _key,
          width: s,
          height: s,
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulse, _spin]),
            builder: (_, __) {
              final t = _reduce ? .5 : _pulse.value;
              final glow = _due ? (.30 + t * .34) : (.16 + t * .12);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: s,
                    height: s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Z.deep, _Z.forest, _Z.sage],
                        stops: [0.0, 0.55, 1.0],
                      ),
                      border: Border.all(
                        color: widget.onPhoto
                            ? Colors.white.withOpacity(.82)
                            : _Z.lime.withOpacity(.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _Z.sage.withOpacity(glow),
                          blurRadius: _due ? 16 + t * 12 : 10,
                          spreadRadius: _due ? t * 1.6 : 0,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: CustomPaint(
                      painter: _OrbGlyph(
                        spin: _reduce ? 0 : _spin.value * 2 * math.pi,
                        color: _Z.lime,
                        glow: _due ? 1 : .55,
                      ),
                    ),
                  ),
                  if (_soon > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: IgnorePointer(
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding:
                          const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _due ? _Z.lime : _Z.yellow,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: widget.onPhoto
                                  ? Colors.white
                                  : _Z.canvas,
                              width: 1.6,
                            ),
                          ),
                          child: Text(
                            '$_soon',
                            style: GoogleFonts.inter(
                              color: _Z.forest,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OrbGlyph extends CustomPainter {
  final double spin;
  final Color color;
  final double glow;
  _OrbGlyph({
    required this.spin,
    required this.color,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * .29;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withOpacity(.45 + .25 * glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var i = 0; i < 3; i++) {
      final a = spin + i * 2 * math.pi / 3;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r,
        1.9,
        Paint()..color = color.withOpacity(.75 + .25 * glow),
      );
    }
    final k = r * .52;
    final star = Path()
      ..moveTo(c.dx, c.dy - k)
      ..lineTo(c.dx + k * .55, c.dy)
      ..lineTo(c.dx, c.dy + k)
      ..lineTo(c.dx - k * .55, c.dy)
      ..close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_OrbGlyph old) =>
      old.spin != spin || old.glow != glow || old.color != color;
}

// ── КУПОЛ ──────────────────────────────────────────────────

class _BurstLayer extends StatefulWidget {
  final BuildContext host;
  final Rect anchor;
  final Size screen;
  final EdgeInsets insets;
  final List<ReminderUpcoming> items;
  final VoidCallback onFinished;

  const _BurstLayer({
    required this.host,
    required this.anchor,
    required this.screen,
    required this.insets,
    required this.items,
    required this.onFinished,
  });

  @override
  State<_BurstLayer> createState() => _BurstLayerState();
}

class _BurstLayerState extends State<_BurstLayer>
    with TickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationController _conf;
  bool _closing = false;
  bool _reduce = false;
  late Rect _target;
  late int _rows;
  late int _hidden;
  late List<ReminderUpcoming> _items;
  int _interval = 1;
  bool _enabled = true;

  ModalRoute<dynamic>? _route;
  LocalHistoryEntry? _historyEntry;

  static const _pad = 18.0;
  static const _headerH = 40.0;
  static const _heroH = 104.0;
  static const _rowH = 54.0;
  static const _freqH = 54.0;
  static const _btnH = 50.0;
  static const _moreH = 30.0;

  @override
  void initState() {
    super.initState();
    _items = [...widget.items];
    _reduce = MediaQuery.maybeOf(widget.host)?.disableAnimations ?? false;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _reduce ? 0 : 760),
      reverseDuration: Duration(milliseconds: _reduce ? 0 : 480),
    )..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        if (_items.any((e) => e.isToday) && !_reduce) _conf.forward();
      }
      if (s == AnimationStatus.dismissed && _closing) {
        widget.onFinished();
      }
    });
    _conf = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _layout();
    _loadPrefs();
    _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      _removeHistoryEntry();
      _route = route;
      if (_route != null) {
        _historyEntry = LocalHistoryEntry(onRemove: () {
          if (!_closing) _close();
        });
        _route!.addLocalHistoryEntry(_historyEntry!);
      }
    }
  }

  void _removeHistoryEntry() {
    if (_historyEntry != null && _route != null) {
      _route!.removeLocalHistoryEntry(_historyEntry!);
      _historyEntry = null;
    }
  }

  void _layout() {
    final maxH = widget.screen.height -
        widget.insets.top -
        widget.insets.bottom -
        28;
    final w = math.min(widget.screen.width - 24, 460.0);
    final hasItems = _items.isNotEmpty;

    double base = _pad * 2 + _headerH + 14 + 12 + _freqH + 10 + _btnH;
    base += hasItems ? (_heroH + 12 + 1 + 10) : 130;

    var rows = math.max(0, math.min(_items.length - 1, 6));
    int hidden = math.max(0, _items.length - 1 - rows);
    double hFor(int n, int extra) =>
        base + n * _rowH + (extra > 0 ? _moreH : 0);

    while (rows > 0 &&
        hFor(rows, math.max(0, _items.length - 1 - rows)) > maxH) {
      rows--;
    }
    hidden = math.max(0, _items.length - 1 - rows);
    final h = math.min(hFor(rows, hidden), maxH);

    _rows = rows;
    _hidden = hidden;
    final top = math.max(
      widget.insets.top + 12,
      (widget.screen.height - h) / 2,
    );
    _target = Rect.fromLTWH(
      (widget.screen.width - w) / 2,
      top,
      w,
      h,
    );
  }

  Future<void> _loadPrefs() async {
    final iv = await _BurstPrefs.interval();
    final en = await _BurstPrefs.enabled();
    if (!mounted) return;
    setState(() {
      _interval = iv;
      _enabled = en;
    });
  }

  void _close() {
    if (_closing) return;
    HapticFeedback.lightImpact();
    setState(() => _closing = true);
    _conf.stop();
    _c.reverse();
  }

  @override
  void dispose() {
    _removeHistoryEntry();
    _c.dispose();
    _conf.dispose();
    super.dispose();
  }

  Future<void> _openScreen() async {
    final nav = Navigator.of(widget.host, rootNavigator: true);
    _close();
    await Future<void>.delayed(
      Duration(milliseconds: _reduce ? 0 : 500),
    );
    nav.push(MaterialPageRoute(builder: (_) => const RemindersScreen()));
  }

  Future<void> _openSettings() async {
    final host = widget.host;
    _close();
    await Future<void>.delayed(
      Duration(milliseconds: _reduce ? 0 : 500),
    );
    if (host.mounted) await ReminderBurst.openSettings(host);
  }

  Future<void> _toggleStar(ReminderUpcoming e) async {
    HapticFeedback.selectionClick();
    final next = !e.important;
    setState(() {
      final i = _items.indexWhere((x) => x.id == e.id);
      if (i >= 0) {
        _items[i] = ReminderUpcoming(
          event: e.event,
          date: e.date,
          days: e.days,
          important: next,
        );
      }
    });
    await RemindersApi.setImportant(e.id, next);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _conf]),
      builder: (_, __) {
        final raw = _c.value;
        final t = _closing
            ? Curves.easeInCubic.transform(raw)
            : Curves.easeOutQuart.transform(raw);
        final rect = Rect.lerp(widget.anchor, _target, t)!;
        final radius = ui.lerpDouble(widget.anchor.width / 2, 30, t)!;
        final contentT = ((t - .40) / .60).clamp(0.0, 1.0);
        final energy = math.sin(math.pi * t.clamp(0.0, 1.0));

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: 18 * t,
                      sigmaY: 18 * t,
                    ),
                    child: ColoredBox(
                      color: _Z.deep.withOpacity(.62 * t),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BurstFx(
                    t: t,
                    energy: energy,
                    origin: widget.anchor.center,
                    panel: rect,
                    screen: widget.screen,
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(_Z.deep, _Z.deep, t)!,
                        Color.lerp(_Z.forest, _Z.forest, t)!,
                        Color.lerp(_Z.sage, _Z.moss, t)!,
                      ],
                      stops: const [0.0, .55, 1.0],
                    ),
                    border: Border.all(
                      color: _Z.lime.withOpacity(.18 + .20 * t),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _Z.deep.withOpacity(.45 * t),
                        blurRadius: 40 * t,
                        offset: Offset(0, 18 * t),
                      ),
                    ],
                  ),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: 0,
                    maxWidth: _target.width,
                    minHeight: 0,
                    maxHeight: _target.height,
                    child: Opacity(
                      opacity: contentT,
                      child: Transform.scale(
                        scale: .94 + .06 * contentT,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: _target.width,
                          height: _target.height,
                          child: _content(t),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_conf.value > 0 && _conf.value < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ConfettiFx(_conf.value, rect),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _content(double t) {
    final hasItems = _items.isNotEmpty;
    final hero = hasItems ? _items.first : null;
    return Padding(
      padding: const EdgeInsets.all(_pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _headerH,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _Z.lime.withOpacity(.14),
                    border:
                    Border.all(color: _Z.lime.withOpacity(.35)),
                  ),
                  child: CustomPaint(
                    painter: _OrbGlyph(
                      spin: _reduce ? 0 : _c.value * 3,
                      color: _Z.lime,
                      glow: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ZAL LIFE · НАПОМИНАЛКА',
                        style: GoogleFonts.inter(
                          color: _Z.lime.withOpacity(.75),
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasItems ? 'Что ждёт впереди' : 'Орбита пока пуста',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.4,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _close,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(.10),
                      border: Border.all(
                        color: Colors.white.withOpacity(.22),
                      ),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!hasItems)
            SizedBox(
              height: 130,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🌙', style: TextStyle(fontSize: 30)),
                    const SizedBox(height: 8),
                    Text(
                      'Ни одной даты впереди',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Добавь день рождения или годовщину —\n'
                          'и она встанет на орбиту года',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(.6),
                        fontSize: 10.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            SizedBox(height: _heroH, child: _heroBlock(hero!)),
            const SizedBox(height: 12),
            Container(height: 1, color: Colors.white.withOpacity(.12)),
            const SizedBox(height: 10),
            for (var i = 0; i < _rows; i++)
              SizedBox(
                height: _rowH,
                child: _row(
                  _items[i + 1],
                  ((t - (.52 + i * .045)) / .28).clamp(0.0, 1.0),
                ),
              ),
            if (_hidden > 0)
              SizedBox(
                height: _moreH,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.08),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'ещё $_hidden '
                          '${_plural(_hidden, 'дата', 'даты', 'дат')} в орбите',
                      style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(.7),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          SizedBox(height: _freqH, child: _freqRow()),
          const SizedBox(height: 10),
          SizedBox(
            height: _btnH,
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    color: _Z.lime,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        _openScreen();
                      },
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.public_rounded,
                              size: 17,
                              color: _Z.forest,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ОТКРЫТЬ ОРБИТУ ГОДА',
                              style: GoogleFonts.inter(
                                color: _Z.forest,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.white.withOpacity(.10),
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _openSettings();
                    },
                    child: Container(
                      width: _btnH,
                      height: _btnH,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withOpacity(.20),
                        ),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroBlock(ReminderUpcoming e) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: e.color.withOpacity(.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: e.color.withOpacity(.22),
              border:
              Border.all(color: e.color.withOpacity(.65), width: 1.4),
            ),
            child: Center(
              child: Text(e.emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.categoryLabel.toUpperCase(),
                  style: GoogleFonts.inter(
                    color: _Z.lime.withOpacity(.7),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  e.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _dateLabel(e.date),
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(.6),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                e.isToday ? '🎉' : '${e.days}',
                style: GoogleFonts.manrope(
                  color: _Z.lime,
                  fontSize: e.isToday ? 30 : 38,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                e.isToday
                    ? 'СЕГОДНЯ'
                    : _plural(e.days, 'ДЕНЬ', 'ДНЯ', 'ДНЕЙ'),
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(.65),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(ReminderUpcoming e, double t) {
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - t)),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: e.color.withOpacity(.20),
                border: Border.all(color: e.color.withOpacity(.5)),
              ),
              child: Center(
                child: Text(e.emoji, style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateLabel(e.date),
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(.5),
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: e.days <= 1
                    ? _Z.lime
                    : Colors.white.withOpacity(.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _daysLabel(e.days),
                style: GoogleFonts.inter(
                  color: e.days <= 1 ? _Z.forest : Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggleStar(e),
              child: SizedBox(
                width: 32,
                height: 32,
                child: Icon(
                  e.important
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 18,
                  color: e.important
                      ? _Z.lime
                      : Colors.white.withOpacity(.45),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _freqRow() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(.14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'АВТОПОКАЗ',
                  style: GoogleFonts.inter(
                    color: _Z.lime.withOpacity(.7),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'раз в $_interval '
                      '${_plural(_interval, 'день', 'дня', 'дней')}',
                  style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _step(Icons.remove_rounded, () async {
            final v = math.max(1, _interval - 1);
            setState(() => _interval = v);
            await _BurstPrefs.setInterval(v);
          }),
          const SizedBox(width: 4),
          _step(Icons.add_rounded, () async {
            final v = math.min(365, _interval + 1);
            setState(() => _interval = v);
            await _BurstPrefs.setInterval(v);
          }),
          const SizedBox(width: 4),
          Switch(
            value: _enabled,
            activeColor: _Z.sage,
            onChanged: (v) async {
              HapticFeedback.selectionClick();
              setState(() => _enabled = v);
              await _BurstPrefs.setEnabled(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _step(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.10),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withOpacity(.18)),
      ),
      child: Icon(icon, size: 15, color: Colors.white),
    ),
  );
}

// ── ЭФФЕКТЫ ────────────────────────────────────────────────

class _BurstFx extends CustomPainter {
  final double t;
  final double energy;
  final Offset origin;
  final Rect panel;
  final Size screen;

  _BurstFx({
    required this.t,
    required this.energy,
    required this.origin,
    required this.panel,
    required this.screen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (energy <= .01) return;
    final maxR = math.max(screen.width, screen.height) * .62;

    canvas.drawCircle(
      panel.center,
      panel.width * .85,
      Paint()
        ..shader = ui.Gradient.radial(
          panel.center,
          panel.width * .85,
          [
            _Z.lime.withOpacity(.14 * energy),
            _Z.sage.withOpacity(.06 * energy),
            Colors.transparent,
          ],
          const [0.0, .55, 1.0],
        ),
    );

    const ringColors = [_Z.lime, _Z.sage, _Z.gold];
    for (var i = 0; i < 3; i++) {
      final p = (t * 1.25 - i * .17).clamp(0.0, 1.0);
      if (p <= 0) continue;
      canvas.drawCircle(
        origin,
        18 + p * maxR,
        Paint()
          ..color = ringColors[i].withOpacity(.34 * energy * (1 - p))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 - i * .6,
      );
    }

    for (var i = 0; i < 12; i++) {
      final a = i / 12 * 2 * math.pi + t * .5;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        origin + dir * 26,
        origin + dir * (60 + maxR * .45 * t),
        Paint()
          ..color = _Z.lime.withOpacity(.10 * energy)
          ..strokeWidth = 1,
      );
    }

    final rnd = math.Random(7);
    const palette = [_Z.lime, _Z.sage, _Z.gold, _Z.blue, Colors.white];
    final ease = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    for (var i = 0; i < 30; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final dist = 40 + rnd.nextDouble() * maxR * .8;
      final sz = (1.3 + rnd.nextDouble() * 2.6) * (1 - t * .55);
      final pos = origin + Offset(math.cos(a), math.sin(a)) * dist * ease;
      canvas.drawCircle(
        pos,
        sz,
        Paint()
          ..color = palette[i % palette.length].withOpacity(.6 * energy),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstFx old) =>
      old.t != t || old.panel != panel || old.origin != origin;
}

class _ConfettiFx extends CustomPainter {
  final double t;
  final Rect panel;
  _ConfettiFx(this.t, this.panel);

  static const _colors = [
    _Z.lime, _Z.rose, _Z.blue, _Z.yellow, _Z.sage, _Z.gold, Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(panel, const Radius.circular(30)),
    );
    final rnd = math.Random(21);
    for (var i = 0; i < 60; i++) {
      final x0 = rnd.nextDouble();
      final sp = .6 + rnd.nextDouble() * .7;
      final ph = rnd.nextDouble() * 2 * math.pi;
      final sz = 3 + rnd.nextDouble() * 4;
      final y = panel.top - 20 + (panel.height + 60) * t * sp;
      final x = panel.left +
          x0 * panel.width +
          math.sin(t * 2 * math.pi * 1.5 + ph) * 22;
      final col = _colors[i % _colors.length]
          .withOpacity(((1 - t) * .9).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * (rnd.nextDouble() * 6 - 3) * math.pi + ph);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: sz, height: sz * 1.6),
        Paint()..color = col,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiFx old) => old.t != t || old.panel != panel;
}
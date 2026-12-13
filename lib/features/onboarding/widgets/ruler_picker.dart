// features/onboarding/widgets/ruler_picker.dart
// Метрическая линейка: горизонтальная (вес) и вертикальная (рост).
// Скролл = значение, снап к делению, хаптика на тик, ± и ручной ввод.
// Палитра локальная, как принято в проекте (_Zal на файл).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const sage = Color(0xFF5C9975);
}

enum RulerOrientation { horizontal, vertical }

class RulerPicker extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;

  /// Шаг мелкого деления (0.1 для веса, 1 для роста).
  final double step;

  /// Каждое N-е деление — крупное, с подписью.
  final int majorEvery;
  final String unit;
  final int fractionDigits;
  final RulerOrientation orientation;
  final Color accent;

  /// Шаг кнопок ± (по умолчанию = major-деление).
  final double? buttonStep;

  /// Толщина линейки: высота для горизонтальной, ширина для вертикальной.
  final double rulerExtent;

  /// Пикселей на одно мелкое деление.
  final double pixelsPerStep;

  const RulerPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    this.step = 1,
    this.majorEvery = 10,
    this.unit = '',
    this.fractionDigits = 0,
    this.orientation = RulerOrientation.horizontal,
    this.accent = _Zal.forest,
    this.buttonStep,
    this.rulerExtent = 116,
    this.pixelsPerStep = 6,

  });

  @override
  State<RulerPicker> createState() => _RulerPickerState();
}

class _RulerPickerState extends State<RulerPicker> {
  late final ScrollController _ctrl;
  double _lastEmitted = 0;
  int _lastTick = -1;
  int _lastHapticMs = 0;
  bool _isUserInteracting = false;

  bool get _horizontal => widget.orientation == RulerOrientation.horizontal;
  double get _pxPerUnit => widget.pixelsPerStep / widget.step;
  double get _spanPx => (widget.max - widget.min) * _pxPerUnit;

  double get _valueFromOffset =>
      (widget.min + _ctrl.offset / _pxPerUnit).clamp(widget.min, widget.max);

  String get _display => widget.value.toStringAsFixed(widget.fractionDigits);

  @override
  void initState() {
    super.initState();
    _lastEmitted = widget.value;
    _ctrl = ScrollController(
      initialScrollOffset:
      ((widget.value - widget.min) * _pxPerUnit).clamp(0.0, _spanPx),
    );
    _ctrl.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant RulerPicker old) {
    super.didUpdateWidget(old);
    // Внешняя установка значения (prefill, сброс) — без эхо-цикла.
    if ((widget.value - _lastEmitted).abs() > widget.step / 2 &&
        !_isUserInteracting) {
      _lastEmitted = widget.value;
      _goto(widget.value, animate: false);
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onScroll);
    _ctrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_ctrl.hasClients) return;
    final v = _valueFromOffset;
    final tick = (v / widget.step).round();
    if (tick != _lastTick) {
      _lastTick = tick;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastHapticMs > 25) {
        _lastHapticMs = now;
        HapticFeedback.selectionClick();
      }
    }
    if ((v - _lastEmitted).abs() > widget.step / 2) {
      _lastEmitted = v;
      widget.onChanged(v);
    }
  }

  bool _onScrollEnd(Notification notification) {
    if (notification is ScrollEndNotification && notification.depth == 0) {
      _snap();
    }
    return false;
  }

  void _snap() {
    if (!_ctrl.hasClients) return;
    final raw = _valueFromOffset;
    final rounded =
        (raw / widget.step).round() * widget.step;
    final target = rounded.clamp(widget.min, widget.max);
    final targetOffset =
    ((target - widget.min) * _pxPerUnit).clamp(0.0, _spanPx);
    final delta = (targetOffset - _ctrl.offset).abs();
    if (delta < 0.5) return;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _ctrl.jumpTo(targetOffset);
    } else {
      _ctrl.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  void _goto(double v, {required bool animate}) {
    if (!_ctrl.hasClients) return;
    final target =
    ((v - widget.min) * _pxPerUnit).clamp(0.0, _spanPx);
    if (animate) {
      _ctrl.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _ctrl.jumpTo(target);
    }
  }

  void _nudge(double delta) {
    HapticFeedback.selectionClick();
    final next =
    (widget.value + delta).clamp(widget.min, widget.max);
    final rounded =
        (next / widget.step).round() * widget.step;
    _lastEmitted = rounded;
    widget.onChanged(rounded);
    _goto(rounded, animate: true);
  }

  Future<void> _manualInput() async {
    final ctrl = TextEditingController(text: _display);
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          'Ввести вручную',
          style: GoogleFonts.manrope(
            color: _Zal.ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.inter(
            color: _Zal.ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            suffixText: widget.unit,
            suffixStyle: GoogleFonts.inter(color: _Zal.muted),
            filled: true,
            fillColor: _Zal.canvas,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Отмена',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final v = double.tryParse(
                ctrl.text.trim().replaceAll(',', '.'),
              );
              Navigator.pop(ctx, v);
            },
            child: Text(
              'ОК',
              style: GoogleFonts.inter(
                color: _Zal.sage,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null || !mounted) return;
    final rounded =
        (result.clamp(widget.min, widget.max) / widget.step).round() *
            widget.step;
    HapticFeedback.lightImpact();
    _lastEmitted = rounded;
    widget.onChanged(rounded);
    _goto(rounded, animate: true);
  }

  // ── ЦИФРА ──
  Widget _numberBlock() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return GestureDetector(
      onTap: _manualInput,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduce ? 0 : 110),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.22),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Text(
              _display,
              key: ValueKey(_display),
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 62,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -3,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 6),
            child: Text(
              widget.unit,
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: _Zal.paper,
      shape: const CircleBorder(side: BorderSide(color: _Zal.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 18, color: _Zal.ink),
        ),
      ),
    );
  }

  Widget get _buttonsRow {
    final bs = widget.buttonStep ??
        (widget.step * widget.majorEvery).toDouble();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _roundBtn(Icons.remove_rounded, () => _nudge(-bs)),
        const SizedBox(width: 14),
        _roundBtn(Icons.add_rounded, () => _nudge(bs)),
      ],
    );
  }

  // ── ЛИНЕЙКА ──
  Widget _rulerBox() {
    return LayoutBuilder(builder: (ctx, cons) {
      final viewport = _horizontal ? cons.maxWidth : cons.maxHeight;
      final contentMain = _spanPx + viewport;

      // ← ОБОРАЧИВАЕМ В NotificationListener
      final scroll = NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          _isUserInteracting = notification.direction != ScrollDirection.idle;
          return false;
        },
        child: SingleChildScrollView(
          controller: _ctrl,
          scrollDirection:
          _horizontal ? Axis.horizontal : Axis.vertical,
          physics: const ClampingScrollPhysics(),
          child: CustomPaint(
            size: _horizontal
                ? Size(contentMain, cons.maxHeight)
                : Size(cons.maxWidth, contentMain),
            painter: _RulerPainter(
              horizontal: _horizontal,
              min: widget.min,
              max: widget.max,
              step: widget.step,
              majorEvery: widget.majorEvery,
              pxPerUnit: _pxPerUnit,
              viewport: viewport,
              extent: _horizontal ? cons.maxHeight : cons.maxWidth,
              fractionDigits: widget.fractionDigits,
              tickColor: _Zal.muted,
              majorColor: _Zal.ink,
            ),
          ),
        ),
      );
      final fades = _horizontal
          ? [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _Zal.canvas,
                    _Zal.canvas.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _Zal.canvas.withOpacity(0),
                    _Zal.canvas,
                  ],
                ),
              ),
            ),
          ),
        ),
      ]
          : [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _Zal.canvas,
                    _Zal.canvas.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 42,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    _Zal.canvas,
                    _Zal.canvas.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
      final indicator = _horizontal
          ? Positioned.fill(
        child: Align(
          alignment: Alignment.center,
          child: SizedBox(
            width: 2,
            height: double.infinity,
            child: ColoredBox(color: widget.accent),
          ),
        ),
      )
          : Positioned.fill(
        child: Align(
          alignment: Alignment.center,
          child: SizedBox(
            height: 2,
            width: double.infinity,
            child: ColoredBox(color: widget.accent),
          ),
        ),
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [scroll, ...fades, indicator],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_horizontal) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _roundBtn(Icons.remove_rounded, () {
                _nudge(-(widget.buttonStep ??
                    (widget.step * widget.majorEvery).toDouble()));
              }),
              const SizedBox(width: 22),
              _numberBlock(),
              const SizedBox(width: 22),
              _roundBtn(Icons.add_rounded, () {
                _nudge(widget.buttonStep ??
                    (widget.step * widget.majorEvery).toDouble());
              }),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(height: widget.rulerExtent, child: _rulerBox()),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _numberBlock(),
              const SizedBox(height: 18),
              _buttonsRow,
            ],
          ),
        ),
        SizedBox(width: widget.rulerExtent, child: _rulerBox()),
      ],
    );
  }
}

// ============================================================
// PAINTER
// ============================================================
class _RulerPainter extends CustomPainter {
  final bool horizontal;
  final double min;
  final double max;
  final double step;
  final int majorEvery;
  final double pxPerUnit;
  final double viewport;
  final double extent;
  final int fractionDigits;
  final Color tickColor;
  final Color majorColor;

  _RulerPainter({
    required this.horizontal,
    required this.min,
    required this.max,
    required this.step,
    required this.majorEvery,
    required this.pxPerUnit,
    required this.viewport,
    required this.extent,
    required this.fractionDigits,
    required this.tickColor,
    required this.majorColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ticks = ((max - min) / step).round();
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i <= ticks; i++) {
      final v = min + i * step;
      final pos = viewport / 2 + (v - min) * pxPerUnit;
      final major = i % majorEvery == 0;
      final len = major ? 26.0 : 12.0;
      tickPaint.color =
      major ? majorColor.withOpacity(.55) : tickColor.withOpacity(.35);
      if (horizontal) {
        if (pos < -30 || pos > size.width + 30) continue;
        canvas.drawLine(
          Offset(pos, extent),
          Offset(pos, extent - len),
          tickPaint,
        );
        if (major) {
          final tp = TextPainter(
            text: TextSpan(
              text: v.toStringAsFixed(0),
              style: GoogleFonts.inter(
                color: tickColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(
            canvas,
            Offset(pos - tp.width / 2, extent - len - tp.height - 6),
          );
        }
      } else {
        if (pos < -30 || pos > size.height + 30) continue;
        canvas.drawLine(
          Offset(extent, pos),
          Offset(extent - len, pos),
          tickPaint,
        );
        if (major) {
          final tp = TextPainter(
            text: TextSpan(
              text: v.toStringAsFixed(0),
              style: GoogleFonts.inter(
                color: tickColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(
            canvas,
            Offset(extent - len - tp.width - 8, pos - tp.height / 2),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter old) =>
      old.min != min ||
          old.max != max ||
          old.viewport != viewport ||
          old.extent != extent;
}
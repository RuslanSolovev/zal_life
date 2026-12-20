
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../fitness/providers/fitness_provider.dart';
import '../models/ladder_models.dart';
import '../providers/ladder_provider.dart';

// ══════════════════════════════════════════════════════════════
// ZAL LIFE · LADDER DESIGN SYSTEM
// ══════════════════════════════════════════════════════════════

class LZal {
  static const canvas = Color(0xFFF4F5EF);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEBEEE7);

  static const ink = Color(0xFF202820);
  static const inkSoft = Color(0xFF4D594F);
  static const muted = Color(0xFF858F84);

  static const line = Color(0xFFE2E7DE);
  static const lineStrong = Color(0xFFCDD6CA);

  static const forest = Color(0xFF263B2D);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);

  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF7E9EA);
  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF6EBE2);
  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EFF8);
  static const yellow = Color(0xFFC49B42);
  static const yellowSoft = Color(0xFFF6EFDD);

  static const track = Color(0xFFE7EBE4);
  static const gold = Color(0xFFB98A3E);
  static const shadow = Color(0xFF344333);
}

class LT {
  static TextStyle title1 = GoogleFonts.manrope(
    fontSize: 27,
    fontWeight: FontWeight.w900,
    letterSpacing: -1.15,
    height: 1.05,
    color: LZal.ink,
  );

  static TextStyle title2 = GoogleFonts.manrope(
    fontSize: 21,
    fontWeight: FontWeight.w800,
    letterSpacing: -.75,
    height: 1.1,
    color: LZal.ink,
  );

  static TextStyle headline = GoogleFonts.manrope(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: -.25,
    color: LZal.ink,
  );

  static TextStyle body = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: LZal.muted,
  );

  static TextStyle caption = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: LZal.muted,
  );

  static TextStyle overline = GoogleFonts.inter(
    fontSize: 9,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.45,
    color: LZal.muted,
  );

  static TextStyle number = GoogleFonts.manrope(
    fontWeight: FontWeight.w900,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

TextStyle lNum({
  double size = 14,
  Color color = LZal.ink,
  FontWeight weight = FontWeight.w900,
  double spacing = -.65,
  double height = 1,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

TextStyle lLabel({
  Color color = LZal.sage,
  double size = 9,
  double spacing = 1.2,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: FontWeight.w900,
    letterSpacing: spacing,
    height: 1.15,
  );
}

Color lInkAccent(Color c) => Color.lerp(c, LZal.forest, .38)!;

Color lOnColor(Color c) {
  return ThemeData.estimateBrightnessForColor(c) == Brightness.dark
      ? LZal.paper
      : LZal.forest;
}

BoxDecoration lSurface({
  Color color = LZal.paper,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
  double borderWidth = 1,
}) {
  return BoxDecoration(
    color: gradient == null ? color : null,
    gradient: gradient,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: borderColor ?? LZal.line,
      width: borderWidth,
    ),
    boxShadow: shadow
        ? [
      BoxShadow(
        color: LZal.shadow.withValues(alpha: .045),
        blurRadius: 20,
        offset: const Offset(0, 7),
      ),
    ]
        : null,
  );
}

String lPlural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;

  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

String lClock(int sec) {
  final s = sec < 0 ? 0 : sec;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final ss = s % 60;

  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${ss.toString().padLeft(2, '0')}';
  }

  return '$m:${ss.toString().padLeft(2, '0')}';
}

String lDurShort(int sec) {
  if (sec < 60) return '$sec с';

  final m = sec ~/ 60;
  if (m < 60) return '$m мин';

  final h = m ~/ 60;
  final mm = m % 60;

  return mm == 0 ? '$h ч' : '$h ч $mm мин';
}

String lDate(DateTime d) {
  const months = [
    'янв',
    'фев',
    'мар',
    'апр',
    'мая',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  return '${d.day} ${months[d.month - 1]}';
}

String lDateTime(DateTime d) {
  return '${lDate(d)} · ${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';
}

// ══════════════════════════════════════════════════════════════
// NAVIGATION
// ══════════════════════════════════════════════════════════════

Widget ladderScope(BuildContext context, Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: context.read<FitnessProvider>()),
      ChangeNotifierProvider.value(value: context.read<LadderProvider>()),
    ],
    child: child,
  );
}

Future<T?> ladderPush<T>(BuildContext context, Widget child) {
  return Navigator.push<T>(
    context,
    MaterialPageRoute(
      builder: (_) => ladderScope(context, child),
    ),
  );
}

Future<T?> ladderReplace<T>(BuildContext context, Widget child) {
  return Navigator.pushReplacement<T, void>(
    context,
    MaterialPageRoute(
      builder: (_) => ladderScope(context, child),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// EDITORIAL ELEMENTS
// ══════════════════════════════════════════════════════════════

class LadderDiamond extends StatelessWidget {
  final double size;
  final Color color;

  const LadderDiamond({
    super.key,
    this.size = 4,
    this.color = LZal.gold,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(.5),
        ),
      ),
    );
  }
}

class LadderOrnament extends StatelessWidget {
  final double width;
  final Color color;

  const LadderOrnament({
    super.key,
    this.width = 26,
    this.color = LZal.sage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: width, height: 1, color: color),
        SizedBox(width: width * .3),
        LadderDiamond(color: color),
        SizedBox(width: width * .3),
        Container(width: width, height: 1, color: color),
      ],
    );
  }
}

class LadderSectionLabel extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const LadderSectionLabel(
      this.title, {
        super.key,
        this.trailing,
      });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const LadderDiamond(),
        const SizedBox(width: 8),
        Text(title, style: lLabel()),
        const SizedBox(width: 10),
        Expanded(
          child: Container(height: 1, color: LZal.line),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 9),
          trailing!,
        ],
      ],
    );
  }
}

class LadderSheetHandle extends StatelessWidget {
  const LadderSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: LZal.lineStrong,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }
}

class LadderPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scale;
  final bool haptic;

  const LadderPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = .97,
    this.haptic = true,
  });

  @override
  State<LadderPressable> createState() => _LadderPressableState();
}

class _LadderPressableState extends State<LadderPressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) {
      setState(() => _down = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: () {
        if (widget.haptic) HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Duration(milliseconds: reduce ? 0 : 135),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class LadderDashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  LadderDashedBorderPainter({
    required this.color,
    this.radius = 20,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ),
      );

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;

      while (distance < metric.length) {
        final length = math.min(6.0, metric.length - distance);
        canvas.drawPath(
          metric.extractPath(distance, distance + length),
          paint,
        );
        distance += length + 4;
      }
    }
  }

  @override
  bool shouldRepaint(covariant LadderDashedBorderPainter old) {
    return old.color != color || old.radius != radius;
  }
}

class LadderEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const LadderEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: CustomPaint(
          painter: LadderDashedBorderPainter(
            color: LZal.sage.withValues(alpha: .55),
            radius: 25,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 31,
            ),
            decoration: BoxDecoration(
              color: LZal.paper,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: LZal.sageSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LZal.sage.withValues(alpha: .22),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 31,
                    color: LZal.forest,
                  ),
                ),
                const SizedBox(height: 19),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: LT.title2.copyWith(fontSize: 19),
                ),
                const SizedBox(height: 12),
                const LadderOrnament(),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: LT.body.copyWith(
                    height: 1.55,
                    fontSize: 12.5,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 22),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// BUTTONS / CHIPS / STEPPER
// ══════════════════════════════════════════════════════════════

class LadderPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double height;

  const LadderPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return LadderPressable(
      scale: .985,
      haptic: false,
      onTap: onTap ?? () {},
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: enabled
              ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF263B2D),
              Color(0xFF527B5E),
            ],
          )
              : null,
          color: enabled ? null : LZal.paperAlt,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: enabled
                ? LZal.sage.withValues(alpha: .35)
                : LZal.line,
          ),
          boxShadow: enabled
              ? [
            BoxShadow(
              color: LZal.forest.withValues(alpha: .16),
              blurRadius: 17,
              offset: const Offset(0, 6),
            ),
          ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: enabled ? LZal.lime : LZal.muted,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: lLabel(
                color: enabled ? LZal.lime : LZal.muted,
                size: 11.5,
                spacing: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LadderGhostButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const LadderGhostButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = LZal.sage,
  });

  @override
  Widget build(BuildContext context) {
    return LadderPressable(
      scale: .98,
      haptic: false,
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: LZal.paper,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: color.withValues(alpha: .32),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: lLabel(
                  color: color,
                  size: 10,
                  spacing: .8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LadderChip extends StatelessWidget {
  final String label;
  final String? emoji;
  final bool selected;
  final VoidCallback onTap;
  final Color? accent;

  const LadderChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final ink = accent == null ? LZal.forest : lInkAccent(accent!);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? (accent == null
              ? LZal.sageSoft
              : accent!.withValues(alpha: .16))
              : LZal.paper,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? ink.withValues(alpha: .48)
                : LZal.line,
            width: selected ? 1.35 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: LT.caption.copyWith(
                color: selected ? ink : LZal.inkSoft,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 5),
              Icon(
                Icons.check_rounded,
                size: 13,
                color: ink,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LadderStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String? suffix;

  const LadderStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: lSurface(
        radius: 16,
        shadow: false,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: lLabel(
                    size: 8,
                    color: LZal.muted,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$value',
                      style: lNum(size: 24),
                    ),
                    if (suffix != null) ...[
                      const SizedBox(width: 5),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          suffix!,
                          style: LT.caption.copyWith(
                            color: LZal.muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          _stepBtn(
            Icons.remove_rounded,
            value > min,
                () => onChanged(value - 1),
          ),
          const SizedBox(width: 7),
          _stepBtn(
            Icons.add_rounded,
            value < max,
                () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(
      IconData icon,
      bool enabled,
      VoidCallback onTap,
      ) {
    return LadderPressable(
      scale: .92,
      haptic: false,
      onTap: enabled
          ? () {
        HapticFeedback.selectionClick();
        onTap();
      }
          : () {},
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 35,
        height: 35,
        decoration: BoxDecoration(
          color: enabled ? LZal.paperAlt : LZal.canvas,
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled ? LZal.lineStrong : LZal.line,
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: enabled ? LZal.forest : LZal.lineStrong,
        ),
      ),
    );
  }
}

class LadderStatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const LadderStatCell({
    super.key,
    required this.label,
    required this.value,
    this.color = LZal.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: lNum(size: 22, color: color),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: lLabel(
            size: 7.5,
            color: LZal.muted,
            spacing: .9,
          ),
        ),
      ],
    );
  }
}

class LadderRoundBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool filled;
  final double size;

  const LadderRoundBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.filled = false,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? LZal.forest : LZal.paper,
        shape: CircleBorder(
          side: BorderSide(
            color: filled
                ? LZal.forest
                : LZal.lineStrong,
          ),
        ),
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
              size: size * .47,
              color: filled ? LZal.lime : LZal.forest,
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// REST RING
// ══════════════════════════════════════════════════════════════

class LadderRestRing extends StatelessWidget {
  /// value = оставшаяся доля: 1 — полное кольцо, 0 — пустое.
  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Widget child;

  const LadderRestRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 230,
    this.stroke = 14,
    this.color = LZal.sage,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              value: value.clamp(0.0, 1.0),
              stroke: stroke,
              color: color,
            ),
          ),
          SizedBox(
            width: size - stroke * 2 - 12,
            child: child,
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Color color;

  _RingPainter({
    required this.value,
    required this.stroke,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = LZal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (value <= 0) return;

    final sweep = 2 * math.pi * value;

    // Мягкое свечение активной дуги.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: .16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 1.65
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          6,
        ),
    );

    // Основная дуга.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    // Контрастный маркер конца дуги.
    final angle = -math.pi / 2 + sweep;
    final tip = Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );

    canvas.drawCircle(
      tip,
      stroke * .43,
      Paint()..color = LZal.paper,
    );

    canvas.drawCircle(
      tip,
      stroke * .43,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) {
    return old.value != value ||
        old.stroke != stroke ||
        old.color != color;
  }
}

// ══════════════════════════════════════════════════════════════
// RUNG TRACK
// ══════════════════════════════════════════════════════════════

class LadderRungTrack extends StatelessWidget {
  final LadderSession session;
  final Set<int> completed;

  const LadderRungTrack({
    super.key,
    required this.session,
    required this.completed,
  });

  List<int> _window() {
    final current = session.currentRung;

    final ascending = session.direction == LadderDirection.up ||
        (session.direction == LadderDirection.pyramid &&
            !session.turned);

    final result = <int>[];

    if (ascending) {
      for (var rung = current - 3; rung <= current + 5; rung++) {
        if (rung >= session.startRung) {
          result.add(rung);
        }
      }
    } else {
      for (var rung = current + 3; rung >= current - 5; rung--) {
        if (rung >= 1) {
          result.add(rung);
        }
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final rungs = _window();

    if (rungs.isEmpty) return const SizedBox(height: 52);

    return SizedBox(
      height: 54,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < rungs.length; i++) ...[
            _cell(rungs[i]),
            if (i != rungs.length - 1)
              Container(
                width: 7,
                height: 2,
                decoration: BoxDecoration(
                  color: completed.contains(rungs[i])
                      ? LZal.sage.withValues(alpha: .65)
                      : LZal.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _cell(int rung) {
    final isCurrent = rung == session.currentRung;
    final isDone = completed.contains(rung);

    final size = isCurrent ? 43.0 : 31.0;

    final background = isCurrent
        ? LZal.forest
        : isDone
        ? LZal.lime
        : LZal.paper;

    final foreground = isCurrent
        ? LZal.lime
        : isDone
        ? LZal.forest
        : LZal.muted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(
          color: isCurrent
              ? LZal.sage
              : isDone
              ? LZal.sage.withValues(alpha: .45)
              : LZal.line,
          width: isCurrent ? 1.7 : 1,
        ),
        boxShadow: isCurrent
            ? [
          BoxShadow(
            color: LZal.sage.withValues(alpha: .24),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ]
            : null,
      ),
      child: Text(
        '$rung',
        style: lNum(
          size: isCurrent ? 18 : 11,
          color: foreground,
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PLAYER QUEUE
// ══════════════════════════════════════════════════════════════

class LadderPlayerQueue extends StatelessWidget {
  final LadderSession session;

  const LadderPlayerQueue({
    super.key,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    if (!session.isVersus) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 94,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: session.players.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final player = session.players[index];

          final isCurrent =
              index == session.currentPlayerIndex && !player.isOut;

          final accent = lInkAccent(player.color);

          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 94,
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
            decoration: BoxDecoration(
              color: isCurrent ? LZal.sageSoft : LZal.paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrent
                    ? LZal.sage.withValues(alpha: .65)
                    : LZal.line,
                width: isCurrent ? 1.5 : 1,
              ),
              boxShadow: isCurrent
                  ? [
                BoxShadow(
                  color: LZal.sage.withValues(alpha: .10),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      player.emoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const Spacer(),
                    if (player.isOut)
                      const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: LZal.rose,
                      )
                    else if (session.failRule == LadderFailRule.lives)
                      Text(
                        '♥${player.lives}',
                        style: lNum(
                          size: 10,
                          color: LZal.rose,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LT.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: player.isOut ? LZal.muted : LZal.ink,
                    decoration: player.isOut
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${player.totalReps} повт · ${player.bestRung} пик',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: lLabel(
                    size: 7,
                    spacing: .2,
                    color: isCurrent ? LZal.forest : accent,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

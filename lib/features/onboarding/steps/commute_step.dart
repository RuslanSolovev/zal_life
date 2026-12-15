// features/onboarding/steps/commute_step.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

const _modeMeta = <CommuteMode, (String, String, int)>{
  CommuteMode.walk:  ('🚶', 'Пешком', 15),
  CommuteMode.bus:   ('🚌', 'Автобус', 20),
  CommuteMode.metro: ('🚇', 'Метро', 15),
  CommuteMode.train: ('🚆', 'Электричка', 30),
  CommuteMode.car:   ('🚗', 'Авто', 20),
  CommuteMode.bike:  ('🚴', 'Велосипед', 15),
  CommuteMode.taxi:  ('🚕', 'Такси', 15),
  CommuteMode.other: ('🚏', 'Другое', 10),
};

Color _modeColor(CommuteMode m) {
  switch (m) {
    case CommuteMode.walk:  return ZalTokens.sage;
    case CommuteMode.bus:   return ZalTokens.blue;
    case CommuteMode.metro: return ZalTokens.violet;
    case CommuteMode.train: return ZalTokens.peach;
    case CommuteMode.car:   return ZalTokens.rose;
    case CommuteMode.bike:  return ZalTokens.forest;
    case CommuteMode.taxi:  return ZalTokens.yellow;
    case CommuteMode.other: return ZalTokens.muted;
  }
}

class CommuteStep extends StatelessWidget {
  final OnboardingController controller;

  const CommuteStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 420),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - t)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  _DirectionBlock(
                    controller: controller,
                    there: true,
                    reduce: reduce,
                  ),
                  const SizedBox(height: 22),
                  _MirrorCard(controller: controller, reduce: reduce),
                  if (!d.mirrorCommute) ...[
                    const SizedBox(height: 22),
                    _DirectionBlock(
                      controller: controller,
                      there: false,
                      reduce: reduce,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: ZalTokens.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Этапы попадут в шаблон рабочего дня. Порядок '
                              'меняется перетаскиванием за ≡.',
                          style: GoogleFonts.inter(
                            color: ZalTokens.muted,
                            fontSize: 10.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DIRECTION BLOCK
// ============================================================
class _DirectionBlock extends StatelessWidget {
  final OnboardingController controller;
  final bool there;
  final bool reduce;

  const _DirectionBlock({
    required this.controller,
    required this.there,
    required this.reduce,
  });

  List<CommuteLegDraft> get _legs =>
      there ? controller.draft.commuteThere : controller.draft.commuteBack;

  int get _total => _legs.fold(0, (s, l) => s + l.minutes);

  @override
  Widget build(BuildContext context) {
    final legs = _legs;
    final total = _total;
    final dur = Duration(milliseconds: reduce ? 0 : 260);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              there ? 'Туда' : 'Обратно',
              style: GoogleFonts.manrope(
                color: ZalTokens.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -.3,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              there ? 'дом → офис' : 'офис → дом',
              style: GoogleFonts.inter(
                color: ZalTokens.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            TweenAnimationBuilder<double>(
              tween: Tween(end: total.toDouble()),
              duration: dur,
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text(
                '${v.round()} мин',
                style: GoogleFonts.manrope(
                  color: total > 0 ? ZalTokens.ink : ZalTokens.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _RouteStrip(legs: legs, there: there, reduce: reduce),
        const SizedBox(height: 16),
        _ModeWrap(controller: controller, there: there, reduce: reduce),
        const SizedBox(height: 14),
        if (legs.isEmpty)
          _EmptyHint(there: there)
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            buildDefaultDragHandles: false,
            itemCount: legs.length,
            onReorder: (oldI, newI) {
              HapticFeedback.selectionClick();
              controller.update((d) {
                final list = there ? d.commuteThere : d.commuteBack;
                if (newI > oldI) newI -= 1;
                final item = list.removeAt(oldI);
                list.insert(newI, item);
              });
            },
            itemBuilder: (ctx, i) => _LegTile(
              key: ObjectKey(legs[i]),
              controller: controller,
              leg: legs[i],
              index: i,
              there: there,
              reduce: reduce,
            ),
          ),
        const SizedBox(height: 12),
        _Summary(legs: legs, reduce: reduce),
      ],
    );
  }
}

// ============================================================
// ROUTE STRIP
// ============================================================
class _RouteStrip extends StatelessWidget {
  final List<CommuteLegDraft> legs;
  final bool there;
  final bool reduce;

  const _RouteStrip({
    required this.legs,
    required this.there,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    const nodeW = 28.0;
    const gap = 8.0;
    final dur = Duration(milliseconds: reduce ? 0 : 280);
    final total = legs.fold<int>(0, (s, l) => s + l.minutes);

    return LayoutBuilder(builder: (ctx, cons) {
      final W = cons.maxWidth;
      final barW = W - 2 * nodeW - 2 * gap;
      return Row(
        children: [
          _node(there ? '🏠' : '💼'),
          const SizedBox(width: gap),
          Expanded(
            child: SizedBox(
              height: 30,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: ColoredBox(
                  color: ZalTokens.line.withOpacity(.7),
                  child: total == 0
                      ? Center(
                    child: Text(
                      'маршрут пуст',
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                      : Row(
                    children: [
                      for (var i = 0; i < legs.length; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        _segment(
                          legs[i], barW, total, legs.length, dur,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: gap),
          _node(there ? '💼' : '🏠'),
        ],
      );
    });
  }

  Widget _node(String emoji) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ZalTokens.paper,
      shape: BoxShape.circle,
      border: Border.all(color: ZalTokens.line),
    ),
    child: Text(emoji, style: const TextStyle(fontSize: 12)),
  );

  Widget _segment(
      CommuteLegDraft leg,
      double barW,
      int total,
      int n,
      Duration dur,
      ) {
    final gaps = 2.0 * (n - 1);
    final w = math.max(6.0, (leg.minutes / total) * (barW - gaps));
    final c = _modeColor(leg.mode);
    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      width: w,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.withOpacity(.18)),
      child: w >= 20
          ? Text(_modeMeta[leg.mode]!.$1, style: const TextStyle(fontSize: 11))
          : null,
    );
  }
}

// ============================================================
// MODE WRAP
// ============================================================
class _ModeWrap extends StatelessWidget {
  final OnboardingController controller;
  final bool there;
  final bool reduce;

  const _ModeWrap({
    required this.controller,
    required this.there,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    final legs = there
        ? controller.draft.commuteThere
        : controller.draft.commuteBack;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: CommuteMode.values.map((mode) {
        final meta = _modeMeta[mode]!;
        final c = _modeColor(mode);
        final count = legs.where((l) => l.mode == mode).length;
        return Material(
          color: count > 0 ? c.withOpacity(.06) : ZalTokens.paper,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              controller.update((d) {
                final list = there ? d.commuteThere : d.commuteBack;
                list.add(CommuteLegDraft(mode: mode, minutes: meta.$3));
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 9,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: count > 0 ? c.withOpacity(.35) : ZalTokens.line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(meta.$1, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Text(
                    meta.$2,
                    style: GoogleFonts.inter(
                      color: ZalTokens.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: ZalTokens.lime,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$count',
                        style: GoogleFonts.inter(
                          color: ZalTokens.forest,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ============================================================
// LEG TILE
// ============================================================
class _LegTile extends StatelessWidget {
  final OnboardingController controller;
  final CommuteLegDraft leg;
  final int index;
  final bool there;
  final bool reduce;

  const _LegTile({
    super.key,
    required this.controller,
    required this.leg,
    required this.index,
    required this.there,
    required this.reduce,
  });

  void _setMinutes(int v) {
    controller.update((d) {
      leg.minutes = v.clamp(5, 240);
    });
  }

  @override
  Widget build(BuildContext context) {
    final meta = _modeMeta[leg.mode]!;
    final c = _modeColor(leg.mode);
    final dur = Duration(milliseconds: reduce ? 0 : 180);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(4, 10, 8, 10),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Row(
        children: [
          ReorderableDelayedDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Icon(
                Icons.drag_handle_rounded,
                size: 18,
                color: ZalTokens.muted,
              ),
            ),
          ),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.withOpacity(.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(meta.$1, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: ZalTokens.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Этап ${index + 1}',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _stepBtn(Icons.remove_rounded, () {
            HapticFeedback.selectionClick();
            _setMinutes(leg.minutes - 5);
          }),
          SizedBox(
            width: 40,
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: dur,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: Text(
                    '${leg.minutes}',
                    key: ValueKey(leg.minutes),
                    style: GoogleFonts.manrope(
                      color: ZalTokens.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'мин',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _stepBtn(Icons.add_rounded, () {
            HapticFeedback.selectionClick();
            _setMinutes(leg.minutes + 5);
          }),
          const SizedBox(width: 4),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              controller.update((d) {
                final list = there ? d.commuteThere : d.commuteBack;
                list.removeAt(index);
              });
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.close_rounded,
                size: 15,
                color: ZalTokens.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: ZalTokens.ink),
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY HINT
// ============================================================
class _EmptyHint extends StatelessWidget {
  final bool there;
  const _EmptyHint({required this.there});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.add_road_rounded,
            size: 16,
            color: ZalTokens.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              there
                  ? 'Добавь первый этап — например, прогулку до остановки'
                  : 'Добавь этапы обратного пути',
              style: GoogleFonts.inter(
                color: ZalTokens.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SUMMARY
// ============================================================
class _Summary extends StatelessWidget {
  final List<CommuteLegDraft> legs;
  final bool reduce;

  const _Summary({required this.legs, required this.reduce});

  @override
  Widget build(BuildContext context) {
    final total = legs.fold<int>(0, (s, l) => s + l.minutes);
    final walk = legs
        .where((l) => l.mode == CommuteMode.walk)
        .fold<int>(0, (s, l) => s + l.minutes);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZalTokens.canvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.route_rounded,
            color: ZalTokens.muted,
            size: 15,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              total == 0
                  ? 'Этапов пока нет'
                  : '$total мин в пути · пешком ≈ ${walk * 100} шагов',
              style: GoogleFonts.inter(
                color: ZalTokens.ink,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MIRROR CARD
// ============================================================
class _MirrorCard extends StatelessWidget {
  final OnboardingController controller;
  final bool reduce;

  const _MirrorCard({
    required this.controller,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    final on = d.mirrorCommute;
    return AnimatedContainer(
      duration: Duration(milliseconds: reduce ? 0 : 220),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: on ? ZalTokens.paper : ZalTokens.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ZalTokens.sage.withOpacity(.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.swap_horiz_rounded,
              color: ZalTokens.sage,
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Обратно — так же',
                  style: GoogleFonts.manrope(
                    color: ZalTokens.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  on ? 'копирует этапы «туда»' : 'настроен отдельно',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: on,
            activeColor: ZalTokens.sage,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              controller.update((dd) {
                dd.mirrorCommute = v;
                if (!v && dd.commuteBack.isEmpty) {
                  dd.commuteBack = dd.commuteThere
                      .map((l) => CommuteLegDraft(
                    mode: l.mode,
                    minutes: l.minutes,
                  ))
                      .toList();
                }
              });
            },
          ),
        ],
      ),
    );
  }
}
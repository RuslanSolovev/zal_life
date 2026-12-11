// features/onboarding/steps/commute_step.dart
// Экран 9 · Дорога: этапы туда/обратно из видов транспорта.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const sage = Color(0xFF5C9975);
  static const blue = Color(0xFF7296C6);
  static const rose = Color(0xFFD77D82);
}

const _modeMeta = <CommuteMode, (String, String, int)>{
  CommuteMode.walk: ('🚶', 'Пешком', 15),
  CommuteMode.bus: ('🚌', 'Автобус', 20),
  CommuteMode.metro: ('🚇', 'Метро', 15),
  CommuteMode.train: ('🚆', 'Электричка', 30),
  CommuteMode.car: ('🚗', 'Авто', 20),
  CommuteMode.bike: ('🚴', 'Велосипед', 15),
  CommuteMode.taxi: ('🚕', 'Такси', 15),
  CommuteMode.other: ('🚏', 'Другое', 10),
};

class CommuteStep extends StatelessWidget {
  final OnboardingController controller;

  const CommuteStep({super.key, required this.controller});

  List<CommuteLegDraft> _legs(bool there) =>
      there ? controller.draft.commuteThere : controller.draft.commuteBack;

  int _total(bool there) =>
      _legs(there).fold(0, (s, l) => s + l.minutes);

  int _walkTotal(bool there) => _legs(there)
      .where((l) => l.mode == CommuteMode.walk)
      .fold(0, (s, l) => s + l.minutes);

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _label('ТУДА · ДОБАВЬ ЭТАПЫ'),
            const SizedBox(height: 10),
            _modeWrap(true),
            const SizedBox(height: 12),
            ..._legTiles(true),
            _summary(true),
            const SizedBox(height: 20),
            _mirrorCard(d),
            if (!d.mirrorCommute) ...[
              const SizedBox(height: 20),
              _label('ОБРАТНО · ДОБАВЬ ЭТАПЫ'),
              const SizedBox(height: 10),
              _modeWrap(false),
              const SizedBox(height: 12),
              ..._legTiles(false),
              _summary(false),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: _Zal.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Этапы попадут в шаблон рабочего дня '
                        'и в превью на финальном шаге',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Text(
    t,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
    ),
  );

  Widget _modeWrap(bool there) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: CommuteMode.values.map((mode) {
        final meta = _modeMeta[mode]!;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            controller.update((d) {
              final list = there ? d.commuteThere : d.commuteBack;
              list.add(CommuteLegDraft(mode: mode, minutes: meta.$3));
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(meta.$1, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Text(
                  meta.$2,
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(
                  Icons.add_rounded,
                  size: 13,
                  color: _Zal.blue,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  List<Widget> _legTiles(bool there) {
    final legs = _legs(there);
    return [
      for (var i = 0; i < legs.length; i++) _legTile(i, legs[i], there),
    ];
  }

  Widget _legTile(int index, CommuteLegDraft leg, bool there) {
    final meta = _modeMeta[leg.mode]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _Zal.blue.withOpacity(.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(meta.$1, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.$2,
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Этап ${index + 1}',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 8.5,
                  ),
                ),
              ],
            ),
          ),
          _stepBtn(Icons.remove_rounded, () {
            controller.update((d) {
              leg.minutes = math.max(5, leg.minutes - 5);
            });
          }),
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Text(
                  '${leg.minutes}',
                  style: GoogleFonts.manrope(
                    color: _Zal.blue,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'МИН',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          _stepBtn(Icons.add_rounded, () {
            controller.update((d) {
              leg.minutes = math.min(240, leg.minutes + 5);
            });
          }),
          const SizedBox(width: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.mediumImpact();
              controller.update((d) {
                final list = there ? d.commuteThere : d.commuteBack;
                list.removeAt(index);
              });
            },
            child: const Padding(
              padding: EdgeInsets.all(5),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: _Zal.rose,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: _Zal.canvas,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _Zal.line),
          ),
          child: Icon(icon, size: 14, color: _Zal.ink),
        ),
      ),
    );
  }

  Widget _summary(bool there) {
    final total = _total(there);
    final walk = _walkTotal(there);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _Zal.blue.withOpacity(.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.blue.withOpacity(.22)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.route_rounded,
            color: _Zal.blue,
            size: 16,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              total == 0
                  ? 'Этапов пока нет'
                  : '$total мин в пути · пешком ≈ ${walk * 100} шагов',
              style: GoogleFonts.inter(
                color: _Zal.ink,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mirrorCard(OnboardingDraft d) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.swap_horiz_rounded,
            color: _Zal.sage,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Обратно — так же',
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'скопировать этапы пути туда',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: d.mirrorCommute,
            activeColor: _Zal.sage,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              controller.update((dd) => dd.mirrorCommute = v);
            },
          ),
        ],
      ),
    );
  }
}
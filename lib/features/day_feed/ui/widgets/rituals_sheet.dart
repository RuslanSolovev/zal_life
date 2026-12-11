// Шит ритуалов дня: утро/вечер, переключение и серии.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/day_feed_provider.dart';
import '../../services/day_rituals.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
}

Future<void> showRitualsSheet(
    BuildContext context, DayFeedProvider feed) async {
  HapticFeedback.selectionClick();
  final rituals = DayRituals.instance;
  await rituals.loadDay(feed.selectedDayKey);
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.sizeOf(ctx).height * 0.8,
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
      child: SafeArea(
        top: false,
        child: Column(children: [
          Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                  color: _Zal.line, borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 14),
          Row(children: [
            Text('Ритуалы дня',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900)),
            const Spacer(),
            AnimatedBuilder(
              animation: rituals,
              builder: (_, __) => Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: _Zal.sage.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(9)),
                child: Text('${rituals.doneCount}/${kDayRituals.length}',
                    style: GoogleFonts.inter(
                        color: _Zal.sage,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedBuilder(
              animation: rituals,
              builder: (_, __) => FutureBuilder<Map<String, int>>(
                future: rituals.allStreaks(),
                builder: (context, snap) {
                  final streaks = snap.data ?? const <String, int>{};
                  return ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _group('УТРО', true, streaks, rituals),
                      const SizedBox(height: 16),
                      _group('ВЕЧЕР', false, streaks, rituals),
                    ],
                  );
                },
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

Widget _group(String title, bool morning, Map<String, int> streaks,
    DayRituals rituals) {
  final items = kDayRituals.where((r) => r.morning == morning).toList();
  final accent = morning ? _Zal.yellow : _Zal.blue;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title,
        style: GoogleFonts.inter(
            color: accent,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5)),
    const SizedBox(height: 8),
    ...items.map((r) {
      final done = rituals.isDone(r.id);
      final streak = streaks[r.id] ?? 0;
      return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Material(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () {
              HapticFeedback.selectionClick();
              rituals.toggle(r.id);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                      color: done ? accent.withOpacity(0.4) : _Zal.line)),
              child: Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: accent.withOpacity(done ? 0.18 : 0.08),
                      borderRadius: BorderRadius.circular(11)),
                  child: Text(r.emoji, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.title,
                            style: GoogleFonts.inter(
                                color: done ? _Zal.ink : _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(r.subtitle,
                            style: GoogleFonts.inter(
                                color: _Zal.muted, fontSize: 10)),
                      ]),
                ),
                if (streak > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                        color: _Zal.peach.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(7)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('🔥', style: TextStyle(fontSize: 10)),
                      const SizedBox(width: 3),
                      Text('$streak',
                          style: GoogleFonts.inter(
                              color: _Zal.peach,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? accent : Colors.transparent,
                    border: Border.all(
                        color: done ? accent : _Zal.muted.withOpacity(0.5),
                        width: 2),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded,
                      size: 15, color: Color(0xFF10160D))
                      : null,
                ),
              ]),
            ),
          ),
        ),
      );
    }),
  ]);
}
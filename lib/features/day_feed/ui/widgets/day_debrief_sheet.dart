// Итог дня: скор, метрики, конфетти и карточка-шеринг (PNG).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../fitness/providers/fitness_provider.dart';
import '../../../fitness/providers/pedometer_provider.dart';
import '../../../nutrition/providers/nutrition_provider.dart';
import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_analytics.dart';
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

Future<void> showDayDebriefSheet(
    BuildContext context, DayFeedProvider feed) async {
  HapticFeedback.selectionClick();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DebriefSheet(feed: feed),
  );
}

class _DebriefSheet extends StatefulWidget {
  final DayFeedProvider feed;
  const _DebriefSheet({required this.feed});
  @override
  State<_DebriefSheet> createState() => _DebriefSheetState();
}

class _DebriefSheetState extends State<_DebriefSheet> {
  final GlobalKey _cardKey = GlobalKey();
  late final ConfettiController _confetti;
  late final Future<DayScore> _future;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    DayRituals.instance.loadDay(dayKeyOf(DateTime.now()));
    NutritionProvider? nutrition;
    FitnessProvider? fitness;
    PedometerProvider? pedometer;
    try {
      nutrition = context.read<NutritionProvider>();
    } catch (_) {}
    try {
      fitness = context.read<FitnessProvider>();
    } catch (_) {}
    try {
      pedometer = context.read<PedometerProvider>();
    } catch (_) {}
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    _future = DayAnalytics.load(
      weekStart: monday,
      nutrition: nutrition,
      fitness: fitness,
      pedometer: pedometer,
    ).then((data) {
      final score = data.week.days[now.weekday - 1];
      if (score.score >= 80) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _confetti.play();
        });
      }
      return score;
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    HapticFeedback.mediumImpact();
    try {
      final boundary = _cardKey.currentContext!.findRenderObject()
      as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/zal_day_${dayKeyOf(DateTime.now())}.png');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)],
          text: 'Мой день в Zal Life 🌿');
    } catch (e) {
      debugPrint('share error: $e');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.86,
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
      child: SafeArea(
        top: false,
        child: Stack(children: [
          Column(children: [
            Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                    color: _Zal.line,
                    borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 14),
            Row(children: [
              Text('Итог дня',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w900)),
              const Spacer(),
              const Icon(Icons.nightlight_round, color: _Zal.blue, size: 20),
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<DayScore>(
                future: _future,
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(color: _Zal.sage));
                  }
                  final s = snap.data!;
                  return ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      RepaintBoundary(
                        key: _cardKey,
                        child: _shareCard(s),
                      ),
                      const SizedBox(height: 14),
                      _metrics(s),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _sharing ? null : _share,
                          icon: _sharing
                              ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Color(0xFF10160D)))
                              : const Icon(Icons.ios_share_rounded, size: 18),
                          label: Text(_sharing ? 'Готовим картинку…' : 'ПОДЕЛИТЬСЯ ДНЁМ',
                              style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .8)),
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: const Color(0xFF10160D),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ]),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              emissionFrequency: 0.06,
              numberOfParticles: 24,
              maxBlastForce: 22,
              minBlastForce: 8,
              gravity: 0.25,
              colors: const [
                _Zal.lime,
                _Zal.peach,
                _Zal.sage,
                _Zal.blue,
                _Zal.yellow
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _shareCard(DayScore s) {
    final color = s.score >= 80
        ? _Zal.lime
        : s.score >= 50
        ? _Zal.yellow
        : _Zal.peach;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A251D), Color(0xFF0D120F)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('ZAL LIFE',
              style: GoogleFonts.manrope(
                  color: _Zal.lime,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5)),
          const Spacer(),
          Text(dayKeyOf(DateTime.now()),
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${s.score}',
              style: GoogleFonts.manrope(
                  color: color,
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  height: .9,
                  letterSpacing: -3)),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('/ 100',
                style: GoogleFonts.manrope(
                    color: _Zal.muted,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ),
          const Spacer(),
          Text('СКОР ДНЯ',
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5)),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 8,
            child: Stack(children: [
              Positioned.fill(child: ColoredBox(color: _Zal.line)),
              FractionallySizedBox(
                widthFactor: (s.score / 100).clamp(0.0, 1.0),
                child: Container(color: color),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          s.score >= 80
              ? 'Сильный день. Так держать 🌿'
              : s.score >= 50
              ? 'Хороший день. Есть куда расти 💪'
              : 'День был непростым. Завтра получится лучше 🌱',
          style: GoogleFonts.inter(
              color: _Zal.ink.withOpacity(0.85),
              fontSize: 12,
              fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }

  Widget _metrics(DayScore s) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Row(children: [
        Expanded(
            child: _m('👣', '${s.steps}', 'шагов', _Zal.blue)),
        Expanded(
            child: _m('🍽', '${s.kcal.round()}', 'ккал', _Zal.peach)),
        Expanded(
            child: _m('😴', s.sleepHours.toStringAsFixed(1), 'ч сна', _Zal.sage)),
        Expanded(
            child: _m('✅', '${(s.adherence * 100).round()}%', 'по плану', _Zal.lime)),
      ]),
    );
  }

  Widget _m(String emoji, String value, String label, Color c) => Column(
    children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(height: 5),
      Text(value,
          style: GoogleFonts.manrope(
              color: c, fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(label,
          style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8.5)),
    ],
  );
}
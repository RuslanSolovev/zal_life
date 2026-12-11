import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/work_profile.dart';
import '../../providers/day_feed_provider.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const sage = Color(0xFF8CD9B4);
}

Future<void> showWorkProfileSheet(BuildContext context, DayFeedProvider feed) async {
  HapticFeedback.selectionClick();
  final cur = feed.workProfile;
  var presetId = cur?.presetId ?? 'office';
  var met = (cur?.met ?? 1.5).clamp(1.0, 9.0).toDouble();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Container(
        height: MediaQuery.sizeOf(ctx).height * 0.74,
        decoration: const BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
        child: SafeArea(
          top: false,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                  width: 38, height: 4,
                  decoration: BoxDecoration(
                      color: _Zal.line, borderRadius: BorderRadius.circular(5))),
            ),
            const SizedBox(height: 16),
            Text('ПРОФИЛЬ РАБОТЫ',
                style: GoogleFonts.inter(
                    color: _Zal.sage, fontSize: 10,
                    fontWeight: FontWeight.w800, letterSpacing: 1.8)),
            const SizedBox(height: 4),
            Text('Кем ты работаешь?',
                style: GoogleFonts.manrope(
                    color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text('MET — коэффициент энергозатрат. От него зависит батарея дня и аналитика.',
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, height: 1.4)),
            const SizedBox(height: 15),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(
                    spacing: 7, runSpacing: 7,
                    children: kWorkPresets.map((p) {
                      final sel = p.id == presetId;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheet(() { presetId = p.id; met = p.met; });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? _Zal.sage.withOpacity(0.16) : _Zal.paper,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? _Zal.sage : _Zal.line),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(p.emoji, style: const TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            Text(p.name,
                                style: GoogleFonts.inter(
                                    color: sel ? _Zal.ink : _Zal.muted,
                                    fontSize: 11.5, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 5),
                            Text(p.met.toStringAsFixed(1),
                                style: GoogleFonts.inter(
                                    color: _Zal.sage, fontSize: 10,
                                    fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Text('ТОЧНАЯ ПОДСТРОЙКА',
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 9,
                            fontWeight: FontWeight.w800, letterSpacing: 1.3)),
                    const Spacer(),
                    Text('MET ${met.toStringAsFixed(1)}',
                        style: GoogleFonts.manrope(
                            color: _Zal.sage, fontSize: 14, fontWeight: FontWeight.w800)),
                  ]),
                  Slider(
                    value: met, min: 1, max: 9, divisions: 16,
                    activeColor: _Zal.sage, inactiveColor: _Zal.line,
                    onChanged: (v) => setSheet(() => met = v),
                  ),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('сидячая', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9)),
                    Text('тяжёлая физическая',
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9)),
                  ]),
                  const SizedBox(height: 12),
                ]),
              ),
            ),
            SizedBox(
              width: double.infinity, height: 52,
              child: FilledButton(
                onPressed: () async {
                  final nav = Navigator.of(ctx);
                  final preset = kWorkPresets.firstWhere((p) => p.id == presetId);
                  HapticFeedback.lightImpact();
                  await feed.saveWorkProfile(WorkProfile(
                      id: 'active', presetId: presetId, name: preset.name, met: met));
                  nav.pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _Zal.sage,
                  foregroundColor: const Color(0xFF10160D),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                ),
                child: Text('СОХРАНИТЬ',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}
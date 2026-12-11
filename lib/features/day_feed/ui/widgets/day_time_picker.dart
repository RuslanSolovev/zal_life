// Пикер «минуты от полуночи». Часы 0–29: >=24 = следующий день (отбой за полночь).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const sage = Color(0xFF8CD9B4);
}

Future<int?> showDayTimePicker(BuildContext context,
    {int? initialMin, String title = 'Время'}) async {
  final init = (initialMin ?? 420).clamp(0, 1795);
  var hour = init ~/ 60;
  var mi = (init % 60) ~/ 5;
  final hCtrl = FixedExtentScrollController(initialItem: hour);
  final mCtrl = FixedExtentScrollController(initialItem: mi);

  final result = await showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        Widget wheel({
          required FixedExtentScrollController ctrl,
          required int count,
          required int selected,
          required ValueChanged<int> onChanged,
          required String Function(int) label,
        }) =>
            SizedBox(
              height: 150,
              child: ListWheelScrollView.useDelegate(
                controller: ctrl,
                itemExtent: 42,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) {
                  HapticFeedback.selectionClick();
                  onChanged(i);
                  setSheet(() {});
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: count,
                  builder: (ctx, i) => Center(
                    child: Text(label(i),
                        style: GoogleFonts.manrope(
                            color: i == selected ? _Zal.lime : _Zal.muted,
                            fontSize: i == selected ? 27 : 18,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            );

        return Container(
          height: MediaQuery.sizeOf(ctx).height * 0.46,
          decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          padding: const EdgeInsets.fromLTRB(20, 11, 20, 14),
          child: SafeArea(
            top: false,
            child: Column(children: [
              Container(
                  width: 38, height: 4,
                  decoration: BoxDecoration(
                      color: _Zal.line, borderRadius: BorderRadius.circular(5))),
              const SizedBox(height: 14),
              Row(children: [
                Text(title,
                    style: GoogleFonts.manrope(
                        color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                if (hour >= 24)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                        color: _Zal.sage.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('+1 день',
                        style: GoogleFonts.inter(
                            color: _Zal.sage, fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
              ]),
              Expanded(
                child: Row(children: [
                  Expanded(
                      child: wheel(
                          ctrl: hCtrl, count: 30, selected: hour,
                          onChanged: (i) => hour = i,
                          label: (i) => i.toString().padLeft(2, '0'))),
                  Text(':',
                      style: GoogleFonts.manrope(
                          color: _Zal.muted, fontSize: 26, fontWeight: FontWeight.w800)),
                  Expanded(
                      child: wheel(
                          ctrl: mCtrl, count: 12, selected: mi,
                          onChanged: (i) => mi = i,
                          label: (i) => (i * 5).toString().padLeft(2, '0'))),
                ]),
              ),
              SizedBox(
                width: double.infinity, height: 50,
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx, hour * 60 + mi * 5);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.lime,
                    foregroundColor: const Color(0xFF10160D),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('СОХРАНИТЬ',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),
            ]),
          ),
        );
      },
    ),
  );
  hCtrl.dispose();
  mCtrl.dispose();
  return result;
}
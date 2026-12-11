// Настройка якорных времён: приёмы пищи + тренировка.
// Единый источник — DaySettings. Факт еды приходит из дневника питания,
// факт тренировок — из журнала; на таймлайн они встают в эти часы.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../nutrition/models/nutrition_models.dart';
import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_settings.dart';
import 'day_time_picker.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const peach = Color(0xFFFFB17A);
  static const sage = Color(0xFF8CD9B4);
}

Future<void> showMealAnchorsSheet(
    BuildContext context,
    DayFeedProvider feed,
    ) async {
  HapticFeedback.selectionClick();
  final settings = DaySettings.instance;
  await settings.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.sizeOf(ctx).height * 0.74,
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
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Часы дня',
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                        'Плановые времена для ленты. Факт еды — из дневника, '
                            'факт тренировок — из журнала.',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10.5,
                            height: 1.35)),
                  ]),
            ),
            const Icon(Icons.schedule_rounded,
                color: _Zal.sage, size: 20),
          ]),
          const SizedBox(height: 14),
          Expanded(
            child: AnimatedBuilder(
              animation: settings,
              builder: (_, __) => ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _sectionLabel('ПРИЁМЫ ПИЩИ'),
                  const SizedBox(height: 8),
                  for (final m in MealType.values)
                    _anchorRow(ctx, feed, settings, m),
                  const SizedBox(height: 16),
                  _sectionLabel('ТРЕНИРОВКА'),
                  const SizedBox(height: 8),
                  _workoutRow(ctx, settings),
                  const SizedBox(height: 14),
                  Material(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        await settings.reset();
                        await feed.applyMealAnchors();
                      },
                      child: Container(
                        padding:
                        const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border:
                            Border.all(color: _Zal.line)),
                        child: Center(
                          child: Text('СБРОСИТЬ К СТАНДАРТНЫМ',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .6)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

Widget _sectionLabel(String t) => Text(t,
    style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5));

Widget _anchorRow(BuildContext ctx, DayFeedProvider feed,
    DaySettings settings, MealType meal) {
  final anchor = settings.anchorFor(meal);
  final changed = !settings.isDefault(meal);
  return Container(
    margin: const EdgeInsets.only(bottom: 7),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color:
            changed ? _Zal.peach.withOpacity(0.35) : _Zal.line)),
    child: Row(children: [
      Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _Zal.peach.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10)),
          child: Text(meal.emoji, style: const TextStyle(fontSize: 16))),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(meal.displayName,
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  changed
                      ? 'по умолчанию '
                      '${formatDayMinutes(DaySettings.defaults[meal]!)}'
                      : 'стандартное время',
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 9.5)),
            ]),
      ),
      GestureDetector(
        onTap: () async {
          HapticFeedback.selectionClick();
          final r = await showDayTimePicker(ctx,
              initialMin: anchor, title: meal.displayName);
          if (r == null) return;
          await settings.setAnchor(meal, r);
          await feed.applyMealAnchors();
        },
        child: Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: changed
                      ? _Zal.peach.withOpacity(0.5)
                      : _Zal.line)),
          child: Text(
              '${formatDayMinutes(anchor)}'
                  '${anchor >= 1440 ? '⁺¹' : ''}',
              style: GoogleFonts.manrope(
                  color: changed ? _Zal.peach : _Zal.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
        ),
      ),
    ]),
  );
}

Widget _workoutRow(BuildContext ctx, DaySettings settings) {
  final anchor = settings.workoutAnchor;
  final changed = !settings.isWorkoutDefault;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color:
            changed ? _Zal.lime.withOpacity(0.4) : _Zal.line)),
    child: Row(children: [
      Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: _Zal.lime.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10)),
          child: const Text('🏋', style: TextStyle(fontSize: 16))),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Тренировка',
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  changed
                      ? 'по умолчанию '
                      '${formatDayMinutes(DaySettings.defaultWorkoutAnchor)}'
                      : 'сюда встают программы и логи',
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 9.5)),
            ]),
      ),
      GestureDetector(
        onTap: () async {
          HapticFeedback.selectionClick();
          final r = await showDayTimePicker(ctx,
              initialMin: anchor, title: 'Тренировка');
          if (r == null) return;
          await settings.setWorkoutAnchor(r);
        },
        child: Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: changed
                      ? _Zal.lime.withOpacity(0.5)
                      : _Zal.line)),
          child: Text(formatDayMinutes(anchor),
              style: GoogleFonts.manrope(
                  color: changed ? _Zal.lime : _Zal.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
        ),
      ),
    ]),
  );
}
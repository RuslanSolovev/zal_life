// 🎯 v18: UI планов достижения — в дизайн-системе Zal.
// Бейдж статуса, карточка плана, прогноз 2.0, коуч, чекпоинты,
// what-if, график с плановой траекторией, листы плана/replan,
// селектор темпа для создания цели, подсказка на тренировке.
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../models/fitness_plan.dart';
import '../../../providers/fitness_provider.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const paper2 = Color(0xFF1A221D);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const subtle = Color(0xFF59645D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const forest2 = Color(0xFF202B22);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
}

class _R {
  final double scale;
  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);
  double s(double v) => v * scale;
  double fs(double v) => v * scale;
}

const _months = ['янв','фев','мар','апр','мая','июн','июл','авг','сен','окт','ноя','дек'];
String _fmtDate(DateTime d) {
  final y = d.year != DateTime.now().year ? ' ${d.year}' : '';
  return '${d.day} ${_months[d.month - 1]}$y';
}
String _weeksWord(int n) {
  if (n % 10 == 1 && n % 100 != 11) return 'неделя';
  if ([2, 3, 4].contains(n % 10) && ![12, 13, 14].contains(n % 100)) return 'недели';
  return 'недель';
}
String _daysWord(int n) {
  if (n % 10 == 1 && n % 100 != 11) return 'день';
  if ([2, 3, 4].contains(n % 10) && ![12, 13, 14].contains(n % 100)) return 'дня';
  return 'дней';
}

Color _toneColor(AdviceTone t) => switch (t) {
  AdviceTone.success => _Zal.sage,
  AdviceTone.warning => _Zal.peach,
  AdviceTone.danger => _Zal.rose,
  AdviceTone.info => _Zal.blue,
};

TextStyle _label(_R r, {Color color = _Zal.muted}) => GoogleFonts.inter(
    color: color, fontSize: r.fs(9), fontWeight: FontWeight.w800, letterSpacing: 1.4);
TextStyle _title(_R r, {double size = 18, Color color = _Zal.ink}) =>
    GoogleFonts.manrope(
        color: color, fontSize: r.fs(size), fontWeight: FontWeight.w800, letterSpacing: -0.5);
TextStyle _body(_R r, {Color color = _Zal.muted, double size = 12}) =>
    GoogleFonts.inter(color: color, fontSize: r.fs(size), height: 1.45, fontWeight: FontWeight.w500);

BoxDecoration _cardDec(_R r, {double radius = 22}) => BoxDecoration(
    color: _Zal.paper,
    borderRadius: BorderRadius.circular(r.s(radius)),
    border: Border.all(color: _Zal.line));

void _snack(BuildContext context, String text, Color color,
    {SnackBarAction? action}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(color == _Zal.rose ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
          color: color, size: 18),
      const SizedBox(width: 8),
      Expanded(
          child: Text(text,
              style: GoogleFonts.inter(
                  color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w700))),
    ]),
    backgroundColor: _Zal.forest2,
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.all(16),
    action: action,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ));
}

// ══════════════════════════════════════════════════════════════
// 1. БЕЙДЖ СТАТУСА «УКЛАДЫВАЕМСЯ ЛИ»
// ══════════════════════════════════════════════════════════════
class PlanStatusBadge extends StatelessWidget {
  final FitnessTarget target;
  final bool compact;
  final bool onDark;
  const PlanStatusBadge(
      {super.key, required this.target, this.compact = false, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final s = target.planStatus;
    if (s == TargetPlanStatus.noPlan) return const SizedBox.shrink();
    final d = target.planDelta ?? 0;
    final (IconData icon, String label, Color color) = switch (s) {
      TargetPlanStatus.ahead => (
      Icons.trending_up_rounded,
      'Опережение +${FitnessPlan.f(d)}',
      _Zal.sage
      ),
      TargetPlanStatus.onTrack => (Icons.check_circle_rounded, 'В графике', _Zal.lime),
      TargetPlanStatus.behind => (
      Icons.trending_down_rounded,
      'Отставание −${FitnessPlan.f(d.abs())}',
      _Zal.rose
      ),
      TargetPlanStatus.completed => (
      Icons.emoji_events_rounded,
      'Достигнуто',
      _Zal.limeDark
      ),
      TargetPlanStatus.noPlan => (Icons.route_rounded, '', _Zal.muted),
    };
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: r.s(compact ? 8 : 10), vertical: r.s(compact ? 5 : 7)),
      decoration: BoxDecoration(
        color: onDark ? Colors.black.withOpacity(0.45) : color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(r.s(compact ? 8 : 10)),
        border: Border.all(
            color: onDark ? Colors.white.withOpacity(0.15) : color.withOpacity(0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: r.s(compact ? 11 : 13)),
        SizedBox(width: r.s(5)),
        Text(label.toUpperCase(),
            style: GoogleFonts.inter(
                color: color,
                fontSize: r.fs(compact ? 8 : 9),
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 2. КАРТОЧКА ПЛАНА (темп + сегодня по плану + финиш + итоги недели)
// ══════════════════════════════════════════════════════════════
class TargetPlanCard extends StatelessWidget {
  final FitnessTarget target;
  const TargetPlanCard({super.key, required this.target});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final provider = context.read<FitnessProvider>();
    if (!target.hasPlan) {
      return Container(
        margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
        padding: EdgeInsets.all(r.s(18)),
        decoration: _cardDec(r),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: r.s(44), height: r.s(44),
              decoration: BoxDecoration(
                  color: _Zal.lime.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(r.s(13))),
              child: Icon(Icons.route_rounded, color: _Zal.lime, size: r.s(21)),
            ),
            SizedBox(width: r.s(12)),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ПЛАН ДОСТИЖЕНИЯ', style: _label(r, color: _Zal.limeDark)),
                  SizedBox(height: r.s(3)),
                  Text('План не задан', style: _title(r, size: 16)),
                ])),
          ]),
          SizedBox(height: r.s(10)),
          Text('Задай темп — «+2 кг в неделю» или от дедлайна — и увидишь траекторию, статус и честный прогноз.',
              style: _body(r)),
          SizedBox(height: r.s(14)),
          SizedBox(
            width: double.infinity, height: r.s(46),
            child: FilledButton(
              onPressed: () => showTargetPlanSheet(context, provider, target),
              style: FilledButton.styleFrom(
                  backgroundColor: _Zal.lime, foregroundColor: _Zal.forest,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.s(13)))),
              child: Text('ЗАДАТЬ ТЕМП',
                  style: GoogleFonts.inter(
                      fontSize: r.fs(11), fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
          ),
        ]),
      );
    }

    final now = DateTime.now();
    final weekly = FitnessPlan.weeklySummary(target);
    final finish = FitnessPlan.simulateFinish(target, target.planPacePerWeek);
    final req = target.requiredPacePerWeek;
    final meets = target.planMeetsDeadline;
    final behindWeeks = target.weeksBehind;
    final sign = target.isAscending ? '+' : '−';
    final ratio = (weekly?.ratio ?? 0).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.all(r.s(18)),
      decoration: _cardDec(r),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ПЛАН ДОСТИЖЕНИЯ', style: _label(r, color: target.accentColor)),
                SizedBox(height: r.s(6)),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$sign${FitnessPlan.f(target.planPace ?? 0)}',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink, fontSize: r.fs(30), fontWeight: FontWeight.w800,
                          letterSpacing: -1.4, height: 1,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                  SizedBox(width: r.s(6)),
                  Padding(
                    padding: EdgeInsets.only(bottom: r.s(3)),
                    child: Text('${target.unit} / ${target.planPeriod.short}',
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: r.fs(12), fontWeight: FontWeight.w600)),
                  ),
                ]),
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            PlanStatusBadge(target: target),
            SizedBox(height: r.s(6)),
            Text(
                target.planMode == TargetPlanMode.deadline ? 'ОТ ДЕДЛАЙНА' : 'СВОЙ ТЕМП',
                style: _label(r, color: _Zal.subtle)),
          ]),
        ]),
        SizedBox(height: r.s(16)),
        Container(height: 1, color: _Zal.line),
        SizedBox(height: r.s(14)),
        Row(children: [
          Expanded(child: _fact(r, 'СЕГОДНЯ ПО ПЛАНУ',
              '${FitnessPlan.f(target.plannedValueAt(now))} ${target.unit}', _Zal.ink)),
          Expanded(child: _fact(r, 'ФИНИШ ПО ПЛАНУ',
              finish != null ? _fmtDate(finish) : '—', target.accentColor)),
        ]),
        if (req != null) ...[
          SizedBox(height: r.s(12)),
          Row(children: [
            Expanded(
                child: _fact(r, 'НУЖНО К ДЕДЛАЙНУ',
                    '$sign${FitnessPlan.f(req)} ${target.unit}/нед', _Zal.peach)),
            if (meets != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: r.s(9), vertical: r.s(6)),
                decoration: BoxDecoration(
                    color: (meets ? _Zal.sage : _Zal.rose).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(r.s(9)),
                    border: Border.all(
                        color: (meets ? _Zal.sage : _Zal.rose).withOpacity(0.25))),
                child: Text(meets ? 'УСПЕВАЕМ' : 'НЕ УСПЕВАЕМ',
                    style: GoogleFonts.inter(
                        color: meets ? _Zal.sage : _Zal.rose,
                        fontSize: r.fs(8), fontWeight: FontWeight.w900, letterSpacing: 0.8)),
              ),
          ]),
        ],
        if (weekly != null) ...[
          SizedBox(height: r.s(16)),
          Row(children: [
            Text('ИТОГИ НЕДЕЛИ', style: _label(r)),
            const Spacer(),
            Text(
                '${weekly.actual >= 0 ? '+' : '−'}${FitnessPlan.f(weekly.actual.abs())} из ${FitnessPlan.f(weekly.expected)} ${target.unit}',
                style: GoogleFonts.inter(
                    color: weekly.ratio >= 1 ? _Zal.lime : _Zal.ink,
                    fontSize: r.fs(11), fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            SizedBox(width: r.s(5)),
            Text(weekly.ratio >= 1 ? '✅' : weekly.ratio >= 0.6 ? '🔸' : '🔻',
                style: TextStyle(fontSize: r.fs(11))),
          ]),
          SizedBox(height: r.s(8)),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: r.s(6),
              child: LayoutBuilder(builder: (ctx, c) => Stack(children: [
                Positioned.fill(child: ColoredBox(color: _Zal.line)),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  width: c.maxWidth * ratio,
                  decoration: BoxDecoration(
                      color: weekly.ratio >= 1 ? _Zal.lime : target.accentColor,
                      borderRadius: BorderRadius.circular(99)),
                ),
              ])),
            ),
          ),
        ],
        if (behindWeeks >= 2) ...[
          SizedBox(height: r.s(16)),
          GestureDetector(
            onTap: () => showTargetReplanSheet(context, provider, target),
            child: Container(
              padding: EdgeInsets.all(r.s(13)),
              decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  borderRadius: BorderRadius.circular(r.s(14)),
                  border: Border.all(color: _Zal.peach.withOpacity(0.3))),
              child: Row(children: [
                Icon(Icons.auto_fix_high_rounded, color: _Zal.peach, size: r.s(19)),
                SizedBox(width: r.s(10)),
                Expanded(
                    child: Text(
                        'Отставание растёт ${behindWeeks.floor()} ${_weeksWord(behindWeeks.floor())}. Пересмотреть план?',
                        style: GoogleFonts.inter(
                            color: _Zal.ink, fontSize: r.fs(12),
                            fontWeight: FontWeight.w700, height: 1.35))),
                Icon(Icons.chevron_right_rounded, color: _Zal.peach, size: r.s(20)),
              ]),
            ),
          ),
        ],
        SizedBox(height: r.s(16)),
        SizedBox(
          width: double.infinity, height: r.s(44),
          child: OutlinedButton.icon(
            onPressed: () => showTargetPlanSheet(context, provider, target),
            style: OutlinedButton.styleFrom(
                foregroundColor: _Zal.ink,
                side: const BorderSide(color: _Zal.line),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.s(13)))),
            icon: Icon(Icons.tune_rounded, size: r.s(16), color: _Zal.lime),
            label: Text('ИЗМЕНИТЬ ПЛАН',
                style: GoogleFonts.inter(
                    fontSize: r.fs(10), fontWeight: FontWeight.w900, letterSpacing: 1)),
          ),
        ),
      ]),
    );
  }

  Widget _fact(_R r, String label, String value, Color color) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: _label(r, color: _Zal.subtle)),
        SizedBox(height: r.s(5)),
        Text(value,
            style: GoogleFonts.manrope(
                color: color, fontSize: r.fs(15), fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]);
}

// ══════════════════════════════════════════════════════════════
// 3. ПРОГНОЗ 2.0
// ══════════════════════════════════════════════════════════════
class TargetForecastCard extends StatelessWidget {
  final FitnessTarget target;
  const TargetForecastCard({super.key, required this.target});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final fc = context.watch<FitnessProvider>().calculateForecast(target);
    final realistic = fc['isRealistic'] as bool? ?? false;
    final plateau = fc['isPlateau'] as bool? ?? false;
    final date = fc['date'] as DateTime?;
    final planDate = fc['planDate'] as DateTime?;
    final days = fc['days'] as int?;
    final weekly = (fc['weeklySpeed'] as double?) ?? 0;
    final conf = fc['confidence'] as String? ?? 'low';
    final meets = fc['meetsDeadline'] as bool?;
    final (confLabel, confColor) = switch (conf) {
      'high' => ('ВЫСОКАЯ ТОЧНОСТЬ', _Zal.sage),
      'medium' => ('СРЕДНЯЯ ТОЧНОСТЬ', _Zal.peach),
      _ => ('НИЗКАЯ ТОЧНОСТЬ', _Zal.muted),
    };
    final accent = plateau ? _Zal.peach : realistic ? _Zal.sage : _Zal.muted;

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.all(r.s(17)),
      decoration: _cardDec(r, radius: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: r.s(44), height: r.s(44),
            decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(r.s(13))),
            child: Icon(
                plateau ? Icons.horizontal_rule_rounded
                    : realistic ? Icons.query_stats_rounded : Icons.hourglass_empty_rounded,
                color: accent, size: r.s(21)),
          ),
          SizedBox(width: r.s(12)),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ПРОГНОЗ 2.0 · РЕГРЕССИЯ', style: _label(r)),
                SizedBox(height: r.s(4)),
                Text(
                    realistic && days != null
                        ? 'Цель через $days ${_daysWord(days)}'
                        : plateau
                        ? 'Плато ${fc['plateauWeeks']} нед.'
                        : 'Пока рано прогнозировать',
                    style: _title(r, size: 15)),
              ])),
          if (realistic)
            Text(confLabel, style: _label(r, color: confColor)),
        ]),
        SizedBox(height: r.s(8)),
        Text(fc['reason'] as String? ?? '', style: _body(r, size: 11)),
        if (realistic || planDate != null) ...[
          SizedBox(height: r.s(14)),
          Row(children: [
            Expanded(
                child: _eta(r, 'ПО ФАКТУ', date, weekly > 0 ? '+${FitnessPlan.f(weekly)}/нед' : '—',
                    target.accentColor)),
            Container(width: 1, height: r.s(34), color: _Zal.line),
            SizedBox(width: r.s(14)),
            Expanded(
                child: _eta(r, 'ПО ПЛАНУ', planDate,
                    target.hasPlan ? '+${FitnessPlan.f(target.planPacePerWeek)}/нед' : 'нет плана',
                    _Zal.lime)),
          ]),
        ],
        if (meets == false) ...[
          SizedBox(height: r.s(12)),
          Row(children: [
            Icon(Icons.event_busy_rounded, color: _Zal.rose, size: r.s(14)),
            SizedBox(width: r.s(6)),
            Expanded(
                child: Text('По текущему плану дедлайн не выдерживается',
                    style: _body(r, color: _Zal.rose, size: 11))),
          ]),
        ],
      ]),
    );
  }

  Widget _eta(_R r, String label, DateTime? date, String speed, Color color) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: _label(r, color: _Zal.subtle)),
        SizedBox(height: r.s(5)),
        Text(date != null ? _fmtDate(date) : '—',
            style: GoogleFonts.manrope(
                color: color, fontSize: r.fs(16), fontWeight: FontWeight.w800,
                letterSpacing: -0.4)),
        SizedBox(height: r.s(2)),
        Text(speed, style: _body(r, size: 10)),
      ]);
}

// ══════════════════════════════════════════════════════════════
// 4. ОФЛАЙН-КОУЧ
// ══════════════════════════════════════════════════════════════
class TargetAdviceCard extends StatelessWidget {
  final FitnessTarget target;
  const TargetAdviceCard({super.key, required this.target});

  static const _icons = {
    'log': Icons.edit_note_rounded,
    'fast': Icons.warning_amber_rounded,
    'behind': Icons.fitness_center_rounded,
    'plateau': Icons.horizontal_rule_rounded,
    'deadline': Icons.event_busy_rounded,
    'ahead': Icons.rocket_launch_rounded,
    'ontrack': Icons.check_circle_rounded,
    'plan': Icons.route_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final provider = context.watch<FitnessProvider>();
    final advices = provider.getTargetAdvice(target.id);
    if (advices.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.all(r.s(17)),
      decoration: _cardDec(r, radius: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.psychology_rounded, color: _Zal.sage, size: r.s(16)),
          SizedBox(width: r.s(7)),
          Text('СОВЕТЫ КОУЧА · ОФЛАЙН', style: _label(r, color: _Zal.sage)),
        ]),
        SizedBox(height: r.s(13)),
        for (int i = 0; i < advices.length; i++) ...[
          if (i > 0) SizedBox(height: r.s(12)),
          _tile(r, advices[i]),
        ],
      ]),
    );
  }

  Widget _tile(_R r, TargetAdvice a) {
    final color = _toneColor(a.tone);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: r.s(36), height: r.s(36),
        decoration: BoxDecoration(
            color: color.withOpacity(0.11),
            borderRadius: BorderRadius.circular(r.s(11))),
        child: Icon(_icons[a.icon] ?? Icons.lightbulb_rounded, color: color, size: r.s(17)),
      ),
      SizedBox(width: r.s(11)),
      Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.title,
                style: GoogleFonts.inter(
                    color: _Zal.ink, fontSize: r.fs(13), fontWeight: FontWeight.w800)),
            SizedBox(height: r.s(3)),
            Text(a.body, style: _body(r, size: 11.5)),
          ])),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════
// 5. ЧЕКПОИНТЫ
// ══════════════════════════════════════════════════════════════
class TargetMilestonesCard extends StatelessWidget {
  final FitnessTarget target;
  const TargetMilestonesCard({super.key, required this.target});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    context.watch<FitnessProvider>();
    final ms = FitnessPlan.milestones(target);
    if (ms.isEmpty) return const SizedBox.shrink();
    final reached = ms.where((m) => m.reached).length;
    final next = ms.where((m) => !m.reached).firstOrNull;
    final dir = target.isAscending ? 1 : -1;
    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.all(r.s(17)),
      decoration: _cardDec(r, radius: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('ЧЕКПОИНТЫ', style: _label(r, color: _Zal.peach)),
          const Spacer(),
          Text('$reached / ${ms.length}',
              style: GoogleFonts.manrope(
                  color: _Zal.subtle, fontSize: r.fs(14), fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        if (next != null) ...[
          SizedBox(height: r.s(8)),
          Text(
              'Ближайший: ${FitnessPlan.f(next.value)} ${target.unit} к ${_fmtDate(next.date)} · осталось ${FitnessPlan.f((dir * (next.value - target.currentValue)).clamp(0, double.infinity))}',
              style: GoogleFonts.inter(
                  color: _Zal.ink, fontSize: r.fs(12.5), fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ],
        SizedBox(height: r.s(16)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (int i = 0; i < ms.length; i++) _node(r, ms[i], i, ms.length),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _node(_R r, TargetMilestone m, int i, int total) {
    final isNext = !m.reached &&
        FitnessPlan.milestones(target).where((x) => !x.reached).firstOrNull == m;
    final color = m.reached ? _Zal.lime : isNext ? target.accentColor : _Zal.subtle;
    return SizedBox(
      width: r.s(84),
      child: Column(children: [
        Row(children: [
          Expanded(child: Container(height: 1.5,
              color: i == 0 ? Colors.transparent : (m.reached ? _Zal.lime.withOpacity(0.5) : _Zal.line))),
          Container(
            width: r.s(26), height: r.s(26),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: m.reached ? _Zal.lime : _Zal.canvas,
              border: Border.all(color: color, width: isNext ? 2 : 1.4),
              boxShadow: isNext ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 8)] : null,
            ),
            child: m.reached
                ? Icon(Icons.check_rounded, color: _Zal.forest, size: r.s(14))
                : isNext
                ? Icon(Icons.flag_rounded, color: color, size: r.s(12))
                : null,
          ),
          Expanded(child: Container(height: 1.5,
              color: i == total - 1 ? Colors.transparent : _Zal.line)),
        ]),
        SizedBox(height: r.s(8)),
        Text(FitnessPlan.f(m.value),
            style: GoogleFonts.manrope(
                color: m.reached ? _Zal.lime : _Zal.ink,
                fontSize: r.fs(13), fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()])),
        SizedBox(height: r.s(2)),
        Text(_fmtDate(m.date),
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: r.fs(9), fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 6. WHAT-IF СИМУЛЯТОР
// ══════════════════════════════════════════════════════════════
class TargetWhatIfCard extends StatefulWidget {
  final FitnessTarget target;
  const TargetWhatIfCard({super.key, required this.target});
  @override
  State<TargetWhatIfCard> createState() => _TargetWhatIfCardState();
}

class _TargetWhatIfCardState extends State<TargetWhatIfCard> {
  late double _pace;
  late double _min, _max;

  @override
  void initState() {
    super.initState();
    final t = widget.target;
    final g = FitnessPlan.guardrail(t.type, 0, ascending: t.isAscending);
    final base = t.hasPlan
        ? t.planPacePerWeek
        : t.requiredPacePerWeek ?? (g.min + (g.max.isFinite ? g.max : g.min * 4)) / 2;
    _min = math.max(0.1, g.min * 0.5);
    _max = math.max(
      math.max(base * 2.5, (g.max.isFinite ? g.max : g.min * 6) * 1.3),
      _min + 1,
    );
    _pace = base.clamp(_min, _max);
  }

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final provider = context.watch<FitnessProvider>();
    final t = provider.targets.firstWhere((x) => x.id == widget.target.id,
        orElse: () => widget.target);
    final finish = FitnessPlan.simulateFinish(t, _pace);
    final weeks = finish != null
        ? (finish.difference(DateTime.now()).inDays / 7).ceil()
        : null;
    final req = t.requiredPacePerWeek;
    final meets = t.deadline != null && finish != null && !finish.isAfter(t.deadline!);
    final sign = t.isAscending ? '+' : '−';
    final g = FitnessPlan.guardrail(t.type, _pace, ascending: t.isAscending);
    final gColor = _toneColor(g.tone);

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.all(r.s(17)),
      decoration: _cardDec(r, radius: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.science_rounded, color: _Zal.blue, size: r.s(16)),
          SizedBox(width: r.s(7)),
          Text('ЧТО ЕСЛИ · СИМУЛЯТОР ТЕМПА', style: _label(r, color: _Zal.blue)),
          const Spacer(),
          Text('$sign${FitnessPlan.f(_pace)} ${t.unit}/нед',
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontSize: r.fs(15), fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _Zal.lime,
            inactiveTrackColor: _Zal.line,
            thumbColor: _Zal.lime,
            overlayColor: _Zal.lime.withOpacity(0.12),
            trackHeight: 3,
          ),
          child: Slider(
            value: _pace.clamp(_min, _max),
            min: _min, max: _max, divisions: 48,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() => _pace = v);
            },
          ),
        ),
        Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ФИНИШ ПРИ ТАКОМ ТЕМПЕ', style: _label(r, color: _Zal.subtle)),
                SizedBox(height: r.s(4)),
                Text(finish != null ? _fmtDate(finish) : '—',
                    style: GoogleFonts.manrope(
                        color: _Zal.lime, fontSize: r.fs(19), fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
                if (weeks != null)
                  Text('$weeks ${_weeksWord(weeks)}', style: _body(r, size: 10)),
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: r.s(9), vertical: r.s(6)),
              decoration: BoxDecoration(
                  color: gColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(r.s(9)),
                  border: Border.all(color: gColor.withOpacity(0.25))),
              child: Text(g.label.toUpperCase(),
                  style: GoogleFonts.inter(
                      color: gColor, fontSize: r.fs(8),
                      fontWeight: FontWeight.w900, letterSpacing: 0.8)),
            ),
            if (t.deadline != null) ...[
              SizedBox(height: r.s(6)),
              Text(meets ? 'К ДЕДЛАЙНУ УСПЕВАЕМ' : 'ДЕДЛАЙН НЕ ВЫДЕРЖИМ',
                  style: _label(r, color: meets ? _Zal.sage : _Zal.rose)),
            ],
          ]),
        ]),
        if (req != null) ...[
          SizedBox(height: r.s(8)),
          Text('Для дедлайна нужно $sign${FitnessPlan.f(req)} ${t.unit}/нед',
              style: _body(r, size: 11)),
        ],
        SizedBox(height: r.s(14)),
        SizedBox(
          width: double.infinity, height: r.s(44),
          child: FilledButton(
            onPressed: () async {
              HapticFeedback.mediumImpact();
              await provider.setTargetPlan(t.id,
                  pace: _pace, period: TargetPlanPeriod.week,
                  mode: TargetPlanMode.custom);
              if (context.mounted) {
                _snack(context, 'Темп $sign${FitnessPlan.f(_pace)} ${t.unit}/нед применён', _Zal.lime);
              }
            },
            style: FilledButton.styleFrom(
                backgroundColor: _Zal.lime, foregroundColor: _Zal.forest, elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.s(13)))),
            child: Text('ПРИМЕНИТЬ ЭТОТ ТЕМП',
                style: GoogleFonts.inter(
                    fontSize: r.fs(10), fontWeight: FontWeight.w900, letterSpacing: 1)),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 7. ГРАФИК: ФАКТ + ПЛАНОВАЯ ТРАЕКТОРИЯ + КОРИДОР ±10%
// ══════════════════════════════════════════════════════════════
class PlanTrajectoryChart extends StatelessWidget {
  final FitnessTarget target;
  final List<FitnessTargetEntry> entries;
  const PlanTrajectoryChart({super.key, required this.target, required this.entries});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final sorted = List<FitnessTargetEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final values = sorted.map((e) => e.value).toList();
    final minV = values.isEmpty ? target.planStartValue : values.reduce(math.min);
    final maxV = values.isEmpty ? target.targetValue : values.reduce(math.max);
    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(14)),
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(18), r.s(18), r.s(16)),
      decoration: _cardDec(r, radius: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('АНАЛИТИКА', style: _label(r, color: target.accentColor)),
                SizedBox(height: r.s(4)),
                Text('Траектория и план', style: _title(r)),
              ])),
          Container(
            padding: EdgeInsets.symmetric(horizontal: r.s(10), vertical: r.s(7)),
            decoration: BoxDecoration(
                color: _Zal.canvas, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _Zal.line)),
            child: Text('${sorted.length} ТОЧЕК', style: _label(r)),
          ),
        ]),
        SizedBox(height: r.s(20)),
        SizedBox(
          height: r.s(170), width: double.infinity,
          child: CustomPaint(
            painter: _PlanChartPainter(
              points: sorted.map((e) => (value: e.value, date: e.date)).toList(),
              target: target,
              accentColor: target.accentColor,
            ),
          ),
        ),
        SizedBox(height: r.s(14)),
        Wrap(spacing: r.s(14), runSpacing: r.s(6), children: [
          _legend(r, Container(width: r.s(14), height: 3,
              decoration: BoxDecoration(color: target.accentColor,
                  borderRadius: BorderRadius.circular(2))), 'Факт'),
          if (target.hasPlan) ...[
            _legend(r, CustomPaint(size: Size(r.s(16), 3), painter: _DashSwatch()), 'План'),
            _legend(r, Container(width: r.s(14), height: r.s(8),
                decoration: BoxDecoration(color: _Zal.sage.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(2))), 'Коридор ±10%'),
          ],
          _legend(r, Container(width: 2, height: r.s(10), color: _Zal.peach), 'Сегодня'),
        ]),
        SizedBox(height: r.s(15)),
        Container(height: 1, color: _Zal.line),
        SizedBox(height: r.s(14)),
        Row(children: [
          Expanded(child: _metric(r, 'МИНИМУМ', FitnessPlan.f(minV), _Zal.muted)),
          Expanded(child: _metric(r, 'МАКСИМУМ', FitnessPlan.f(maxV), target.accentColor)),
          Expanded(child: _metric(r, 'ЦЕЛЬ', FitnessPlan.f(target.targetValue), _Zal.lime)),
        ]),
      ]),
    );
  }

  Widget _legend(_R r, Widget swatch, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    swatch, SizedBox(width: r.s(6)),
    Text(label, style: GoogleFonts.inter(
        color: _Zal.muted, fontSize: r.fs(10), fontWeight: FontWeight.w600)),
  ]);

  Widget _metric(_R r, String label, String value, Color color) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.manrope(
            color: color, fontSize: r.fs(17), fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()])),
        SizedBox(height: r.s(4)),
        Text(label, style: _label(r, color: _Zal.subtle)),
      ]);
}

class _DashSwatch extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = _Zal.ink.withOpacity(0.6)..strokeWidth = 2;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 1), Offset(math.min(x + 4, size.width), 1), p);
      x += 7;
    }
  }
  @override
  bool shouldRepaint(covariant _DashSwatch old) => false;
}

class _PlanChartPainter extends CustomPainter {
  final List<({double value, DateTime date})> points;
  final FitnessTarget target;
  final Color accentColor;
  _PlanChartPainter({required this.points, required this.target, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final now = DateTime.now();
    final hasPlan = target.hasPlan;

    // ── Домен X: реальные даты ──
    DateTime xStart = points.isNotEmpty ? points.first.date : now;
    if (hasPlan && target.planStartDate.isBefore(xStart)) xStart = target.planStartDate;
    DateTime xEnd = now;
    if (points.isNotEmpty && points.last.date.isAfter(xEnd)) xEnd = points.last.date;
    var spanUs = xEnd.difference(xStart).inMicroseconds;
    if (spanUs <= 0) {
      xStart = xStart.subtract(const Duration(days: 3));
      xEnd = xEnd.add(const Duration(days: 3));
      spanUs = xEnd.difference(xStart).inMicroseconds;
    }
    double xOf(DateTime d) =>
        (d.difference(xStart).inMicroseconds / spanUs).clamp(0.0, 1.0) * size.width;

    // ── Домен Y ──
    final ys = <double>[target.targetValue, ...points.map((p) => p.value)];
    if (hasPlan) {
      ys.add(target.planStartValue);
      ys.add(target.plannedValueAt(xEnd));
      ys.add(target.plannedValueAt(xEnd) + target.planTolerance);
      ys.add(target.plannedValueAt(xEnd) - target.planTolerance);
    }
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    final raw = maxY - minY;
    final chartMin = minY - (raw == 0 ? 1 : raw * 0.14);
    final chartRange = raw == 0 ? 2.0 : raw * 1.28;
    double yOf(double v) =>
        size.height - ((v - chartMin) / chartRange).clamp(0.0, 1.0) * size.height;

    // ── Сетка ──
    final grid = Paint()..color = _Zal.line.withOpacity(0.75)..strokeWidth = 1;
    for (int i = 0; i < 4; i++) {
      final y = size.height * i / 3;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width), y), grid);
        x += 7;
      }
    }

    // ── Коридор + плановая линия ──
    if (hasPlan) {
      final pStart = Offset(xOf(target.planStartDate), yOf(target.planStartValue));
      final pEnd = Offset(xOf(xEnd), yOf(target.plannedValueAt(xEnd)));
      final tolPx = (target.planTolerance / chartRange) * size.height;
      final corridor = Path()
        ..moveTo(pStart.dx, (pStart.dy - tolPx).clamp(0.0, size.height))
        ..lineTo(pEnd.dx, (pEnd.dy - tolPx).clamp(0.0, size.height))
        ..lineTo(pEnd.dx, (pEnd.dy + tolPx).clamp(0.0, size.height))
        ..lineTo(pStart.dx, (pStart.dy + tolPx).clamp(0.0, size.height))
        ..close();
      canvas.drawPath(corridor, Paint()..color = _Zal.sage.withOpacity(0.09));
      _dash(canvas, pStart, pEnd,
          Paint()..color = _Zal.ink.withOpacity(0.55)..strokeWidth = 1.6);
      // чекпоинты на плановой линии
      for (final m in FitnessPlan.milestones(target)) {
        if (m.date.isBefore(xStart) || m.date.isAfter(xEnd)) continue;
        final c = Offset(xOf(m.date), yOf(m.value));
        canvas.drawCircle(c, 3.2, Paint()..color = _Zal.canvas);
        canvas.drawCircle(c, 3.2,
            Paint()
              ..color = m.reached ? _Zal.lime : _Zal.muted
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4);
      }
    }

    // ── Горизонталь цели ──
    final ty = yOf(target.targetValue);
    _dash(canvas, Offset(0, ty), Offset(size.width, ty),
        Paint()..color = _Zal.lime.withOpacity(0.55)..strokeWidth = 1.3);

    // ── Сегодня ──
    final tx = xOf(now);
    final todayPaint = Paint()..color = _Zal.peach.withOpacity(0.5)..strokeWidth = 1;
    double yy = 0;
    while (yy < size.height) {
      canvas.drawLine(Offset(tx, yy), Offset(tx, math.min(yy + 3, size.height)), todayPaint);
      yy += 7;
    }
    final tp = TextPainter(
      text: TextSpan(
          text: 'СЕГОДНЯ',
          style: TextStyle(
              color: _Zal.peach.withOpacity(0.8), fontSize: 7.5,
              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((tx - tp.width - 4).clamp(0.0, size.width - tp.width), 1));

    // ── Фактическая линия ──
    if (points.isEmpty) return;
    final coords = points
        .map((p) => Offset(xOf(p.date), yOf(p.value)))
        .toList();
    final path = _smooth(coords);
    final fill = Path.from(path)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();
    canvas.drawPath(fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [accentColor.withOpacity(0.22), accentColor.withOpacity(0.015)],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)));
    if (coords.length > 1) {
      canvas.drawPath(path,
          Paint()
            ..color = accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
    for (int i = 0; i < coords.length; i++) {
      final last = i == coords.length - 1;
      canvas.drawCircle(coords[i], last ? 7 : 5, Paint()..color = _Zal.paper);
      canvas.drawCircle(coords[i], last ? 5 : 3, Paint()..color = accentColor);
      if (last) {
        canvas.drawCircle(coords[i], 9,
            Paint()
              ..color = accentColor.withOpacity(0.17)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }
  }

  void _dash(Canvas canvas, Offset a, Offset b, Paint paint,
      {double dash = 5, double gap = 4}) {
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    double d = 0;
    while (d < total) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, total), paint);
      d += dash + gap;
    }
  }

  Path _smooth(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length < 2) return path;
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx, p2.dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _PlanChartPainter old) =>
      old.points != points ||
          old.target.currentValue != target.currentValue ||
          old.target.extra != target.extra ||
          old.target.targetValue != target.targetValue ||
          old.accentColor != accentColor;
}

// ══════════════════════════════════════════════════════════════
// 8. СЕЛЕКТОР ТЕМПА (в создании цели и в листе плана)
// ══════════════════════════════════════════════════════════════
class PlanPaceSelector extends StatefulWidget {
  final FitnessTargetType type;
  final String unit;
  final TextEditingController targetController;
  final DateTime? parentDeadline;
  final UserFitnessProfile? profile;
  final bool showStartValue;
  final double currentValue;
  final double initialStartValue;
  final PlanConfig? initial;
  final ValueChanged<PlanConfig> onChanged;
  const PlanPaceSelector({
    super.key,
    required this.type,
    required this.unit,
    required this.targetController,
    required this.onChanged,
    this.parentDeadline,
    this.profile,
    this.showStartValue = false,
    this.currentValue = 0,
    this.initialStartValue = 0,
    this.initial,
  });
  @override
  State<PlanPaceSelector> createState() => _PlanPaceSelectorState();
}

class _PlanPaceSelectorState extends State<PlanPaceSelector> {
  late bool _enabled;
  late TargetPlanMode _mode;
  late TargetPlanPeriod _period;
  late TextEditingController _paceCtrl;
  late TextEditingController _startCtrl;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _enabled = i?.enabled ?? false;
    _mode = i?.mode ?? TargetPlanMode.custom;
    _period = i?.period ?? TargetPlanPeriod.week;
    _paceCtrl = TextEditingController(
        text: (i != null && i.pace > 0) ? FitnessPlan.f(i.pace) : '');
    _startCtrl = TextEditingController(
        text: widget.initialStartValue > 0 ? FitnessPlan.f(widget.initialStartValue) : '');
    _deadline = i?.deadline ?? widget.parentDeadline;
    widget.targetController.addListener(_onInput);
    _paceCtrl.addListener(_onInput);
    _startCtrl.addListener(_onInput);
    _emit();
  }

  @override
  void didUpdateWidget(covariant PlanPaceSelector old) {
    super.didUpdateWidget(old);
    if (old.parentDeadline != widget.parentDeadline) {
      _deadline = widget.parentDeadline ?? _deadline;
      _emit();
    }
    if (old.type != widget.type) _emit();
  }

  @override
  void dispose() {
    widget.targetController.removeListener(_onInput);
    _paceCtrl.dispose();
    _startCtrl.dispose();
    super.dispose();
  }

  void _onInput() {
    setState(() {});
    _emit();
  }

  double get _target =>
      double.tryParse(widget.targetController.text.trim().replaceAll(',', '.')) ?? 0;
  double get _start => widget.showStartValue
      ? (double.tryParse(_startCtrl.text.trim().replaceAll(',', '.')) ?? 0)
      : widget.currentValue;
  bool get _ascending => _target >= _start;

  double get _pace {
    if (_mode == TargetPlanMode.deadline) {
      if (_deadline == null || _target <= 0) return 0;
      return FitnessPlan.paceForDeadline(
          fromValue: _start, targetValue: _target,
          deadline: _deadline!, period: _period);
    }
    return double.tryParse(_paceCtrl.text.trim().replaceAll(',', '.')) ?? 0;
  }

  void _emit() {
    final pace = _pace;
    final valid = _enabled &&
        _target > 0 &&
        _start > 0 &&
        (_ascending ? _target > _start : _target < _start) &&
        pace > 0 &&
        (_mode == TargetPlanMode.custom || _deadline != null);
    widget.onChanged(PlanConfig(
      enabled: _enabled,
      isValid: valid,
      mode: _mode,
      period: _period,
      pace: pace,
      startValue: _start,
      deadline: _deadline,
    ));
  }

  Future<void> _pickDeadline() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 60)),
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: _Zal.lime, onPrimary: _Zal.forest,
              surface: _Zal.paper, onSurface: _Zal.ink),
          dialogTheme: const DialogThemeData(backgroundColor: _Zal.paper),
        ),
        child: child!,
      ),
    );
    if (d != null) {
      setState(() => _deadline = d);
      _emit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final pace = _pace;
    final weekly = pace / _period.days * 7;
    final g = FitnessPlan.guardrail(widget.type, weekly,
        ascending: _ascending,
        bodyWeight: widget.profile?.currentWeight,
        levelName: widget.profile?.level.name,
        unit: widget.unit);
    final gColor = _toneColor(g.tone);
    final sign = _ascending ? '+' : '−';
    final rem = (_target - _start).abs();
    final finishDays = pace > 0 ? (rem / pace * _period.days).ceil() : null;
    final finish = finishDays != null
        ? DateTime.now().add(Duration(days: finishDays))
        : null;

    return Container(
      padding: EdgeInsets.all(r.s(14)),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(16)),
          border: Border.all(
              color: _enabled ? _Zal.lime.withOpacity(0.35) : _Zal.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.route_rounded, color: _Zal.lime, size: r.s(17)),
          SizedBox(width: r.s(8)),
          Expanded(child: Text('ПЛАН ТЕМПА', style: _label(r, color: _Zal.limeDark))),
          Switch(
            value: _enabled,
            activeColor: _Zal.forest,
            activeTrackColor: _Zal.lime,
            inactiveThumbColor: _Zal.muted,
            inactiveTrackColor: _Zal.line,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() => _enabled = v);
              _emit();
            },
          ),
        ]),
        if (!_enabled)
          Text('Как достигать: «$sign 2 ${widget.unit} в неделю» — график, статус и прогноз',
              style: _body(r, size: 11)),
        if (_enabled) ...[
          SizedBox(height: r.s(10)),
          // режим
          Container(
            padding: EdgeInsets.all(r.s(3)),
            decoration: BoxDecoration(
                color: _Zal.canvas, borderRadius: BorderRadius.circular(r.s(11)),
                border: Border.all(color: _Zal.line)),
            child: Row(children: [
              _modeTab(r, TargetPlanMode.custom, 'СВОЙ ТЕМП'),
              _modeTab(r, TargetPlanMode.deadline, 'ОТ ДЕДЛАЙНА'),
            ]),
          ),
          if (widget.showStartValue) ...[
            SizedBox(height: r.s(12)),
            Text('ТЕКУЩИЙ РЕЗУЛЬТАТ (ТОЧКА А)', style: _label(r)),
            SizedBox(height: r.s(6)),
            _numField(r, _startCtrl, widget.unit, hint: '80'),
          ],
          SizedBox(height: r.s(12)),
          if (_mode == TargetPlanMode.custom) ...[
            Text('ТЕМП', style: _label(r)),
            SizedBox(height: r.s(6)),
            Row(children: [
              Expanded(child: _numField(r, _paceCtrl, widget.unit, hint: '2')),
              SizedBox(width: r.s(8)),
              _periodTab(r, TargetPlanPeriod.week, 'нед'),
              SizedBox(width: r.s(5)),
              _periodTab(r, TargetPlanPeriod.month, 'мес'),
            ]),
          ] else ...[
            Text('ДЕДЛАЙН', style: _label(r)),
            SizedBox(height: r.s(6)),
            GestureDetector(
              onTap: _pickDeadline,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: r.s(12), vertical: r.s(12)),
                decoration: BoxDecoration(
                    color: _Zal.canvas, borderRadius: BorderRadius.circular(r.s(12)),
                    border: Border.all(color: _Zal.line)),
                child: Row(children: [
                  Icon(Icons.calendar_today_rounded, size: r.s(15), color: _Zal.muted),
                  SizedBox(width: r.s(9)),
                  Text(_deadline != null ? _fmtDate(_deadline!) : 'Выбрать дату',
                      style: GoogleFonts.inter(
                          color: _deadline != null ? _Zal.ink : _Zal.muted,
                          fontSize: r.fs(13), fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: r.s(18)),
                ]),
              ),
            ),
            if (pace > 0) ...[
              SizedBox(height: r.s(10)),
              Text('Нужный темп: $sign${FitnessPlan.f(pace)} ${widget.unit} ${_period.label}',
                  style: GoogleFonts.inter(
                      color: _Zal.lime, fontSize: r.fs(13), fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ],
          SizedBox(height: r.s(12)),
          // guardrail-вердикт
          Row(children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: r.s(9), vertical: r.s(6)),
              decoration: BoxDecoration(
                  color: gColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(r.s(9)),
                  border: Border.all(color: gColor.withOpacity(0.25))),
              child: Text(g.label.toUpperCase(),
                  style: GoogleFonts.inter(
                      color: gColor, fontSize: r.fs(8),
                      fontWeight: FontWeight.w900, letterSpacing: 0.8)),
            ),
            SizedBox(width: r.s(9)),
            Expanded(child: Text(g.hint, style: _body(r, size: 10))),
          ]),
          if (finish != null && rem > 0) ...[
            SizedBox(height: r.s(10)),
            Row(children: [
              Icon(Icons.flag_rounded, color: target_accent(r), size: r.s(14)),
              SizedBox(width: r.s(6)),
              Expanded(
                child: Text(
                    'Финиш: ${_fmtDate(finish)} · ${(finishDays! / 7).ceil()} ${_weeksWord((finishDays / 7).ceil())}',
                    style: GoogleFonts.inter(
                        color: _Zal.ink, fontSize: r.fs(12), fontWeight: FontWeight.w700)),
              ),
            ]),
          ],
          if (_enabled && _target > 0 && _start > 0 && !(_ascending ? _target > _start : _target < _start))
            Padding(
              padding: EdgeInsets.only(top: r.s(8)),
              child: Text(
                  _ascending ? 'Цель должна быть выше текущего результата' : 'Цель должна быть ниже текущего результата',
                  style: _body(r, color: _Zal.rose, size: 10.5)),
            ),
          if (_enabled && _start <= 0)
            Padding(
              padding: EdgeInsets.only(top: r.s(8)),
              child: Text('Укажи текущий результат — точку А маршрута',
                  style: _body(r, color: _Zal.peach, size: 10.5)),
            ),
        ],
      ]),
    );
  }

  Color target_accent(_R r) => _Zal.limeDark;

  Widget _modeTab(_R r, TargetPlanMode m, String label) {
    final sel = _mode == m;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _mode = m);
          _emit();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(vertical: r.s(9)),
          decoration: BoxDecoration(
              color: sel ? _Zal.lime : Colors.transparent,
              borderRadius: BorderRadius.circular(r.s(9))),
          alignment: Alignment.center,
          child: Text(label,
              style: GoogleFonts.inter(
                  color: sel ? _Zal.forest : _Zal.muted,
                  fontSize: r.fs(9.5), fontWeight: FontWeight.w900, letterSpacing: 0.6)),
        ),
      ),
    );
  }

  Widget _periodTab(_R r, TargetPlanPeriod p, String label) {
    final sel = _period == p;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _period = p);
        _emit();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: r.s(13), vertical: r.s(14)),
        decoration: BoxDecoration(
            color: sel ? _Zal.lime : _Zal.canvas,
            borderRadius: BorderRadius.circular(r.s(11)),
            border: Border.all(color: sel ? _Zal.lime : _Zal.line)),
        child: Text(label,
            style: GoogleFonts.inter(
                color: sel ? _Zal.forest : _Zal.muted,
                fontSize: r.fs(11), fontWeight: FontWeight.w900)),
      ),
    );
  }

  Widget _numField(_R r, TextEditingController c, String suffix, {String hint = '0'}) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      cursorColor: _Zal.limeDark,
      style: GoogleFonts.manrope(
          color: _Zal.ink, fontSize: r.fs(20), fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()]),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(color: _Zal.subtle, fontSize: r.fs(20), fontWeight: FontWeight.w800),
        suffixText: suffix,
        suffixStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: r.fs(11), fontWeight: FontWeight.w600),
        filled: true, fillColor: _Zal.canvas,
        contentPadding: EdgeInsets.symmetric(horizontal: r.s(12), vertical: r.s(12)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(r.s(12)), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r.s(12)), borderSide: const BorderSide(color: _Zal.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(r.s(12)), borderSide: const BorderSide(color: _Zal.lime, width: 1.4)),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 9. ЛИСТ ПЛАНА (создание / редактирование / удаление)
// ══════════════════════════════════════════════════════════════
void showTargetPlanSheet(BuildContext context, FitnessProvider provider, FitnessTarget target) {
  PlanConfig config = PlanConfig(
    enabled: target.hasPlan,
    isValid: target.hasPlan,
    mode: target.planMode ?? TargetPlanMode.custom,
    period: target.planPeriod,
    pace: target.planPace ?? 0,
    startValue: target.currentValue,
    deadline: target.deadline,
  );
  final messenger = ScaffoldMessenger.of(context);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final r = _R(ctx);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: EdgeInsets.fromLTRB(r.s(20), r.s(12), r.s(20), r.s(24)),
          decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(28))),
              border: Border.all(color: _Zal.line)),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: r.s(37), height: 4,
                    decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(99)))),
                SizedBox(height: r.s(20)),
                Text('ПЛАН ДОСТИЖЕНИЯ', style: _label(r, color: _Zal.limeDark)),
                SizedBox(height: r.s(4)),
                Text(target.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _title(r, size: 20)),
                SizedBox(height: r.s(4)),
                Text('Сейчас ${FitnessPlan.f(target.currentValue)} → цель ${FitnessPlan.f(target.targetValue)} ${target.unit}',
                    style: _body(r, size: 11)),
                SizedBox(height: r.s(16)),
                PlanPaceSelector(
                  type: target.type,
                  unit: target.unit,
                  targetController: TextEditingController(text: FitnessPlan.f(target.targetValue)),
                  parentDeadline: target.deadline,
                  profile: provider.profile,
                  currentValue: target.currentValue,
                  initialStartValue: target.currentValue,
                  initial: config,
                  onChanged: (c) => config = c,
                ),
                SizedBox(height: r.s(18)),
                SizedBox(
                  width: double.infinity, height: r.s(52),
                  child: FilledButton(
                    onPressed: () async {
                      if (!config.enabled) {
                        Navigator.pop(ctx);
                        return;
                      }
                      if (!config.isValid) {
                        _snack(ctx, 'Проверь настройки темпа', _Zal.rose);
                        return;
                      }
                      HapticFeedback.mediumImpact();
                      await provider.setTargetPlan(target.id,
                          pace: config.pace, period: config.period,
                          mode: config.mode, deadline: config.deadline);
                      if (ctx.mounted) Navigator.pop(ctx);
                      messenger.showSnackBar(SnackBar(
                        content: Text('План сохранён',
                            style: GoogleFonts.inter(color: _Zal.ink, fontWeight: FontWeight.w700)),
                        backgroundColor: _Zal.forest2,
                        behavior: SnackBarBehavior.floating,
                        margin: const EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ));
                    },
                    style: FilledButton.styleFrom(
                        backgroundColor: _Zal.lime, foregroundColor: _Zal.forest, elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r.s(15)))),
                    child: Text('СОХРАНИТЬ ПЛАН',
                        style: GoogleFonts.inter(fontSize: r.fs(11), fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                ),
                if (target.hasPlan) ...[
                  SizedBox(height: r.s(10)),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        final oldExtra = Map<String, dynamic>.from(target.extra);
                        final id = target.id;
                        await provider.removeTargetPlan(id);
                        if (ctx.mounted) Navigator.pop(ctx);
                        messenger.showSnackBar(SnackBar(
                          content: Text('План удалён',
                              style: GoogleFonts.inter(color: _Zal.ink, fontWeight: FontWeight.w700)),
                          backgroundColor: _Zal.forest2,
                          behavior: SnackBarBehavior.floating,
                          margin: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          action: SnackBarAction(
                            label: 'ВЕРНУТЬ',
                            textColor: _Zal.lime,
                            onPressed: () {
                              final t = provider.targets.firstWhere((x) => x.id == id);
                              provider.updateTarget(t.copyWith(extra: oldExtra));
                            },
                          ),
                        ));
                      },
                      child: Text('Убрать план',
                          style: GoogleFonts.inter(color: _Zal.rose, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );
    },
  );
}

// ══════════════════════════════════════════════════════════════
// 10. ЛИСТ REPLAN
// ══════════════════════════════════════════════════════════════
void showTargetReplanSheet(BuildContext context, FitnessProvider provider, FitnessTarget target) {
  final options = provider.getPlanReplanOptions(target.id);
  final icons = {'push': Icons.bolt_rounded, 'shift': Icons.event_rounded, 'relax': Icons.spa_rounded};
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final r = _R(ctx);
      return Container(
        padding: EdgeInsets.fromLTRB(r.s(20), r.s(12), r.s(20), r.s(24)),
        decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(28))),
            border: Border.all(color: _Zal.line)),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: r.s(37), height: 4,
                decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(99)))),
            SizedBox(height: r.s(20)),
            Text('ПЕРЕСМОТР ПЛАНА', style: _label(r, color: _Zal.peach)),
            SizedBox(height: r.s(4)),
            Text('Как двигаемся дальше?', style: _title(r, size: 20)),
            SizedBox(height: r.s(4)),
            Text('Старый план сохранится в историю цели', style: _body(r, size: 11)),
            SizedBox(height: r.s(16)),
            for (final o in options) ...[
              GestureDetector(
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  await provider.applyReplan(target.id, o);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _snack(context, 'План пересмотрен: ${o.title}', _Zal.lime);
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: r.s(9)),
                  padding: EdgeInsets.all(r.s(14)),
                  decoration: BoxDecoration(
                      color: _Zal.paper, borderRadius: BorderRadius.circular(r.s(15)),
                      border: Border.all(color: _Zal.line)),
                  child: Row(children: [
                    Container(
                      width: r.s(40), height: r.s(40),
                      decoration: BoxDecoration(
                          color: _toneColor(o.tone).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(r.s(12))),
                      child: Icon(icons[o.id] ?? Icons.tune_rounded,
                          color: _toneColor(o.tone), size: r.s(19)),
                    ),
                    SizedBox(width: r.s(12)),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(o.title, style: GoogleFonts.inter(
                          color: _Zal.ink, fontSize: r.fs(14), fontWeight: FontWeight.w800)),
                      SizedBox(height: r.s(2)),
                      Text(o.subtitle, style: _body(r, size: 11)),
                    ])),
                    Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: r.s(20)),
                  ]),
                ),
              ),
            ],
            SizedBox(height: r.s(4)),
            SizedBox(
              width: double.infinity, height: r.s(46),
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                    foregroundColor: _Zal.muted,
                    side: const BorderSide(color: _Zal.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r.s(13)))),
                child: Text('Оставить как есть — поднажму',
                    style: GoogleFonts.inter(fontSize: r.fs(12), fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      );
    },
  );
}

// ══════════════════════════════════════════════════════════════
// 11. ПОДСКАЗКА НА ТРЕНИРОВКЕ (п.9, обратная связь)
// ══════════════════════════════════════════════════════════════
class WorkoutPlanHint extends StatelessWidget {
  final String exerciseId;
  const WorkoutPlanHint({super.key, required this.exerciseId});
  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final hint = context.watch<FitnessProvider>().getWorkoutPlanHint(exerciseId);
    if (hint == null) return const SizedBox.shrink();
    return Container(
      margin: EdgeInsets.only(bottom: r.s(10)),
      padding: EdgeInsets.symmetric(horizontal: r.s(13), vertical: r.s(11)),
      decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(r.s(13)),
          border: Border.all(color: _Zal.lime.withOpacity(0.28))),
      child: Row(children: [
        Icon(Icons.flag_rounded, color: _Zal.lime, size: r.s(16)),
        SizedBox(width: r.s(9)),
        Expanded(child: Text(hint,
            style: GoogleFonts.inter(
                color: _Zal.ink, fontSize: r.fs(12), fontWeight: FontWeight.w700, height: 1.3))),
      ]),
    );
  }
}
// features/day_feed/ui/widgets/templates_sheet.dart
//
// Шит управления шаблонами дней: список, применение к выбранной дате,
// удаление, переход к редактору и к шиту применения графика к неделе.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/day_feed_models.dart';
import '../../models/day_template.dart';
import '../../providers/day_feed_provider.dart';
import 'apply_schedule_sheet.dart';
import 'template_editor_sheet.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
  static const rose = Color(0xFFFF8F9B);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
}

Future<void> showTemplatesSheet(
    BuildContext context,
    DayFeedProvider feed,
    ) async {
  HapticFeedback.selectionClick();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          final templates = feed.templates;

          return Container(
            height: MediaQuery.sizeOf(ctx).height * 0.82,
            decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
            child: SafeArea(
              top: false,
              child: Column(children: [
                Container(
                    width: 38, height: 4,
                    decoration: BoxDecoration(
                        color: _Zal.line,
                        borderRadius: BorderRadius.circular(5))),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Шаблоны дней',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          Text(
                              '${templates.length} · применится к ${_dateLabel(feed.selectedDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 10)),
                        ]),
                  ),
                  Material(
                    color: _Zal.peach.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.pop(ctx);
                        showApplyScheduleSheet(context, feed);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.calendar_month_rounded,
                              size: 14, color: _Zal.peach),
                          const SizedBox(width: 5),
                          Text('График',
                              style: GoogleFonts.inter(
                                  color: _Zal.peach,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Material(
                    color: _Zal.sage,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.pop(ctx);
                        showTemplateEditor(context, feed);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.add_rounded,
                              size: 14, color: Color(0xFF10160D)),
                          const SizedBox(width: 5),
                          Text('Создать',
                              style: GoogleFonts.inter(
                                  color: const Color(0xFF10160D),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                Expanded(
                  child: templates.isEmpty
                      ? _emptyState()
                      : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: templates.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final tpl = templates[i];
                      return _TemplateCard(
                        template: tpl,
                        onApply: () async {
                          HapticFeedback.lightImpact();
                          await feed.applyTemplate(
                              tpl, feed.selectedDate);
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              content: Row(children: [
                                const Icon(Icons.check_circle_rounded,
                                    color: _Zal.sage, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                      'Шаблон «${tpl.name}» применён к ${_dateLabel(feed.selectedDate)}',
                                      style: GoogleFonts.inter(
                                          color: _Zal.ink,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ]),
                              backgroundColor: _Zal.paper,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12)),
                            ));
                        },
                        onEdit: () {
                          Navigator.pop(ctx);
                          showTemplateEditor(context, feed,
                              template: tpl);
                        },
                        onDelete: () async {
                          final confirmed =
                          await _confirmDelete(ctx, tpl.name);
                          if (confirmed != true) return;
                          HapticFeedback.mediumImpact();
                          await feed.deleteTemplate(tpl.id);
                          setSheet(() {});
                        },
                      );
                    },
                  ),
                ),
              ]),
            ),
          );
        },
      );
    },
  );
}

class _TemplateCard extends StatelessWidget {
  final DayTemplate template;
  final VoidCallback onApply;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TemplateCard({
    required this.template,
    required this.onApply,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final accent = template.accentColor;
    final segCount = template.segments.length;
    final wakeStr = template.wakePlannedMin != null
        ? formatDayMinutes(template.wakePlannedMin!)
        : '—';
    final sleepStr = template.sleepPlannedMin != null
        ? '${formatDayMinutes(template.sleepPlannedMin! % 1440)}${template.sleepPlannedMin! >= 1440 ? '⁺¹' : ''}'
        : '—';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: accent.withOpacity(0.22)),
              ),
              child: Text(template.emoji,
                  style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(template.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Row(children: [
                      _tag(template.isWorkday ? 'РАБОЧИЙ' : 'ВЫХОДНОЙ',
                          template.isWorkday ? _Zal.peach : _Zal.sage),
                      const SizedBox(width: 5),
                      _tag('$segCount сегм.', accent),
                    ]),
                  ]),
            ),
            PopupMenuButton<String>(
              color: _Zal.paper,
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: _Zal.line)),
              icon: const Icon(Icons.more_vert_rounded,
                  size: 18, color: _Zal.muted),
              onSelected: (v) {
                if (v == 'edit') {
                  onEdit();
                } else if (v == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'edit',
                  height: 38,
                  child: Row(children: [
                    const Icon(Icons.edit_outlined,
                        size: 15, color: _Zal.ink),
                    const SizedBox(width: 9),
                    Text('Редактировать',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  height: 38,
                  child: Row(children: [
                    const Icon(Icons.delete_outline_rounded,
                        size: 15, color: _Zal.rose),
                    const SizedBox(width: 9),
                    Text('Удалить',
                        style: GoogleFonts.inter(
                            color: _Zal.rose,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
                color: _Zal.canvas.withOpacity(0.55),
                borderRadius: BorderRadius.circular(11)),
            child: Row(children: [
              _meta('ПОДЪЁМ', wakeStr, _Zal.yellow),
              const SizedBox(width: 16),
              _meta('ОТБОЙ', sleepStr, _Zal.blue),
              const SizedBox(width: 16),
              _meta('СОН',
                  '${(template.sleepGoalMin / 60).toStringAsFixed(1)} ч',
                  _Zal.sage),
              const Spacer(),
            ]),
          ),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity, height: 42,
            child: Material(
              color: accent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onApply,
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.download_rounded,
                          size: 16, color: _textOn(accent)),
                      const SizedBox(width: 7),
                      Text('ПРИМЕНИТЬ К ДНЮ',
                          style: GoogleFonts.inter(
                              color: _textOn(accent),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .6)),
                    ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.14),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(text,
        style: GoogleFonts.inter(
            color: color,
            fontSize: 7.5,
            fontWeight: FontWeight.w900,
            letterSpacing: .6)),
  );

  Widget _meta(String label, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label,
          style: GoogleFonts.inter(
              color: color,
              fontSize: 7,
              fontWeight: FontWeight.w800,
              letterSpacing: .8)),
      const SizedBox(height: 2),
      Text(value,
          style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1)),
    ],
  );

  Color _textOn(Color c) =>
      c.computeLuminance() > 0.55 ? const Color(0xFF10160D) : Colors.white;
}

Widget _emptyState() => Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 18),
  decoration: BoxDecoration(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _Zal.line)),
  child: Column(children: [
    Container(
      width: 60, height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: _Zal.sage.withOpacity(0.12), shape: BoxShape.circle),
      child: const Icon(Icons.view_module_rounded,
          color: _Zal.sage, size: 28),
    ),
    const SizedBox(height: 14),
    Text('Пока нет шаблонов',
        style: GoogleFonts.manrope(
            color: _Zal.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800)),
    const SizedBox(height: 5),
    Text(
        'Создай «Рабочий день» и «Выходной»,\nчтобы заполнять неделю за пару тапов.',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
            color: _Zal.muted, fontSize: 11, height: 1.4)),
  ]),
);

Future<bool?> _confirmDelete(BuildContext context, String name) =>
    showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Удалить шаблон?',
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -.4)),
        content: Text('«$name» будет удалён без возможности восстановления.',
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: 12.5, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text('Отмена',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text('Удалить',
                style: GoogleFonts.inter(
                    color: _Zal.rose,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

const _monthsGen = [
  'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
  'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'
];

String _dateLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  final diff = target.difference(today).inDays;
  if (diff == 0) return 'сегодня';
  if (diff == 1) return 'завтра';
  if (diff == -1) return 'вчера';
  return '${d.day} ${_monthsGen[d.month - 1]}';
}
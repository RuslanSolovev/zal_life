// features/fitness/database/ui/screens/wellbeing_screen.dart
//
// ZAL LIFE — WELLBEING / DAY FEED EDITORIAL
// Полная замена экрана. Логика FitnessProvider и все сценарии сохранены.
// Визуальный язык: светлый Day Feed, свободная композиция, forest + sage,
// минимум вложенных карточек, акцентные цвета только для показателей.

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';

class _WellbeingStyle {
  static const canvas = Color(0xFFF5F5F0);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const forest = Color(0xFF24382B);
  static const forestSoft = Color(0xFFE8F0E8);
  static const sage = Color(0xFF5C9975);
  static const sageLight = Color(0xFFDCEADF);
  static const muted = Color(0xFF858D84);
  static const line = Color(0xFFE5E8E0);
  static const peach = Color(0xFFC98255);
  static const peachSoft = Color(0xFFF7EDE5);
  static const blue = Color(0xFF6689B7);
  static const blueSoft = Color(0xFFEAF0F8);
  static const rose = Color(0xFFC76F78);
  static const roseSoft = Color(0xFFF8EAEB);
  static const lime = Color(0xFFD8F29A);
  static const gold = Color(0xFFB18A43);
}

class WellbeingScreen extends StatefulWidget {
  final bool isDark;

  const WellbeingScreen({
    super.key,
    this.isDark = false,
  });

  @override
  State<WellbeingScreen> createState() => _WellbeingScreenState();
}

class _WellbeingScreenState extends State<WellbeingScreen> {
  int _energy = 7;
  int _sleep = 7;
  int _motivation = 7;
  String? _notes;
  final List<String> _painAreas = [];
  bool _isSubmitting = false;
  bool _showStats = false;

  final List<String> _moodLabels = const [
    'Ужасно',
    'Плохо',
    'Средне',
    'Нормально',
    'Хорошо',
    'Отлично',
    'Замечательно',
    'Супер',
    'Великолепно',
    'Невероятно',
  ];

  final List<String> _quotes = const [
    'Каждый день — шанс стать лучше',
    'Ты сильнее, чем думаешь',
    'Продолжай в том же духе',
    'Маленькие шаги — большие результаты',
    'Забота о себе — это сила',
    'После дождя выходит солнце',
    'Твой потенциал безграничен',
    'Слушай своё тело',
    'Ты стал сильнее, чем вчера',
    'Ты — герой своей истории',
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final todayWellbeing = provider.getTodayWellbeing();
    final notes = provider.wellbeingNotes;

    return Scaffold(
      backgroundColor: _WellbeingStyle.canvas,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 42),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildGreeting(todayWellbeing),
                  const SizedBox(height: 25),
                  if (todayWellbeing != null) ...[
                    _buildTodayCard(todayWellbeing),
                    const SizedBox(height: 30),
                  ],
                  _buildForm(provider, todayWellbeing != null),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 34),
                    _buildStatsSection(provider),
                    const SizedBox(height: 30),
                    _buildHistorySection(notes, provider),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          _roundButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _eyebrow('WELLBEING'),
                const SizedBox(height: 3),
                Text(
                  'Самочувствие',
                  style: GoogleFonts.manrope(
                    color: _WellbeingStyle.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.75,
                  ),
                ),
              ],
            ),
          ),
          _roundButton(
            icon: Icons.info_outline_rounded,
            onTap: () => _showInfoDialog(context),
            iconColor: _WellbeingStyle.sage,
          ),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = _WellbeingStyle.forest,
  }) {
    return Material(
      color: _WellbeingStyle.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _WellbeingStyle.line),
          ),
          child: Icon(icon, size: 19, color: iconColor),
        ),
      ),
    );
  }

  Widget _eyebrow(String text, {Color color = _WellbeingStyle.sage}) {
    return Row(
      children: [
        Container(
          width: 13,
          height: 2,
          margin: const EdgeInsets.only(right: 7),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Text(
          text,
          style: GoogleFonts.inter(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.55,
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting(WellbeingNote? todayWellbeing) {
    final hour = DateTime.now().hour;
    final greeting = hour < 6
        ? 'Доброй ночи'
        : hour < 12
        ? 'Доброе утро'
        : hour < 18
        ? 'Добрый день'
        : 'Добрый вечер';
    final quote = _quotes[DateTime.now().day % _quotes.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: GoogleFonts.manrope(
            color: _WellbeingStyle.ink,
            fontSize: 31,
            height: 1.05,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.35,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            if (todayWellbeing != null) ...[
              const Icon(Icons.check_circle_rounded,
                  color: _WellbeingStyle.sage, size: 15),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                todayWellbeing != null ? 'Сегодня уже есть запись' : quote,
                style: GoogleFonts.inter(
                  color: todayWellbeing != null
                      ? _WellbeingStyle.sage
                      : _WellbeingStyle.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  fontStyle: todayWellbeing == null
                      ? FontStyle.italic
                      : FontStyle.normal,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTodayCard(WellbeingNote note) {
    return Container(
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 19),
      decoration: BoxDecoration(
        color: _WellbeingStyle.forest,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _eyebrow('СЕГОДНЯ', color: _WellbeingStyle.lime),
              const Spacer(),
              const Icon(Icons.check_circle_rounded,
                  size: 14, color: _WellbeingStyle.lime),
              const SizedBox(width: 6),
              Text(
                _formatDate(note.date),
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(.64),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _buildTodayMetric('Энергия', note.energyLevel,
                  _WellbeingStyle.peach),
              _buildTodayMetric('Сон', note.sleepQuality,
                  const Color(0xFF9BBBE3)),
              _buildTodayMetric('Мотивация', note.motivationLevel,
                  _WellbeingStyle.lime),
            ],
          ),
          if (note.painAreas.isNotEmpty &&
              !note.painAreas.contains('Нет болей')) ...[
            const SizedBox(height: 17),
            Container(height: 1, color: Colors.white.withOpacity(.13)),
            const SizedBox(height: 13),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: note.painAreas.map(_buildPainChip).toList(),
            ),
          ],
          if (note.notes != null && note.notes!.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              '«${note.notes!}»',
              style: GoogleFonts.inter(
                color: Colors.white.withOpacity(.68),
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTodayMetric(String label, int value, Color accent) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              color: Colors.white.withOpacity(.62),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$value',
                style: GoogleFonts.manrope(
                  color: accent,
                  fontSize: 31,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 3),
              Text(
                '/10',
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(.48),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPainChip(String area) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _WellbeingStyle.rose.withOpacity(.45)),
      ),
      child: Text(
        area,
        style: GoogleFonts.inter(
          color: const Color(0xFFFFB8BE),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildForm(FitnessProvider provider, bool hasToday) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow(hasToday ? 'ЕЖЕДНЕВНЫЙ ЧЕК-ИН' : 'НОВАЯ ЗАПИСЬ'),
                  const SizedBox(height: 6),
                  Text(
                    hasToday ? 'Обновим состояние?' : 'Как ты сегодня?',
                    style: GoogleFonts.manrope(
                      color: _WellbeingStyle.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.85,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _WellbeingStyle.forestSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '1—10',
                style: GoogleFonts.inter(
                  color: _WellbeingStyle.forest,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSlider(
          'Энергия',
          'Насколько ты бодр и активен',
          _energy,
              (v) => setState(() => _energy = v),
          _WellbeingStyle.peach,
          _WellbeingStyle.peachSoft,
          Icons.bolt_rounded,
        ),
        const SizedBox(height: 18),
        _buildSlider(
          'Сон',
          'Насколько хорошо удалось отдохнуть',
          _sleep,
              (v) => setState(() => _sleep = v),
          _WellbeingStyle.blue,
          _WellbeingStyle.blueSoft,
          Icons.nightlight_round,
        ),
        const SizedBox(height: 18),
        _buildSlider(
          'Мотивация',
          'Есть ли желание действовать и тренироваться',
          _motivation,
              (v) => setState(() => _motivation = v),
          _WellbeingStyle.sage,
          _WellbeingStyle.forestSoft,
          Icons.trending_up_rounded,
        ),
        const SizedBox(height: 27),
        _buildPainSelector(),
        const SizedBox(height: 25),
        _buildNotesField(),
        const SizedBox(height: 22),
        _buildSubmitButton(provider, hasToday),
      ],
    );
  }

  Widget _buildSlider(
      String label,
      String subtitle,
      int value,
      ValueChanged<int> onChanged,
      Color accent,
      Color tint,
      IconData icon,
      ) {
    final mood = _moodLabels[value.clamp(1, 10) - 1];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 19),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.manrope(
                      color: _WellbeingStyle.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      color: _WellbeingStyle.muted,
                      fontSize: 10.5,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$value',
                  style: GoogleFonts.manrope(
                    color: accent,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  mood.toLowerCase(),
                  style: GoogleFonts.inter(
                    color: _WellbeingStyle.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 7),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 5,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 8,
              elevation: 1,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 17),
            overlayColor: accent.withOpacity(.12),
            thumbColor: _WellbeingStyle.white,
            activeTrackColor: accent,
            inactiveTrackColor: _WellbeingStyle.line,
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: value.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$value',
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v.toInt());
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPainSelector() {
    const options = [
      'Спина',
      'Плечи',
      'Колени',
      'Шея',
      'Голова',
      'Ноги',
      'Руки',
      'Нет болей',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _eyebrow('БОЛЕВЫЕ ТОЧКИ', color: _WellbeingStyle.rose),
            const Spacer(),
            if (_painAreas.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() => _painAreas.clear()),
                child: Text(
                  'Сбросить',
                  style: GoogleFonts.inter(
                    color: _WellbeingStyle.rose,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          'Отметь зоны, которые сегодня беспокоят',
          style: GoogleFonts.inter(
            color: _WellbeingStyle.muted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 13),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((area) {
            final selected = _painAreas.contains(area);
            final noPain = area == 'Нет болей';
            final accent = noPain ? _WellbeingStyle.sage : _WellbeingStyle.rose;
            final tint =
            noPain ? _WellbeingStyle.forestSoft : _WellbeingStyle.roseSoft;

            return Material(
              color: selected ? tint : _WellbeingStyle.white,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (selected) {
                      _painAreas.remove(area);
                    } else if (noPain) {
                      _painAreas
                        ..clear()
                        ..add(area);
                    } else {
                      _painAreas
                        ..remove('Нет болей')
                        ..add(area);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected ? accent.withOpacity(.45) : _WellbeingStyle.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected) ...[
                        Icon(Icons.check_rounded, size: 13, color: accent),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        area,
                        style: GoogleFonts.inter(
                          color: selected ? accent : _WellbeingStyle.ink,
                          fontSize: 11,
                          fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNotesField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _eyebrow('ЗАМЕТКИ'),
        const SizedBox(height: 7),
        Text(
          'Что ещё важно зафиксировать?',
          style: GoogleFonts.inter(
            color: _WellbeingStyle.muted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          maxLines: 3,
          style: GoogleFonts.inter(
            color: _WellbeingStyle.ink,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
          cursorColor: _WellbeingStyle.sage,
          decoration: InputDecoration(
            hintText: 'Например: чувствую усталость после вчерашней тренировки…',
            hintStyle: GoogleFonts.inter(
              color: _WellbeingStyle.muted.withOpacity(.8),
              fontSize: 12,
            ),
            filled: true,
            fillColor: _WellbeingStyle.white,
            contentPadding: const EdgeInsets.all(15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _WellbeingStyle.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _WellbeingStyle.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
              const BorderSide(color: _WellbeingStyle.sage, width: 1.3),
            ),
          ),
          onChanged: (v) => _notes = v.isEmpty ? null : v,
        ),
      ],
    );
  }

  Widget _buildSubmitButton(FitnessProvider provider, bool hasToday) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSubmitting
            ? null
            : () async {
          HapticFeedback.mediumImpact();
          setState(() => _isSubmitting = true);
          try {
            await provider.addWellbeingNote(
              energyLevel: _energy,
              sleepQuality: _sleep,
              motivationLevel: _motivation,
              painAreas: _painAreas,
              notes: _notes,
            );
            if (!mounted) return;
            _showSnack(
              hasToday
                  ? 'Самочувствие обновлено'
                  : 'Самочувствие записано',
              success: true,
            );
            setState(() {
              _notes = null;
              _painAreas.clear();
              _energy = 7;
              _sleep = 7;
              _motivation = 7;
            });
          } catch (e) {
            if (!mounted) return;
            _showSnack('Ошибка: $e');
          } finally {
            if (mounted) setState(() => _isSubmitting = false);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _WellbeingStyle.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _WellbeingStyle.line,
          disabledForegroundColor: _WellbeingStyle.muted,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              hasToday ? 'Обновить запись' : 'Сохранить самочувствие',
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 9),
            const Icon(Icons.arrow_forward_rounded, size: 17),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(FitnessProvider provider) {
    final stats = provider.getWellbeingStats();
    final total = stats['total']?.toInt() ?? 0;
    final avgEnergy = stats['avgEnergy'] ?? 0;
    final avgSleep = stats['avgSleep'] ?? 0;
    final avgMotivation = stats['avgMotivation'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('ТВОЯ ДИНАМИКА'),
                  const SizedBox(height: 6),
                  Text(
                    'Средние показатели',
                    style: GoogleFonts.manrope(
                      color: _WellbeingStyle.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.7,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$total записей',
              style: GoogleFonts.inter(
                color: _WellbeingStyle.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Material(
          color: _WellbeingStyle.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _showStats = !_showStats),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _WellbeingStyle.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _WellbeingStyle.forestSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.insights_rounded,
                      color: _WellbeingStyle.sage,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      _showStats ? 'Скрыть подробности' : 'Показать средние значения',
                      style: GoogleFonts.manrope(
                        color: _WellbeingStyle.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _showStats ? .5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _WellbeingStyle.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 230),
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 19),
              decoration: BoxDecoration(
                color: _WellbeingStyle.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _WellbeingStyle.line),
              ),
              child: Row(
                children: [
                  _buildAvgStat('Энергия', avgEnergy, _WellbeingStyle.peach),
                  _verticalDivider(),
                  _buildAvgStat('Сон', avgSleep, _WellbeingStyle.blue),
                  _verticalDivider(),
                  _buildAvgStat(
                      'Мотивация', avgMotivation, _WellbeingStyle.sage),
                ],
              ),
            ),
          ),
          crossFadeState: _showStats
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
        ),
      ],
    );
  }

  Widget _verticalDivider() => Container(
    width: 1,
    height: 42,
    color: _WellbeingStyle.line,
  );

  Widget _buildAvgStat(String label, double value, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value.toStringAsFixed(1),
            style: GoogleFonts.manrope(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              color: _WellbeingStyle.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
      List<WellbeingNote> notes, FitnessProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('АРХИВ ЗАПИСЕЙ'),
                  const SizedBox(height: 6),
                  Text(
                    'История',
                    style: GoogleFonts.manrope(
                      color: _WellbeingStyle.ink,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.8,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${notes.length} всего',
              style: GoogleFonts.inter(
                color: _WellbeingStyle.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        ...notes.take(10).map((note) => _buildHistoryRow(note, provider)),
      ],
    );
  }

  Widget _buildHistoryRow(WellbeingNote note, FitnessProvider provider) {
    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) async {
        HapticFeedback.mediumImpact();
        await provider.deleteWellbeingNote(note.id);
        if (!mounted) return;
        _showSnack('Запись удалена');
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: _WellbeingStyle.roseSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(
          Icons.delete_outline_rounded,
          color: _WellbeingStyle.rose,
          size: 21,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
        decoration: BoxDecoration(
          color: _WellbeingStyle.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _WellbeingStyle.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _formatDate(note.date),
                    style: GoogleFonts.manrope(
                      color: _WellbeingStyle.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _buildMiniMetric(note.energyLevel, _WellbeingStyle.peach,
                    _WellbeingStyle.peachSoft),
                const SizedBox(width: 5),
                _buildMiniMetric(note.sleepQuality, _WellbeingStyle.blue,
                    _WellbeingStyle.blueSoft),
                const SizedBox(width: 5),
                _buildMiniMetric(note.motivationLevel, _WellbeingStyle.sage,
                    _WellbeingStyle.forestSoft),
              ],
            ),
            if (note.painAreas.isNotEmpty &&
                !note.painAreas.contains('Нет болей')) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.circle, size: 6, color: _WellbeingStyle.rose),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      note.painAreas.join(' · '),
                      style: GoogleFonts.inter(
                        color: _WellbeingStyle.rose,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (note.notes != null && note.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                note.notes!,
                style: GoogleFonts.inter(
                  color: _WellbeingStyle.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMetric(int value, Color accent, Color tint) {
    return Container(
      constraints: const BoxConstraints(minWidth: 27),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$value',
        textAlign: TextAlign.center,
        style: GoogleFonts.manrope(
          color: accent,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 25),
        decoration: const BoxDecoration(
          color: _WellbeingStyle.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4D9D0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _eyebrow('WELLBEING GUIDE'),
              const SizedBox(height: 7),
              Text(
                'Как это работает',
                style: GoogleFonts.manrope(
                  color: _WellbeingStyle.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.8,
                ),
              ),
              const SizedBox(height: 20),
              _buildInfoRow('Энергия', 'Уровень бодрости и активности',
                  _WellbeingStyle.peach),
              _buildInfoRow('Сон', 'Качество и продолжительность сна',
                  _WellbeingStyle.blue),
              _buildInfoRow('Мотивация', 'Желание тренироваться',
                  _WellbeingStyle.sage),
              _buildInfoRow('Болевые точки', 'Отметь зоны дискомфорта',
                  _WellbeingStyle.rose),
              _buildInfoRow('Заметки', 'Детали и личные наблюдения',
                  _WellbeingStyle.gold),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: _WellbeingStyle.forestSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Записывай самочувствие регулярно: так будет проще замечать изменения и понимать, как нагрузка влияет на состояние.',
                  style: GoogleFonts.inter(
                    color: _WellbeingStyle.forest,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _WellbeingStyle.forest,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Понятно',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String description, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.manrope(
                    color: _WellbeingStyle.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: GoogleFonts.inter(
                    color: _WellbeingStyle.muted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String text, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (success) ...[
              const Icon(Icons.check_rounded, color: Colors.white, size: 16),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
        success ? _WellbeingStyle.forest : _WellbeingStyle.rose,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatDate(DateTime date) {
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
    final now = DateTime.now();
    final isToday = date.day == now.day &&
        date.month == now.month &&
        date.year == now.year;
    if (isToday) return 'Сегодня';

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = date.day == yesterday.day &&
        date.month == yesterday.month &&
        date.year == yesterday.year;
    if (isYesterday) return 'Вчера';

    return '${date.day} ${months[date.month - 1]}';
  }
}

extension WellbeingStats on FitnessProvider {
  Map<String, double> getWellbeingStats() {
    if (wellbeingNotes.isEmpty) {
      return {
        'avgEnergy': 0,
        'avgSleep': 0,
        'avgMotivation': 0,
        'total': 0,
      };
    }

    final total = wellbeingNotes.length.toDouble();
    final avgEnergy =
        wellbeingNotes.map((n) => n.energyLevel).reduce((a, b) => a + b) /
            total;
    final avgSleep =
        wellbeingNotes.map((n) => n.sleepQuality).reduce((a, b) => a + b) /
            total;
    final avgMotivation =
        wellbeingNotes.map((n) => n.motivationLevel).reduce((a, b) => a + b) /
            total;

    return {
      'avgEnergy': double.parse(avgEnergy.toStringAsFixed(1)),
      'avgSleep': double.parse(avgSleep.toStringAsFixed(1)),
      'avgMotivation': double.parse(avgMotivation.toStringAsFixed(1)),
      'total': total,
    };
  }
}

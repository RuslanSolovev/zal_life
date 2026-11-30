// features/fitness/database/ui/screens/wellbeing_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки.
// ═══════════════════════════════════════════════════════════════════
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — эталон HomeScreen / FitnessDashboard
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const forest2 = Color(0xFF202B22);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const sage = Color(0xFF8CD9B4);
  static const sageSoft = Color(0xFF17231D);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
  static const dark = Color(0xFF202923);
}

// ═══════════════════════════════════════════════════════════════════
//  SCREEN
// ═══════════════════════════════════════════════════════════════════
class WellbeingScreen extends StatefulWidget {
  final bool isDark;

  const WellbeingScreen({
    super.key,
    this.isDark = true,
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

  final List<String> _moodLabels = [
    'Ужасно', 'Плохо', 'Средне', 'Нормально', 'Хорошо',
    'Отлично', 'Замечательно', 'Супер', 'Великолепно', 'Невероятно'
  ];

  final List<String> _quotes = [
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
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(provider)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildGreeting(todayWellbeing),
                  const SizedBox(height: 24),
                  if (todayWellbeing != null) ...[
                    _buildTodayCard(todayWellbeing),
                    const SizedBox(height: 24),
                  ],
                  _buildFormCard(provider),
                  const SizedBox(height: 24),
                  if (notes.isNotEmpty) ...[
                    _buildStatsSection(provider),
                    const SizedBox(height: 24),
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

  // =====================================================================
  // HEADER
  // =====================================================================
  Widget _buildHeader(FitnessProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line),
              ),
              child: const Icon(Icons.chevron_left_rounded, color: _Zal.ink, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 14, height: 2, color: _Zal.limeDark, margin: const EdgeInsets.only(right: 6)),
                    Text('WELLBEING',
                        style: GoogleFonts.inter(
                            color: _Zal.limeDark,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Самочувствие',
                    style: GoogleFonts.manrope(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: _Zal.ink)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showInfoDialog(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line),
              ),
              child: const Icon(Icons.info_outline_rounded, color: _Zal.muted, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // GREETING
  // =====================================================================
  Widget _buildGreeting(WellbeingNote? todayWellbeing) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 6) {
      greeting = 'Доброй ночи';
    } else if (hour < 12) {
      greeting = 'Доброе утро';
    } else if (hour < 18) {
      greeting = 'Добрый день';
    } else {
      greeting = 'Добрый вечер';
    }

    final hasRecord = todayWellbeing != null;
    final quote = _quotes[DateTime.now().day % _quotes.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: _Zal.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hasRecord ? 'Сегодня уже записано' : quote,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            fontStyle: hasRecord ? FontStyle.normal : FontStyle.italic,
            height: 1.4,
            color: hasRecord ? _Zal.limeDark : _Zal.muted,
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // TODAY CARD
  // =====================================================================
  Widget _buildTodayCard(WellbeingNote note) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('СЕГОДНЯ', style: GoogleFonts.inter(color: _Zal.limeDark, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              const Spacer(),
              const Icon(Icons.check_circle_rounded, size: 14, color: _Zal.limeDark),
              const SizedBox(width: 4),
              Text(
                _formatDate(note.date),
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildTodayMetric('Энергия', note.energyLevel, _Zal.peach),
              _buildTodayMetric('Сон', note.sleepQuality, _Zal.blue),
              _buildTodayMetric('Мотивация', note.motivationLevel, _Zal.limeDark),
            ],
          ),
          if (note.painAreas.isNotEmpty && !note.painAreas.contains('Нет болей')) ...[
            const SizedBox(height: 16),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: note.painAreas.map((area) => _buildPainChip(area)).toList(),
            ),
          ],
          if (note.notes != null && note.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '«${note.notes!}»',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                height: 1.5,
                color: _Zal.muted,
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
          Text(label, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$value',
                style: GoogleFonts.manrope(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 2),
              Text('/10', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPainChip(String area) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _Zal.roseSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _Zal.rose.withOpacity(0.3)),
      ),
      child: Text(
        area,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: _Zal.rose),
      ),
    );
  }

  // =====================================================================
  // STATS SECTION
  // =====================================================================
  Widget _buildStatsSection(FitnessProvider provider) {
    final stats = provider.getWellbeingStats();
    final total = stats['total']?.toInt() ?? 0;
    final avgEnergy = stats['avgEnergy'] ?? 0;
    final avgSleep = stats['avgSleep'] ?? 0;
    final avgMotivation = stats['avgMotivation'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _showStats = !_showStats),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.insights_rounded, size: 18, color: _Zal.limeDark),
                const SizedBox(width: 10),
                Text('Средние показатели', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Text('$total записей', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
                const Spacer(),
                AnimatedRotation(
                  turns: _showStats ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.keyboard_arrow_down_rounded, size: 22, color: _Zal.muted),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 220),
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  _buildAvgStat('Энергия', avgEnergy, _Zal.peach),
                  Container(width: 1, height: 40, color: _Zal.line),
                  _buildAvgStat('Сон', avgSleep, _Zal.blue),
                  Container(width: 1, height: 40, color: _Zal.line),
                  _buildAvgStat('Мотивация', avgMotivation, _Zal.limeDark),
                ],
              ),
            ),
          ),
          crossFadeState: _showStats ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        ),
      ],
    );
  }

  Widget _buildAvgStat(String label, double value, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value.toStringAsFixed(1),
            style: GoogleFonts.manrope(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()]
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // =====================================================================
  // FORM CARD
  // =====================================================================
  Widget _buildFormCard(FitnessProvider provider) {
    final hasToday = provider.getTodayWellbeing() != null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              hasToday ? 'ОБНОВИТЬ' : 'НОВАЯ ЗАПИСЬ',
              style: GoogleFonts.inter(color: _Zal.limeDark, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)
          ),
          const SizedBox(height: 16),
          _buildSlider('Энергия', _energy, (v) => setState(() => _energy = v), _Zal.peach),
          const SizedBox(height: 16),
          _buildSlider('Сон', _sleep, (v) => setState(() => _sleep = v), _Zal.blue),
          const SizedBox(height: 16),
          _buildSlider('Мотивация', _motivation, (v) => setState(() => _motivation = v), _Zal.limeDark),
          const SizedBox(height: 24),
          _buildPainSelector(),
          const SizedBox(height: 24),
          _buildNotesField(),
          const SizedBox(height: 20),
          _buildSubmitButton(provider, hasToday),
        ],
      ),
    );
  }

  // =====================================================================
  // SLIDER
  // =====================================================================
  Widget _buildSlider(String label, int value, ValueChanged<int> onChanged, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 14, fontWeight: FontWeight.w800)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: accent.withOpacity(0.3)),
              ),
              child: Text(
                '$value',
                style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()]
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 80,
              child: Text(
                _moodLabels[value.clamp(1, 10) - 1].toLowerCase(),
                textAlign: TextAlign.right,
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8, elevation: 0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            overlayColor: accent.withOpacity(0.15),
            thumbColor: accent,
            activeTrackColor: accent,
            inactiveTrackColor: _Zal.line,
          ),
          child: Slider(
            value: value.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$value',
            onChanged: (v) => onChanged(v.toInt()),
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // PAIN SELECTOR
  // =====================================================================
  Widget _buildPainSelector() {
    final options = ['Спина', 'Плечи', 'Колени', 'Шея', 'Голова', 'Ноги', 'Руки', 'Нет болей'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('БОЛЕВЫЕ ТОЧКИ', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
            const Spacer(),
            if (_painAreas.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() => _painAreas.clear()),
                child: Text('Очистить', style: GoogleFonts.inter(color: _Zal.rose, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((area) {
            final isSelected = _painAreas.contains(area);
            final isNoPain = area == 'Нет болей';
            final accent = isNoPain ? _Zal.sage : _Zal.rose;

            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _painAreas.remove(area);
                  } else {
                    if (isNoPain) {
                      _painAreas..clear()..add(area);
                    } else {
                      _painAreas..remove('Нет болей')..add(area);
                    }
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? accent.withOpacity(0.15) : _Zal.forest2,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isSelected ? accent.withOpacity(0.4) : _Zal.line),
                ),
                child: Text(
                  area,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? accent : _Zal.ink,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // =====================================================================
  // NOTES FIELD
  // =====================================================================
  Widget _buildNotesField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ЗАМЕТКИ', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        const SizedBox(height: 12),
        TextField(
          maxLines: 3,
          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w500, height: 1.4),
          cursorColor: _Zal.limeDark,
          decoration: InputDecoration(
            hintText: 'Как вы себя чувствуете?',
            hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
            filled: true,
            fillColor: _Zal.forest2,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _Zal.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _Zal.limeDark, width: 1.2),
            ),
          ),
          onChanged: (v) => _notes = v.isEmpty ? null : v,
        ),
      ],
    );
  }

  // =====================================================================
  // SUBMIT
  // =====================================================================
  Widget _buildSubmitButton(FitnessProvider provider, bool hasToday) {
    return SizedBox(
      width: double.infinity,
      height: 52,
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
              hasToday ? 'Самочувствие обновлено' : 'Самочувствие записано',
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
          backgroundColor: _Zal.lime,
          foregroundColor: _Zal.forest,
          disabledBackgroundColor: _Zal.line,
          disabledForegroundColor: _Zal.muted,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: _isSubmitting
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: _Zal.forest),
        )
            : Text(
          hasToday ? 'Обновить' : 'Сохранить',
          style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.2),
        ),
      ),
    );
  }

  // =====================================================================
  // HISTORY
  // =====================================================================
  Widget _buildHistorySection(List<WellbeingNote> notes, FitnessProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('ИСТОРИЯ', style: GoogleFonts.inter(color: _Zal.limeDark, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
            const Spacer(),
            Text('${notes.length}', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 12),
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
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: _Zal.roseSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.rose.withOpacity(0.3)),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_outline_rounded, color: _Zal.rose, size: 20),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_formatDate(note.date), style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                const Spacer(),
                _buildMiniMetric(note.energyLevel, _Zal.peach),
                const SizedBox(width: 4),
                _buildMiniMetric(note.sleepQuality, _Zal.blue),
                const SizedBox(width: 4),
                _buildMiniMetric(note.motivationLevel, _Zal.limeDark),
              ],
            ),
            if (note.painAreas.isNotEmpty && !note.painAreas.contains('Нет болей')) ...[
              const SizedBox(height: 6),
              Text(note.painAreas.join(' · '), style: GoogleFonts.inter(color: _Zal.rose, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
            if (note.notes != null && note.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                note.notes!,
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12, fontStyle: FontStyle.italic, height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMetric(int value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: accent.withOpacity(0.3)),
      ),
      child: Text(
        '$value',
        style: GoogleFonts.manrope(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: accent,
            fontFeatures: const [FontFeature.tabularFigures()]
        ),
      ),
    );
  }

  // =====================================================================
  // INFO DIALOG
  // =====================================================================
  void _showInfoDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text('О САМОЧУВСТВИИ', style: GoogleFonts.inter(color: _Zal.limeDark, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              const SizedBox(height: 4),
              Text('Как это работает', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
              const SizedBox(height: 20),
              _buildInfoRow('Энергия', 'Уровень бодрости и активности'),
              _buildInfoRow('Сон', 'Качество и продолжительность сна'),
              _buildInfoRow('Мотивация', 'Желание тренироваться'),
              _buildInfoRow('Болевые точки', 'Отметьте зоны дискомфорта'),
              _buildInfoRow('Заметки', 'Детали и наблюдения'),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _Zal.line),
                ),
                child: Text(
                  'Записывайте самочувствие ежедневно, чтобы отслеживать прогресс и вовремя замечать изменения.',
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12, height: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _Zal.lime,
                    foregroundColor: _Zal.forest,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text('Понятно', style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(margin: const EdgeInsets.only(top: 6), width: 4, height: 4, decoration: const BoxDecoration(color: _Zal.limeDark, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(description, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // HELPERS
  // =====================================================================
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
            Expanded(child: Text(text, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: success ? _Zal.limeDark : _Zal.rose,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    final now = DateTime.now();
    final isToday = date.day == now.day && date.month == now.month && date.year == now.year;

    if (isToday) return 'Сегодня';

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = date.day == yesterday.day && date.month == yesterday.month && date.year == yesterday.year;

    if (isYesterday) return 'Вчера';

    return '${date.day} ${months[date.month - 1]}';
  }
}

// ═══════════════════════════════════════════════════════════════════
//  EXTENSION
// ═══════════════════════════════════════════════════════════════════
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
    final avgEnergy = wellbeingNotes.map((n) => n.energyLevel).reduce((a, b) => a + b) / total;
    final avgSleep = wellbeingNotes.map((n) => n.sleepQuality).reduce((a, b) => a + b) / total;
    final avgMotivation = wellbeingNotes.map((n) => n.motivationLevel).reduce((a, b) => a + b) / total;

    return {
      'avgEnergy': double.parse(avgEnergy.toStringAsFixed(1)),
      'avgSleep': double.parse(avgSleep.toStringAsFixed(1)),
      'avgMotivation': double.parse(avgMotivation.toStringAsFixed(1)),
      'total': total,
    };
  }
}
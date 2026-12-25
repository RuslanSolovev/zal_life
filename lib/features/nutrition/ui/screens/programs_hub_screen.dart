// features/nutrition/ui/screens/programs_hub_screen.dart
//
// ZAL LIFE — PROGRAMS HUB
// Мигрировано на единый источник темы Zal (zal_theme.dart).
// Логика поиска, навигации и действий над программами сохранена.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/nutrition_program.dart';
import '../../providers/nutrition_provider.dart';
import 'plan_builder_screen.dart';
import 'plan_tracker_screen.dart';
import 'package:zal_life/theme/zal_theme.dart';

// ═══════════════════════════════════════════════════════════════════════
// DESIGN SYSTEM — читает цвета из Zal на каждый вызов
// ═══════════════════════════════════════════════════════════════════════

TextStyle _display({
  double size = 22,
  Color? color,
  FontWeight weight = FontWeight.w700,
  double height = 1.05,
  double spacing = -0.8,
}) =>
    GoogleFonts.manrope(
      fontSize: size,
      color: color ?? Zal.ink,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
    );

TextStyle _body({
  double size = 13,
  Color? color,
  FontWeight weight = FontWeight.w500,
  double height = 1.35,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      color: color ?? Zal.ink,
      fontWeight: weight,
      height: height,
    );

TextStyle _mono({
  double size = 9,
  Color? color,
  FontWeight weight = FontWeight.w700,
  double spacing = 1.15,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      color: color ?? Zal.muted,
      fontWeight: weight,
      letterSpacing: spacing,
    );

BoxDecoration _panel({
  Color? accent,
  double radius = 22,
  Color? color,
}) =>
    BoxDecoration(
      color: color ?? Zal.paper,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accent?.withValues(alpha: .28) ?? Zal.line,
      ),
      boxShadow: [
        BoxShadow(
          color: Zal.cardShadow,
          blurRadius: 24,
          offset: const Offset(0, 9),
        ),
      ],
    );

BoxDecoration _inset({
  Color? accent,
  double radius = 14,
  Color? color,
}) =>
    BoxDecoration(
      color: color ?? Zal.paperAlt,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accent?.withValues(alpha: .32) ?? Zal.line,
      ),
    );

// ═══════════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════════

class ProgramsHubScreen extends StatefulWidget {
  const ProgramsHubScreen({super.key});

  @override
  State<ProgramsHubScreen> createState() => _ProgramsHubScreenState();
}

class _ProgramsHubScreenState extends State<ProgramsHubScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _searchQuery = '';

  late final AnimationController _entrance;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic);
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (_selectedIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
  }

  Future<void> _createProgram() async {
    HapticFeedback.mediumImpact();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlanBuilderScreen()),
    );
  }

  Future<void> _openProgram(NutritionProgram program) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlanTrackerScreen()),
    );
  }

  Future<void> _confirmAction({
    required String title,
    required String message,
    required String confirmText,
    required Color confirmColor,
    required Future<void> Function() onConfirm,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _ProgramConfirmDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        confirmColor: confirmColor,
      ),
    );

    if (result != true || !mounted) return;
    HapticFeedback.mediumImpact();

    try {
      await onConfirm();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось выполнить действие: $e',
              style: GoogleFonts.inter(color: Zal.ink)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Zal.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<NutritionProvider>();
    final allPrograms = [...provider.programs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final activePrograms = allPrograms.where((p) => p.isActive).toList();
    final historyPrograms = allPrograms.where((p) => !p.isActive).toList();
    final source = _selectedIndex == 0 ? activePrograms : historyPrograms;
    final query = _searchQuery.trim().toLowerCase();
    final filtered = source
        .where((program) => program.name.toLowerCase().contains(query))
        .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Zal.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Zal.canvas,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: FadeTransition(
                opacity: _fade,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader()),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 29, 22, 0),
                        child: _buildSectionTitle(
                          activeCount: activePrograms.length,
                          historyCount: historyPrograms.length,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 19, 22, 0),
                        child: _buildTabs(
                          activeCount: activePrograms.length,
                          historyCount: historyPrograms.length,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 13, 22, 0),
                        child: _buildSearch(),
                      ),
                    ),
                    if (filtered.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(isHistory: _selectedIndex == 1),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(22, 19, 22, 125),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                                (context, index) {
                              final program = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 13),
                                child: _ProgramCard(
                                  key: ValueKey(program.id),
                                  program: program,
                                  isHistory: _selectedIndex == 1,
                                  onOpen: () => _openProgram(program),
                                  onResume: () {
                                    _confirmAction(
                                      title: 'Возобновить программу?',
                                      message:
                                      'Программа снова станет активной. Вы сможете продолжить следовать своему плану.',
                                      confirmText: 'Возобновить',
                                      confirmColor: Zal.limeDark,
                                      onConfirm: () async {
                                        await provider.startProgram(program.id);
                                      },
                                    );
                                  },
                                  onFinish: () {
                                    _confirmAction(
                                      title: 'Завершить программу?',
                                      message:
                                      'Программа переместится в историю. Это действие нельзя будет отменить автоматически.',
                                      confirmText: 'Завершить',
                                      confirmColor: Zal.sage,
                                      onConfirm: () async {
                                        await provider.finishProgram(program.id);
                                      },
                                    );
                                  },
                                  onCancel: () {
                                    _confirmAction(
                                      title: 'Отменить программу?',
                                      message:
                                      'Программа будет удалена из активных и переместится в историю.',
                                      confirmText: 'Отменить программу',
                                      confirmColor: Zal.rose,
                                      onConfirm: () async {
                                        await provider.cancelProgram(program.id);
                                      },
                                    );
                                  },
                                ),
                              );
                            },
                            childCount: filtered.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 22,
              bottom: 23,
              child: SafeArea(
                top: false,
                child: _CreateFloatingButton(onTap: _createProgram),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 9, 22, 0),
      child: Row(
        children: [
          _RoundIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ZAL  /  NUTRITION',
                  style: _mono(color: Zal.limeDark, size: 9, spacing: 1.4),
                ),
                const SizedBox(height: 4),
                Text('Мои программы', style: _display(size: 21)),
              ],
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: _inset(
              accent: Zal.limeDark,
              radius: 15,
              color: Zal.sageSoft,
            ),
            child: Icon(
              Icons.restaurant_menu_rounded,
              color: Zal.limeDark,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required int activeCount,
    required int historyCount,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR NUTRITION JOURNEY',
                style: _mono(color: Zal.limeDark, size: 9, spacing: 1.45),
              ),
              const SizedBox(height: 7),
              Text(
                'Твои планы',
                style: _display(size: 29, weight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(
                'Программы, которые ведут к твоей цели',
                style: _body(size: 11, color: Zal.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: _inset(radius: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${activeCount + historyCount}'.padLeft(2, '0'),
                style: _display(size: 18, weight: FontWeight.w800),
              ),
              Text(
                'ПЛАНОВ',
                style: _mono(size: 7, color: Zal.muted, spacing: 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabs({
    required int activeCount,
    required int historyCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: _inset(radius: 17, color: Zal.paperSoft),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              title: 'Активные',
              count: activeCount,
              selected: _selectedIndex == 0,
              onTap: () => _switchTab(0),
            ),
          ),
          Expanded(
            child: _TabButton(
              title: 'История',
              count: historyCount,
              selected: _selectedIndex == 1,
              onTap: () => _switchTab(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      height: 49,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: _panel(radius: 15),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: Zal.muted, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              onChanged: (value) => setState(() => _searchQuery = value),
              style: _body(size: 12, color: Zal.ink),
              cursorColor: Zal.limeDark,
              decoration: InputDecoration(
                hintText: 'Найти программу...',
                hintStyle: _body(size: 12, color: Zal.muted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Icon(Icons.close_rounded, color: Zal.muted, size: 17),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// TACTILE CONTROLS
// ═══════════════════════════════════════════════════════════════════════

class _SoftPress extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double radius;

  const _SoftPress({
    required this.child,
    required this.onTap,
    this.radius = 14,
  });

  @override
  State<_SoftPress> createState() => _SoftPressState();
}

class _SoftPressState extends State<_SoftPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? .975 : 1,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _SoftPress(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 42,
        height: 42,
        decoration: _panel(radius: 14),
        child: Icon(icon, color: Zal.ink, size: 18),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// TABS
// ═══════════════════════════════════════════════════════════════════════

class _TabButton extends StatelessWidget {
  final String title;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.title,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _SoftPress(
      onTap: onTap,
      radius: 12,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 43,
        decoration: BoxDecoration(
          color: selected ? Zal.paper : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? Zal.line : Colors.transparent,
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: Zal.cardShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : const [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: _body(
                size: 11,
                color: selected ? Zal.ink : Zal.muted,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? Zal.sageSoft : Zal.paperSoft,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                '$count',
                style: _mono(
                  size: 9,
                  color: selected ? Zal.limeDark : Zal.muted,
                  spacing: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PROGRAM CARD
// ═══════════════════════════════════════════════════════════════════════

class _ProgramCard extends StatefulWidget {
  final NutritionProgram program;
  final bool isHistory;
  final VoidCallback onOpen;
  final VoidCallback onResume;
  final VoidCallback onFinish;
  final VoidCallback onCancel;

  const _ProgramCard({
    super.key,
    required this.program,
    required this.isHistory,
    required this.onOpen,
    required this.onResume,
    required this.onFinish,
    required this.onCancel,
  });

  @override
  State<_ProgramCard> createState() => _ProgramCardState();
}

class _ProgramCardState extends State<_ProgramCard> {
  bool _pressed = false;

  double get _progress {
    final p = widget.program;
    if (p.totalDays <= 0) return 0;
    final elapsed = DateTime.now().difference(p.startDate).inDays;
    return (elapsed / p.totalDays).clamp(0.0, 1.0);
  }

  Color get _statusColor {
    if (widget.program.isActive) return Zal.limeDark;
    if (DateTime.now().isAfter(widget.program.endDate)) return Zal.sage;
    return Zal.muted;
  }

  String get _status {
    if (widget.program.isActive) return 'АКТИВНАЯ';
    if (DateTime.now().isAfter(widget.program.endDate)) return 'ЗАВЕРШЕНА';
    return 'В ИСТОРИИ';
  }

  String _dateRange(DateTime start, DateTime end) {
    String format(DateTime date) {
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      return '$day.$month.${date.year}';
    }

    return '${format(start)} — ${format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.program;
    final progress = _progress;
    final hasBackground =
        p.backgroundImage != null && p.backgroundImage!.isNotEmpty;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onOpen,
      child: AnimatedScale(
        scale: _pressed ? .988 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: _panel(accent: p.isActive ? Zal.limeDark : null),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (hasBackground)
                Positioned.fill(
                  child: Image.asset(
                    p.backgroundImage!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              // Лёгкий градиент вместо сплошной плёнки:
              // сверху фото чистое, книзу мягкая подложка под текст.
              if (hasBackground)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Zal.canvas.withValues(alpha: .0),
                          Zal.canvas.withValues(alpha: .30),
                          Zal.canvas.withValues(alpha: .74),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _StatusPill(label: _status, color: _statusColor),
                        const Spacer(),
                        _ProgramMenu(
                          isActive: p.isActive,
                          onFinish: widget.onFinish,
                          onCancel: widget.onCancel,
                          onResume: widget.onResume,
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: _display(
                                  size: 19,
                                  weight: FontWeight.w800,
                                ).copyWith(
                                  shadows: hasBackground
                                      ? [
                                    Shadow(
                                      color: Zal.canvas
                                          .withValues(alpha: .6),
                                      blurRadius: 10,
                                    ),
                                  ]
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                '${p.mode.label}  ·  ${p.targetCalories} ккал / день',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _body(
                                  size: 10,
                                  color: Zal.muted,
                                  weight: FontWeight.w600,
                                ).copyWith(
                                  shadows: hasBackground
                                      ? [
                                    Shadow(
                                      color: Zal.canvas
                                          .withValues(alpha: .6),
                                      blurRadius: 8,
                                    ),
                                  ]
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 13),
                        if (p.isActive)
                          _ProgressRing(progress: progress)
                        else
                          Container(
                            width: 45,
                            height: 45,
                            decoration: _inset(
                              accent: Zal.sage,
                              radius: 15,
                              color: Zal.sageSoft,
                            ),
                            child: Icon(
                              DateTime.now().isAfter(p.endDate)
                                  ? Icons.check_rounded
                                  : Icons.chevron_right_rounded,
                              color: Zal.sage,
                              size: 21,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                      decoration: _inset(radius: 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DateInfo(
                              icon: Icons.calendar_today_rounded,
                              text: _dateRange(p.startDate, p.endDate),
                            ),
                          ),
                          const SizedBox(width: 9),
                          _MiniAction(
                            label: p.isActive ? 'Открыть' : 'Повторить',
                            icon: p.isActive
                                ? Icons.arrow_forward_rounded
                                : Icons.refresh_rounded,
                            onTap: p.isActive ? widget.onOpen : widget.onResume,
                          ),
                        ],
                      ),
                    ),
                    if (p.isActive) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            'ПРОГРЕСС ПРОГРАММЫ',
                            style: _mono(
                              size: 8,
                              color: Zal.muted,
                              spacing: 1,
                            ).copyWith(
                              shadows: hasBackground
                                  ? [
                                Shadow(
                                  color:
                                  Zal.canvas.withValues(alpha: .6),
                                  blurRadius: 8,
                                ),
                              ]
                                  : null,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(progress * 100).round()}%',
                            style: _mono(
                              size: 9,
                              color: Zal.limeDark,
                              spacing: .2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _ProgressTrack(progress: progress),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressTrack extends StatelessWidget {
  final double progress;
  const _ProgressTrack({required this.progress});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 7,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: Zal.paperSoft),
            ),
            FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Zal.limeDark,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(label, style: _mono(size: 8, color: color, spacing: .65)),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double progress;
  const _ProgressRing({required this.progress});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 49,
      height: 49,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3.2,
              strokeCap: StrokeCap.round,
              backgroundColor: Zal.paperSoft,
              valueColor: AlwaysStoppedAnimation(Zal.limeDark),
            ),
          ),
          Text(
            '${(progress * 100).round()}',
            style: _mono(size: 10, color: Zal.ink, spacing: 0),
          ),
        ],
      ),
    );
  }
}

class _DateInfo extends StatelessWidget {
  final IconData icon;
  final String text;
  const _DateInfo({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Zal.limeDark, size: 13),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _mono(
              size: 8,
              color: Zal.muted,
              spacing: .1,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniAction extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _MiniAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_MiniAction> createState() => _MiniActionState();
}

class _MiniActionState extends State<_MiniAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? .96 : 1,
        duration: const Duration(milliseconds: 110),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: Zal.sageSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Zal.limeDark.withValues(alpha: .20)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: _body(
                  size: 9,
                  color: Zal.limeDark,
                  weight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 5),
              Icon(widget.icon, size: 12, color: Zal.limeDark),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PROGRAM MENU
// ═══════════════════════════════════════════════════════════════════════

class _ProgramMenu extends StatelessWidget {
  final bool isActive;
  final VoidCallback onFinish;
  final VoidCallback onCancel;
  final VoidCallback onResume;

  const _ProgramMenu({
    required this.isActive,
    required this.onFinish,
    required this.onCancel,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 35,
      height: 35,
      decoration: _inset(radius: 11),
      child: PopupMenuButton<String>(
        tooltip: 'Действия',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 190),
        color: Zal.paper,
        icon: Icon(
          Icons.more_horiz_rounded,
          color: Zal.muted,
          size: 20,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Zal.line),
        ),
        onSelected: (value) {
          HapticFeedback.selectionClick();
          switch (value) {
            case 'finish':
              onFinish();
              break;
            case 'cancel':
              onCancel();
              break;
            case 'resume':
              onResume();
              break;
          }
        },
        itemBuilder: (_) {
          if (isActive) {
            return [
              _menuItem(
                'finish',
                'Завершить программу',
                Icons.check_circle_outline_rounded,
                Zal.sage,
              ),
              _menuItem(
                'cancel',
                'Отменить программу',
                Icons.delete_outline_rounded,
                Zal.rose,
              ),
            ];
          }
          return [
            _menuItem(
              'resume',
              'Возобновить',
              Icons.refresh_rounded,
              Zal.limeDark,
            ),
          ];
        },
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
      String value,
      String title,
      IconData icon,
      Color color,
      ) {
    return PopupMenuItem<String>(
      value: value,
      height: 47,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: _inset(
              accent: color,
              radius: 8,
              color: color.withValues(alpha: .08),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: _body(size: 11, color: Zal.ink, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final bool isHistory;
  const _EmptyState({super.key, required this.isHistory});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 48, 26, 40),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(23, 28, 23, 26),
          decoration: _panel(radius: 25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: _inset(
                  accent: Zal.limeDark,
                  radius: 25,
                  color: Zal.sageSoft,
                ),
                child: Icon(
                  isHistory
                      ? Icons.history_rounded
                      : Icons.restaurant_menu_rounded,
                  size: 32,
                  color: Zal.limeDark,
                ),
              ),
              const SizedBox(height: 19),
              Text(
                isHistory ? 'История пока пуста' : 'Пока нет программ',
                textAlign: TextAlign.center,
                style: _display(size: 20),
              ),
              const SizedBox(height: 9),
              Text(
                isHistory
                    ? 'Завершённые программы появятся здесь'
                    : 'Создай программу питания и начни двигаться к своей цели',
                textAlign: TextAlign.center,
                style: _body(size: 12, color: Zal.muted, height: 1.55),
              ),
              const SizedBox(height: 19),
              Container(
                width: 35,
                height: 3,
                decoration: BoxDecoration(
                  color: Zal.limeDark.withValues(alpha: .65),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// FLOATING CREATE BUTTON
// ═══════════════════════════════════════════════════════════════════════

class _CreateFloatingButton extends StatefulWidget {
  final VoidCallback onTap;
  const _CreateFloatingButton({required this.onTap});

  @override
  State<_CreateFloatingButton> createState() => _CreateFloatingButtonState();
}

class _CreateFloatingButtonState extends State<_CreateFloatingButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? .96 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 17),
          decoration: BoxDecoration(
            color: Zal.ink,
            borderRadius: BorderRadius.circular(17),
            boxShadow: [
              BoxShadow(
                color: Zal.ink.withValues(alpha: .18),
                blurRadius: 20,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Zal.lime.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: Zal.lime,
                  size: 21,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'Новая программа',
                style: _body(
                  size: 11,
                  color: Zal.paper,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// CONFIRM DIALOG
// ═══════════════════════════════════════════════════════════════════════

class _ProgramConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final Color confirmColor;

  const _ProgramConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmText,
    required this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 25),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: _panel(radius: 25, accent: confirmColor),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: _inset(
                    accent: confirmColor,
                    radius: 15,
                    color: confirmColor.withValues(alpha: .09),
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: confirmColor,
                    size: 22,
                  ),
                ),
                const Spacer(),
                Text(
                  'ZAL LIFE',
                  style: _mono(size: 8, color: Zal.muted, spacing: 1.3),
                ),
              ],
            ),
            const SizedBox(height: 19),
            Text(title, style: _display(size: 21)),
            const SizedBox(height: 9),
            Text(
              message,
              style: _body(size: 12, color: Zal.muted, height: 1.55),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _DialogActionButton(
                    label: 'Назад',
                    onTap: () => Navigator.pop(context, false),
                    secondary: true,
                    color: confirmColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DialogActionButton(
                    label: confirmText,
                    onTap: () => Navigator.pop(context, true),
                    secondary: false,
                    color: confirmColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogActionButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool secondary;
  final Color color;

  const _DialogActionButton({
    required this.label,
    required this.onTap,
    required this.secondary,
    required this.color,
  });

  @override
  State<_DialogActionButton> createState() => _DialogActionButtonState();
}

class _DialogActionButtonState extends State<_DialogActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? .97 : 1,
        duration: const Duration(milliseconds: 110),
        child: Container(
          height: 47,
          alignment: Alignment.center,
          decoration: widget.secondary
              ? _inset(radius: 13)
              : BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _body(
              size: 11,
              color: widget.secondary ? Zal.ink : Zal.forest,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
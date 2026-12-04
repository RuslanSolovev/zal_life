import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/nutrition_program.dart';
import '../../providers/nutrition_provider.dart';
import 'plan_builder_screen.dart';
import 'plan_tracker_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// ZAL LIFE — PROGRAMS HUB · SOFT 3D
// Единый визуальный язык с PlanBuilderScreen и PlanTrackerScreen.
// Логика поиска, навигации и действий над программами сохранена.
// ═══════════════════════════════════════════════════════════════════════

class _P {
  // Canvas + elevation ladder — те же поверхности, что в Nutrition Lab.
  static const bg = Color(0xFF070C0B);
  static const bgTop = Color(0xFF0D1614);
  static const bgBottom = Color(0xFF05090A);
  static const surface = Color(0xFF1B2422);
  static const surface2 = Color(0xFF24302C);
  static const surface3 = Color(0xFF303E39);
  static const surfaceHi = Color(0xFF3D4E47);

  // Brand + semantic accents.
  static const lime = Color(0xFFD4FF3D);
  static const limeDark = Color(0xFFA9E022);
  static const limeSoft = Color(0xFF33491B);
  static const green = Color(0xFF4FE3A6);
  static const orange = Color(0xFFFF9A4D);
  static const red = Color(0xFFFF5C5C);
  static const blue = Color(0xFF63A8FF);
  static const purple = Color(0xFFB98CFF);
  static const cyan = Color(0xFF3FD9E8);

  // Typography.
  static const white = Color(0xFFFFFFFF);
  static const text = Color(0xFFE8F0EA);
  static const muted = Color(0xFF9FB2A8);
  static const faint = Color(0xFF6E8279);
  static const border = Color(0xFF3A4A44);
  static const borderStrong = Color(0xFF50635B);
}

TextStyle _display({
  double size = 20,
  Color color = _P.white,
  FontWeight weight = FontWeight.w700,
  double height = 1.05,
  double spacing = -0.75,
}) {
  return GoogleFonts.spaceGrotesk(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

TextStyle _body({
  double size = 13,
  Color color = _P.text,
  FontWeight weight = FontWeight.w500,
  double height = 1.35,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

TextStyle _mono({
  double size = 10,
  Color color = _P.muted,
  FontWeight weight = FontWeight.w700,
  double spacing = 0.8,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
  );
}

BoxDecoration _panelDecoration({
  Color? accent,
  double radius = 20,
  double tint = 0.09,
  bool glow = false,
}) {
  final a = accent ?? _P.surfaceHi;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(a.withOpacity(tint), _P.surface2),
        _P.surface,
        const Color(0xFF151D1B),
      ],
      stops: const [0, 0.55, 1],
    ),
    border: Border.all(
      color: accent == null
          ? _P.border
          : Color.alphaBlend(accent.withOpacity(0.34), _P.border),
      width: 1,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.42),
        blurRadius: 22,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: Colors.white.withOpacity(0.025),
        blurRadius: 1,
        offset: const Offset(0, 1),
      ),
      if (glow && accent != null)
        BoxShadow(
          color: accent.withOpacity(0.13),
          blurRadius: 28,
          spreadRadius: -7,
        ),
    ],
  );
}

BoxDecoration _insetDecoration({Color? accent, double radius = 13}) {
  final a = accent ?? _P.surfaceHi;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(a.withOpacity(0.12), _P.surface3),
        _P.surface2,
      ],
    ),
    border: Border.all(
      color: accent == null
          ? _P.border
          : Color.alphaBlend(accent.withOpacity(0.28), _P.border),
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.22),
        blurRadius: 9,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: Colors.white.withOpacity(0.025),
        blurRadius: 1,
        offset: const Offset(0, 1),
      ),
    ],
  );
}

// ═══════════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════════

class ProgramsHubScreen extends StatefulWidget {
  const ProgramsHubScreen({super.key});

  @override
  State<ProgramsHubScreen> createState() => _ProgramsHubScreenState();
}

class _ProgramsHubScreenState extends State<ProgramsHubScreen>
    with TickerProviderStateMixin {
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
      duration: const Duration(milliseconds: 650),
    );
    _fade = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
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
          content: Text('Не удалось выполнить действие: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _P.surface3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: _P.border),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NutritionProvider>();
    final allPrograms = [...provider.programs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final activePrograms = allPrograms.where((p) => p.isActive).toList();
    final historyPrograms = allPrograms.where((p) => !p.isActive).toList();
    final source = _selectedIndex == 0 ? activePrograms : historyPrograms;
    final filtered = source.where((program) {
      return program.name
          .toLowerCase()
          .contains(_searchQuery.trim().toLowerCase());
    }).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _P.bg,
        body: Stack(
          children: [
            const Positioned.fill(child: _Atmosphere()),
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
                        padding: const EdgeInsets.fromLTRB(20, 27, 20, 0),
                        child: _buildSectionTitle(
                          activeCount: activePrograms.length,
                          historyCount: historyPrograms.length,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildTabs(
                          activeCount: activePrograms.length,
                          historyCount: historyPrograms.length,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 13, 20, 0),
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
                        padding: const EdgeInsets.fromLTRB(20, 17, 20, 125),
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
                                      confirmColor: _P.lime,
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
                                      confirmColor: _P.green,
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
                                      confirmColor: _P.red,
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
              right: 20,
              bottom: 24,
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
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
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
                  'NUTRITION / PLANS',
                  style: _mono(size: 9, color: _P.lime, spacing: 1.3),
                ),
                const SizedBox(height: 4),
                Text('Мои программы', style: _display(size: 23)),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: _insetDecoration(accent: _P.lime, radius: 15),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: _P.lime,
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
                style: _mono(size: 9, color: _P.lime, spacing: 1.4),
              ),
              const SizedBox(height: 5),
              Text('Твои планы', style: _display(size: 27, weight: FontWeight.w800)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: _insetDecoration(radius: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: _P.lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '${activeCount + historyCount} ПЛАНОВ',
                style: _mono(size: 8, color: _P.muted, spacing: 0.5),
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
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_P.surface3, _P.surface],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _P.borderStrong.withOpacity(0.55)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.025),
            blurRadius: 1,
            offset: const Offset(0, 1),
          ),
        ],
      ),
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
      decoration: _insetDecoration(radius: 14),
      child: Row(
        children: [
          const SizedBox(width: 15),
          const Icon(Icons.search_rounded, color: _P.muted, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              onChanged: (value) => setState(() => _searchQuery = value),
              style: _body(size: 12, color: _P.white),
              cursorColor: _P.lime,
              decoration: InputDecoration(
                hintText: 'Найти программу...',
                hintStyle: _body(size: 12, color: _P.faint),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              icon: const Icon(Icons.close_rounded, color: _P.muted, size: 17),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ATMOSPHERE
// ═══════════════════════════════════════════════════════════════════════

class _Atmosphere extends StatelessWidget {
  const _Atmosphere();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_P.bgTop, _P.bg, _P.bgBottom],
                ),
              ),
            ),
          ),
          Positioned(
            top: -165,
            right: -125,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _P.lime.withOpacity(0.065),
                    blurRadius: 115,
                    spreadRadius: 28,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 390,
            left: -220,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _P.cyan.withOpacity(0.025),
                    blurRadius: 115,
                    spreadRadius: 25,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PRESSABLE / HEADER BUTTON
// ═══════════════════════════════════════════════════════════════════════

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
      radius: 15,
      child: Container(
        width: 44,
        height: 44,
        decoration: _insetDecoration(radius: 15),
        child: Icon(icon, color: _P.text, size: 19),
      ),
    );
  }
}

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
        scale: _pressed ? 0.975 : 1,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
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
        height: 42,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_P.lime, _P.limeDark],
          )
              : null,
          color: selected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(color: _P.white.withOpacity(0.28))
              : Border.all(color: Colors.transparent),
          boxShadow: selected
              ? [
            BoxShadow(
              color: _P.lime.withOpacity(0.20),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.22),
              blurRadius: 1,
              offset: const Offset(0, 1),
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
                color: selected ? _P.bg : _P.muted,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: selected
                    ? _P.bg.withOpacity(0.12)
                    : _P.surfaceHi.withOpacity(0.48),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected
                      ? _P.bg.withOpacity(0.08)
                      : _P.borderStrong.withOpacity(0.45),
                ),
              ),
              child: Text(
                '$count',
                style: _mono(
                  size: 9,
                  color: selected ? _P.bg : _P.muted,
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
    final total = p.totalDays;
    if (total <= 0) return 0;
    final elapsed = DateTime.now().difference(p.startDate).inDays;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Color get _statusColor {
    if (widget.program.isActive) return _P.lime;
    if (DateTime.now().isAfter(widget.program.endDate)) return _P.green;
    return _P.muted;
  }

  String get _status {
    if (widget.program.isActive) return 'АКТИВНАЯ';
    if (DateTime.now().isAfter(widget.program.endDate)) return 'ЗАВЕРШЕНА';
    return 'В ИСТОРИИ';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.program;
    final progress = _progress;
    final hasBackground = p.backgroundImage != null && p.backgroundImage!.isNotEmpty;
    final accent = p.isActive ? _P.lime : _P.green;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onOpen,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(accent.withOpacity(p.isActive ? 0.12 : 0.045), _P.surface2),
                _P.surface,
                const Color(0xFF151D1B),
              ],
            ),
            border: Border.all(
              color: p.isActive
                  ? _P.lime.withOpacity(0.37)
                  : _P.borderStrong.withOpacity(0.56),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.42),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.035),
                blurRadius: 1,
                offset: const Offset(0, 1),
              ),
              if (p.isActive)
                BoxShadow(
                  color: _P.lime.withOpacity(0.075),
                  blurRadius: 25,
                  spreadRadius: -7,
                ),
            ],
          ),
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
              if (hasBackground)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _P.bg.withOpacity(0.22),
                          _P.bg.withOpacity(0.53),
                          _P.bg.withOpacity(0.82),
                        ],
                        stops: const [0, 0.48, 1],
                      ),
                    ),
                  ),
                ),
              // Soft 3D surface highlight.
              Positioned(
                top: 0,
                left: 18,
                right: 18,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withOpacity(0.20),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -70,
                right: -60,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(hasBackground ? 0.10 : 0.08),
                        blurRadius: 60,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 15, 15),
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
                    const SizedBox(height: 13),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _display(size: 19, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${p.mode.label}  ·  ${p.targetCalories} ккал / день',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _body(
                                  size: 10,
                                  color: _P.white.withOpacity(0.76),
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (p.isActive)
                          _ProgressRing(progress: progress)
                        else
                          Container(
                            width: 43,
                            height: 43,
                            decoration: _insetDecoration(accent: _P.green, radius: 15),
                            child: Icon(
                              DateTime.now().isAfter(p.endDate)
                                  ? Icons.check_rounded
                                  : Icons.chevron_right_rounded,
                              color: _P.green,
                              size: 21,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
                      decoration: BoxDecoration(
                        color: _P.bg.withOpacity(hasBackground ? 0.43 : 0.24),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.075),
                        ),
                      ),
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
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Text(
                            'ПРОГРЕСС ПРОГРАММЫ',
                            style: _mono(size: 8, color: _P.muted, spacing: 0.8),
                          ),
                          const Spacer(),
                          Text(
                            '${(progress * 100).round()}%',
                            style: _mono(size: 9, color: _P.lime, spacing: 0.2),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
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

  String _dateRange(DateTime start, DateTime end) {
    String format(DateTime date) {
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      return '$day.$month.${date.year}';
    }

    return '${format(start)} — ${format(end)}';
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
        height: 6,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_P.lime, _P.limeDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _P.lime.withOpacity(0.4),
                      blurRadius: 8,
                    ),
                  ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.19), color.withOpacity(0.075)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.32)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 12,
            spreadRadius: -3,
          ),
        ],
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
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.7), blurRadius: 7),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Text(label, style: _mono(size: 8, color: color, spacing: 0.7)),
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
    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: _insetDecoration(accent: _P.lime, radius: 17),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.white.withOpacity(0.075),
              valueColor: const AlwaysStoppedAnimation(_P.lime),
            ),
          ),
          Text(
            '${(progress * 100).round()}',
            style: _mono(size: 10, color: _P.white, spacing: 0),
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
        Icon(icon, color: _P.lime.withOpacity(0.75), size: 12),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _mono(size: 8, color: _P.white.withOpacity(0.78), spacing: 0.1),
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
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 110),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_P.lime, _P.limeDark],
            ),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: _P.white.withOpacity(0.23)),
            boxShadow: [
              BoxShadow(
                color: _P.lime.withOpacity(0.17),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.20),
                blurRadius: 1,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: _body(size: 9, color: _P.bg, weight: FontWeight.w800),
              ),
              const SizedBox(width: 5),
              Icon(widget.icon, size: 12, color: _P.bg),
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
      width: 34,
      height: 34,
      decoration: _insetDecoration(radius: 11),
      child: PopupMenuButton<String>(
        tooltip: 'Действия',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 190),
        color: _P.surface2,
        icon: const Icon(Icons.more_horiz_rounded, color: _P.text, size: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _P.borderStrong),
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
              _menuItem('finish', 'Завершить программу', Icons.check_circle_outline_rounded, _P.green),
              _menuItem('cancel', 'Отменить программу', Icons.delete_outline_rounded, _P.red),
            ];
          }
          return [
            _menuItem('resume', 'Возобновить', Icons.refresh_rounded, _P.lime),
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
      height: 46,
      child: Row(
        children: [
          Container(
            width: 27,
            height: 27,
            decoration: _insetDecoration(accent: color, radius: 8),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Text(title, style: _body(size: 11, color: _P.text, weight: FontWeight.w600)),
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
      padding: const EdgeInsets.fromLTRB(28, 48, 28, 40),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 27, 22, 25),
          decoration: _panelDecoration(accent: _P.lime, tint: 0.06, glow: true),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: _insetDecoration(accent: _P.lime, radius: 25),
                child: Icon(
                  isHistory ? Icons.history_rounded : Icons.restaurant_menu_rounded,
                  size: 33,
                  color: _P.lime,
                ),
              ),
              const SizedBox(height: 19),
              Text(
                isHistory ? 'История пока пуста' : 'Пока нет программ',
                textAlign: TextAlign.center,
                style: _display(size: 19),
              ),
              const SizedBox(height: 8),
              Text(
                isHistory
                    ? 'Завершённые программы появятся здесь'
                    : 'Создай программу питания и начни двигаться к своей цели',
                textAlign: TextAlign.center,
                style: _body(size: 12, color: _P.muted, height: 1.5),
              ),
              const SizedBox(height: 17),
              Container(
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                  color: _P.lime.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: [
                    BoxShadow(color: _P.lime.withOpacity(0.4), blurRadius: 9),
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
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 19),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_P.lime, _P.limeDark],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _P.white.withOpacity(0.30)),
            boxShadow: [
              BoxShadow(
                color: _P.lime.withOpacity(0.27),
                blurRadius: 25,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.28),
                blurRadius: 1,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: _P.bg.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _P.bg.withOpacity(0.10)),
                ),
                child: const Icon(Icons.add_rounded, color: _P.bg, size: 21),
              ),
              const SizedBox(width: 9),
              Text(
                'Новая программа',
                style: _body(size: 12, color: _P.bg, weight: FontWeight.w800),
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
        padding: const EdgeInsets.all(21),
        decoration: _panelDecoration(accent: confirmColor, tint: 0.08, glow: true, radius: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: _insetDecoration(accent: confirmColor, radius: 15),
                  child: Icon(Icons.info_outline_rounded, color: confirmColor, size: 22),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: _insetDecoration(radius: 8),
                  child: Text('ZAL LIFE', style: _mono(size: 8, color: _P.muted)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(title, style: _display(size: 21)),
            const SizedBox(height: 8),
            Text(
              message,
              style: _body(size: 12, color: _P.muted, height: 1.55),
            ),
            const SizedBox(height: 23),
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
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 110),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: widget.secondary
              ? _insetDecoration(radius: 13)
              : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [widget.color, Color.lerp(widget.color, _P.bg, 0.16)!],
            ),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _P.white.withOpacity(0.24)),
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.17),
                blurRadius: 13,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _body(
              size: 11,
              color: widget.secondary ? _P.text : _P.bg,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

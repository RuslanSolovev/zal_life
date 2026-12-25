// features/fitness/database/ui/screens/photo_comparison_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION (v3 - BottomSheets & Full Compare)
// Убраны узкие рамки, контент на всю ширину, добавлены 6 ракурсов.
// Диалоги добавления/редактирования → полноценные bottom sheets.
// ═══════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../providers/fitness_provider.dart';
import 'package:zal_life/theme/zal_theme.dart';

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM
// ═══════════════════════════════════════════════════════════════════

class _T {
  static TextStyle get title1 => GoogleFonts.manrope(
    fontSize: 24,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.8,
    color: Zal.ink,
  );

  static TextStyle get title2 => GoogleFonts.manrope(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: Zal.ink,
  );

  static TextStyle get headline => GoogleFonts.manrope(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: Zal.ink,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Zal.muted,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Zal.muted,
  );

  static TextStyle get overline => GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.4,
    color: Zal.muted,
  );

  static TextStyle get number => GoogleFonts.manrope(
    fontWeight: FontWeight.w800,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String _signed(double v, {int digits = 1}) {
  final sign = v > 0 ? '+' : (v < 0 ? '−' : '');
  return '$sign${_fmtDecimal(v.abs(), digits)}';
}

Color _inkAccent(Color c) => Color.lerp(c, Zal.forest, .35)!;

Color _onColor(Color c) =>
    ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? Zal.paper
        : Zal.forest;

BoxDecoration _surface({
  Color? color,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : (color ?? Zal.paper),
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: Zal.forest.withValues(alpha: .045),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ]
          : null,
    );

// ═══════════════════════════════════════════════════════════════════
//  EDITORIAL-ЭЛЕМЕНТЫ
// ═══════════════════════════════════════════════════════════════════

class _Diamond extends StatelessWidget {
  final double size;
  final Color color;
  const _Diamond({this.size = 4, required this.color});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color color;
  const _Ornament({this.width = 24, required this.color});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: width, height: 1, color: color),
      SizedBox(width: width * .3),
      _Diamond(size: 4, color: color),
      SizedBox(width: width * .3),
      Container(width: width, height: 1, color: color),
    ],
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 34,
      height: 3,
      decoration: BoxDecoration(
        color: Zal.muted.withValues(alpha: .42),
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
    this.dash = 6,
    this.gap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length = math.min(dash, metric.length - distance);
        canvas.drawPath(
            metric.extractPath(distance, distance + length), paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

class _PhotoImage extends StatelessWidget {
  final String path;
  final BoxFit fit;
  final int cachePx;
  final double iconSize;

  const _PhotoImage({
    required this.path,
    this.fit = BoxFit.cover,
    this.cachePx = 720,
    this.iconSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    Widget fallback() => ColoredBox(
      color: Zal.paperAlt,
      child: Center(
        child: Icon(Icons.image_rounded, size: iconSize, color: Zal.muted),
      ),
    );

    if (path.isEmpty) return fallback();

    return Image.file(
      File(path),
      fit: fit,
      cacheWidth: cachePx.clamp(64, 2048),
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }
}

// ==================== PRESSABLE ====================

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  const _Pressable({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.haptic = true,
  });

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: () {
        if (widget.haptic) HapticFeedback.lightImpact();
        widget.onTap();
      },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: Duration(milliseconds: reduce ? 0 : 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ==================== SCREEN ====================

class PhotoComparisonScreen extends StatefulWidget {
  final bool isDark;
  const PhotoComparisonScreen({super.key, this.isDark = false});

  @override
  State<PhotoComparisonScreen> createState() => _PhotoComparisonScreenState();
}

class _PhotoComparisonScreenState extends State<PhotoComparisonScreen>
    with TickerProviderStateMixin {
  int? _selectedPhotoIndex1;
  int? _selectedPhotoIndex2;
  bool _isCompareMode = false;
  bool _isSliderMode = false;
  double _sliderPosition = 0.5;
  final ImagePicker _picker = ImagePicker();

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  String _selectedFilter = 'all';
  String? _selectedPoseCategory;
  bool _reduceMotion = false;

  final List<Map<String, dynamic>> _angles = const [
    {'id': 'front', 'label': 'Спереди', 'emoji': '🧍'},
    {'id': 'back', 'label': 'Сзади', 'emoji': '🔄'},
    {'id': 'left', 'label': 'Слева', 'emoji': '◀️'},
    {'id': 'right', 'label': 'Справа', 'emoji': '▶️'},
    {'id': 'arms', 'label': 'Руки', 'emoji': '💪'},
    {'id': 'legs', 'label': 'Ноги', 'emoji': '🦵'},
  ];

  final List<FilterOption> _filterOptions = const [
    FilterOption(
        id: 'all',
        label: 'Все фото',
        icon: Icons.grid_view_rounded,
        color: Color(0xFF858D83)),
    FilterOption(
        id: 'progress',
        label: 'Прогресс',
        icon: Icons.trending_up_rounded,
        color: Color(0xFF5C9975)),
    FilterOption(
        id: 'workout',
        label: 'Тренировки',
        icon: Icons.fitness_center_rounded,
        color: Color(0xFFC98760)),
    FilterOption(
        id: 'measurements',
        label: 'Замеры',
        icon: Icons.straighten_rounded,
        color: Color(0xFF7296C6)),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutBack),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final provider = context.watch<FitnessProvider>();
    final photos = provider.photos;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
        Zal.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: Zal.isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Zal.canvas,
        systemNavigationBarIconBrightness:
        Zal.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Zal.canvas,
        // В режиме архива верхняя панель находится внутри прокрутки:
        // при движении вниз она уходит вместе с контентом.
        appBar: _isCompareMode ? _buildAppBar(provider) : null,
        body: _isCompareMode
            ? _buildCompareView(photos)
            : _buildGalleryView(photos, provider),
        floatingActionButton: _buildFloatingButton(provider),
      ),
    );
  }

  // =====================================================================
  // APP BAR
  // =====================================================================

  PreferredSizeWidget _buildAppBar(FitnessProvider provider) {
    final photos = provider.photos;

    return AppBar(
      backgroundColor: Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 18),
        child: _RoundBtn(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Назад',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_isCompareMode) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Zal.peachSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Zal.peach.withValues(alpha: .28)),
              ),
              child: Icon(Icons.photo_camera_rounded,
                  color: Zal.peach, size: 17),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              _isCompareMode ? 'Сравнение' : 'BODY JOURNAL',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _T.headline.copyWith(fontSize: 13, letterSpacing: 1.2, fontWeight: FontWeight.w900),
            ),
          ),
          if (!_isCompareMode && photos.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Zal.sageSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${photos.length}',
                style: _T.number.copyWith(fontSize: 11, color: Zal.sage),
              ),
            ),
        ],
      ),
      actions: [
        if (_isCompareMode) ...[
          _RoundBtn(
            icon: _isSliderMode
                ? Icons.compare_arrows_rounded
                : Icons.swipe_rounded,
            tooltip: _isSliderMode ? 'Рядом' : 'Слайдер',
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _isSliderMode = !_isSliderMode);
            },
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: _RoundBtn(
              icon: Icons.close_rounded,
              tooltip: 'Выйти из сравнения',
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _isCompareMode = false;
                  _selectedPhotoIndex1 = null;
                  _selectedPhotoIndex2 = null;
                });
              },
            ),
          ),
        ] else if (photos.length >= 2) ...[
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: _Pressable(
              scale: .95,
              haptic: false,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _isCompareMode = true);
              },
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Zal.lime,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Zal.sage.withValues(alpha: .35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.compare_rounded,
                        size: 14, color: Zal.forest),
                    const SizedBox(width: 6),
                    Text(
                      'Сравнить',
                      style: _T.caption.copyWith(
                        color: Zal.forest,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFloatingButton(FitnessProvider provider) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Zal.forest.withValues(alpha: .18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showAddPhotoSheet(context, provider);
          },
          backgroundColor: Zal.forest,
          foregroundColor: Zal.lime,
          elevation: 0,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_a_photo_rounded, size: 25),
        ),
      ),
    );
  }

  // =====================================================================
  // GALLERY (НА ВСЮ ШИРИНУ)
  // =====================================================================

  Widget _buildGalleryView(
      List<FitnessPhoto> photos,
      FitnessProvider provider,
      ) {
    if (photos.isEmpty) return SafeArea(child: _buildEmptyState(provider));

    final filteredPhotos = _applyFilters(photos);
    final latest = photos.reduce((a, b) => a.date.isAfter(b.date) ? a : b);

    return SafeArea(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          if (!_isCompareMode)
            SliverToBoxAdapter(child: _buildScrollTopBar(provider)),
          if (!_isCompareMode) ...[
            SliverToBoxAdapter(child: _buildArchiveHero(photos, latest)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('YOUR VISUAL STORY', style: _T.overline.copyWith(color: Zal.sage, letterSpacing: 2.2)),
                          const SizedBox(height: 5),
                          Text('Хронология', style: _T.title1.copyWith(fontSize: 27, letterSpacing: -1.2)),
                        ],
                      ),
                    ),
                    Text('${filteredPhotos.length} / ${photos.length}', style: _T.number.copyWith(fontSize: 12, color: Zal.muted)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildAngleFilterBar(photos)),
            SliverToBoxAdapter(child: _buildBeautifulFilterBar(photos)),
          ],
          if (_isCompareMode)
            SliverToBoxAdapter(child: _buildCompareInfoBanner()),
          if (filteredPhotos.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyFilterState(),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 13, 10, 112),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final photo = filteredPhotos[index];
                    final realIndex = photos.indexOf(photo);
                    final isSelected = _selectedPhotoIndex1 == realIndex || _selectedPhotoIndex2 == realIndex;
                    final selectionNumber = _selectedPhotoIndex1 == realIndex
                        ? 1
                        : _selectedPhotoIndex2 == realIndex
                        ? 2
                        : null;
                    return FadeTransition(
                      opacity: _fadeAnimation,
                      child: _Pressable(
                        onTap: () => _handlePhotoTap(realIndex, provider),
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          _showPhotoOptions(context, photo, provider);
                        },
                        child: _buildPhotoCard(photo, isSelected, selectionNumber),
                      ),
                    );
                  },
                  childCount: filteredPhotos.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: .70,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScrollTopBar(FitnessProvider provider) {
    final canCompare = provider.photos.length >= 2;
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _RoundBtn(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Назад',
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                'BODY JOURNAL',
                style: _T.overline.copyWith(
                  color: Zal.ink,
                  fontSize: 11,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            if (canCompare)
              _Pressable(
                scale: .96,
                haptic: false,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isCompareMode = true);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.compare_arrows_rounded,
                        size: 17, color: Zal.ink),
                    const SizedBox(width: 6),
                    Text('СРАВНИТЬ',
                        style: _T.overline.copyWith(
                          color: Zal.ink,
                          fontSize: 9,
                          letterSpacing: 1.1,
                        )),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildArchiveHero(List<FitnessPhoto> photos, FitnessPhoto latest) {
    final sorted = [...photos]..sort((a, b) => a.date.compareTo(b.date));
    final first = sorted.first;
    final days = latest.date.difference(first.date).inDays.abs();
    final months = (days / 30).floor();

    return SizedBox(
      height: 258,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _PhotoImage(path: latest.imageUrl, cachePx: 1200, iconSize: 42),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x55000000), Colors.transparent, Color(0xF0000000)],
                stops: [0, .35, 1],
              ),
            ),
          ),
          Positioned(
            top: 24,
            left: 20,
            right: 20,
            child: Row(
              children: [
                Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFFD4FF83), shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text('ZAL / BODY JOURNAL', style: _T.overline.copyWith(color: Colors.white, letterSpacing: 2.0)),
                const Spacer(),
                Text('№ 01', style: _T.number.copyWith(fontSize: 11, color: Colors.white.withValues(alpha: .8))),
              ],
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('THE BODY\nIN PROGRESS', style: GoogleFonts.manrope(fontSize: 31, height: .98, fontWeight: FontWeight.w900, letterSpacing: -1.7, color: Colors.white)),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ПОСЛЕДНИЙ КАДР  /  ${_formatDateShort(latest.date)}', style: _T.overline.copyWith(color: Colors.white.withValues(alpha: .75), fontSize: 9, letterSpacing: 1.1)),
                          const SizedBox(height: 5),
                          Text(latest.weight != null ? '${_fmtDecimal(latest.weight!, 1)} кг' : '${photos.length} фото в архиве', style: _T.title2.copyWith(color: Colors.white, fontSize: 23)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                      decoration: BoxDecoration(color: const Color(0xFFD4FF83), borderRadius: BorderRadius.circular(3)),
                      child: Text(months > 0 ? '$months МЕС.' : '$days ДН.', style: _T.overline.copyWith(color: const Color(0xFF172019), fontSize: 10, letterSpacing: 1)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // ANGLE FILTER BAR
  // =====================================================================

  Widget _buildAngleFilterBar(List<FitnessPhoto> photos) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: _angles.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final angleId = isAll ? null : _angles[index - 1]['id'] as String;
          final label =
          isAll ? 'Все' : _angles[index - 1]['label'] as String;
          final emoji =
          isAll ? '✦' : _angles[index - 1]['emoji'] as String;
          final isActive = _selectedPoseCategory == angleId;

          final count = isAll
              ? photos.length
              : photos
              .where((p) => p.poseCategory == angleId)
              .length;

          if (!isAll && count == 0) return const SizedBox.shrink();

          return _Pressable(
            scale: 0.96,
            haptic: false,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedPoseCategory = angleId);
            },
            child: AnimatedContainer(
              duration: _dur(200),
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isActive
                    ? Zal.forest.withValues(alpha: .08)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? Zal.forest.withValues(alpha: .4)
                      : Zal.line.withValues(alpha: .5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: _T.caption.copyWith(
                      color: isActive ? Zal.forest : Zal.ink,
                      fontWeight:
                      isActive ? FontWeight.w900 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$count',
                    style: _T.number.copyWith(
                      fontSize: 10,
                      color: isActive ? Zal.forest : Zal.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // =====================================================================
  // CATEGORY FILTER BAR
  // =====================================================================

  Widget _buildBeautifulFilterBar(List<FitnessPhoto> photos) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        itemCount: _filterOptions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filterOptions[index];
          final count = _getFilteredCount(photos, filter.id);
          final isActive = _selectedFilter == filter.id;
          final accent = _inkAccent(filter.color);

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFilter = filter.id);
            },
            child: AnimatedContainer(
              duration: _dur(200),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isActive
                    ? filter.color.withValues(alpha: .16)
                    : Zal.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive
                      ? accent.withValues(alpha: .45)
                      : Zal.line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(filter.icon,
                      color: isActive ? accent : Zal.muted, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    filter.label,
                    style: _T.caption.copyWith(
                      color: isActive ? accent : Zal.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (filter.id != 'all') ...[
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: _T.number.copyWith(
                        fontSize: 11,
                        color: isActive ? accent : Zal.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<FitnessPhoto> _applyFilters(List<FitnessPhoto> photos) {
    var result = photos;
    if (_selectedPoseCategory != null) {
      result = result
          .where((p) => p.poseCategory == _selectedPoseCategory)
          .toList();
    }
    result = _applyFilterWithId(result, _selectedFilter);
    return result;
  }

  int _getFilteredCount(List<FitnessPhoto> photos, String filterId) =>
      _applyFilterWithId(photos, filterId).length;

  List<FitnessPhoto> _applyFilterWithId(
      List<FitnessPhoto> photos, String filterId) {
    switch (filterId) {
      case 'progress':
        return photos
            .where((p) =>
        (p.label != null &&
            p.label!.toLowerCase().contains('прогресс')) ||
            p.measurementsCount > 0)
            .toList();
      case 'workout':
        return photos
            .where((p) =>
        p.label != null &&
            (p.label!.toLowerCase().contains('тренировка') ||
                p.label!.toLowerCase().contains('workout')))
            .toList();
      case 'measurements':
        return photos.where((p) => p.measurementsCount > 0).toList();
      default:
        return photos;
    }
  }

  Widget _buildEmptyFilterState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_alt_off_rounded,
                size: 48, color: Zal.muted),
            const SizedBox(height: 16),
            Text('Нет фото по выбранным фильтрам',
                textAlign: TextAlign.center, style: _T.headline),
          ],
        ),
      ),
    );
  }

  Widget _buildCompareInfoBanner() {
    final ready =
        _selectedPhotoIndex1 != null && _selectedPhotoIndex2 != null;

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: Zal.peachSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Zal.peach.withValues(alpha: .28)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_rounded, color: Zal.peach, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _selectedPhotoIndex1 == null
                  ? '👆 Выберите первое фото'
                  : _selectedPhotoIndex2 == null
                  ? '👆 Выберите второе фото для сравнения'
                  : '✅ Готово! Нажмите на фото для просмотра',
              style: _T.caption.copyWith(
                color: _inkAccent(Zal.peach),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (ready)
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Zal.lime,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('2/2',
                  style: _T.number.copyWith(
                      color: Zal.forest, fontSize: 10)),
            ),
        ],
      ),
    );
  }

  // =====================================================================
  // PHOTO CARD
  // =====================================================================

  Widget _buildPhotoCard(
      FitnessPhoto photo,
      bool isSelected,
      int? selectionNumber,
      ) {
    final angleData = _angles.firstWhere(
          (a) => a['id'] == photo.poseCategory,
      orElse: () => {'emoji': '', 'label': ''},
    );
    final angleEmoji = angleData['emoji'] as String?;
    final angleLabel = angleData['label'] as String?;

    return AnimatedContainer(
      duration: _dur(220),
      decoration: BoxDecoration(
        border: isSelected ? Border.all(color: Zal.lime, width: 3) : null,
      ),
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PhotoImage(path: photo.imageUrl, cachePx: 640, iconSize: 30),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x42000000), Colors.transparent, Color(0xD9000000)],
                  stops: [0, .38, 1],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Text(
                _formatDateShort(photo.date).toUpperCase(),
                style: _T.overline.copyWith(color: Colors.white, fontSize: 9, letterSpacing: 1),
              ),
            ),
            if (selectionNumber != null)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 27,
                  height: 27,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Color(0xFFD4FF83), shape: BoxShape.circle),
                  child: Text('$selectionNumber', style: _T.number.copyWith(fontSize: 12, color: const Color(0xFF172019))),
                ),
              ),
            Positioned(
              left: 11,
              right: 11,
              bottom: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (angleEmoji != null && angleEmoji.isNotEmpty)
                    Text('$angleEmoji  ${angleLabel ?? ''}', style: _T.overline.copyWith(color: Colors.white.withValues(alpha: .72), fontSize: 8, letterSpacing: .8)),
                  const SizedBox(height: 4),
                  Text(
                    photo.weight != null ? '${_fmtDecimal(photo.weight!, 1)} кг' : (photo.label?.isNotEmpty == true ? photo.label! : 'BODY CHECK-IN'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _T.title2.copyWith(color: Colors.white, fontSize: 18, letterSpacing: -.5),
                  ),
                  if (photo.measurementsCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text('${photo.measurementsCount} ЗАМЕРОВ', style: _T.overline.copyWith(color: Colors.white.withValues(alpha: .7), fontSize: 8, letterSpacing: 1)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePhotoTap(int index, FitnessProvider provider) {
    if (_isCompareMode) {
      setState(() {
        if (_selectedPhotoIndex1 == null) {
          _selectedPhotoIndex1 = index;
          HapticFeedback.lightImpact();
        } else if (_selectedPhotoIndex2 == null &&
            _selectedPhotoIndex1 != index) {
          _selectedPhotoIndex2 = index;
          HapticFeedback.mediumImpact();
          _scaleController.forward(from: 0.0);
        } else {
          _selectedPhotoIndex1 = index;
          _selectedPhotoIndex2 = null;
          HapticFeedback.lightImpact();
        }
      });
    } else {
      _showPhotoDetail(context, provider.photos[index], provider);
    }
  }

  // =====================================================================
  // EMPTY STATE
  // =====================================================================

  Widget _buildEmptyState(FitnessProvider provider) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: Zal.sage.withValues(alpha: .55),
            radius: 24,
          ),
          child: Container(
            width: double.infinity,
            padding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
            decoration: BoxDecoration(
              color: Zal.paper,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Zal.sageSoft,
                    shape: BoxShape.circle,
                    border:
                    Border.all(color: Zal.sage.withValues(alpha: .22)),
                  ),
                  child: Icon(Icons.photo_camera_rounded,
                      size: 44, color: Zal.sage),
                ),
                const SizedBox(height: 20),
                Text('ФОТОАРХИВ',
                    style: _T.overline.copyWith(
                        color: Zal.sage, fontSize: 9)),
                const SizedBox(height: 6),
                Text('Нет фотографий',
                    style: _T.title2.copyWith(fontSize: 19)),
                const SizedBox(height: 10),
                _Ornament(width: 30, color: Zal.sage),
                const SizedBox(height: 12),
                Text(
                  'Добавьте фото, чтобы отслеживать\nвизуальный прогресс',
                  textAlign: TextAlign.center,
                  style: _T.body.copyWith(fontSize: 12.5, height: 1.5),
                ),
                const SizedBox(height: 24),
                _Pressable(
                  onTap: () => _showAddPhotoSheet(context, provider),
                  scale: 0.96,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: Zal.forest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_a_photo_rounded,
                            color: Zal.lime, size: 19),
                        const SizedBox(width: 8),
                        Text('Добавить первое фото',
                            style: _T.headline.copyWith(
                                color: Zal.lime, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // COMPARE VIEW (НА ВСЮ ШИРИНУ)
  // =====================================================================

  Widget _buildCompareView(List<FitnessPhoto> photos) {
    if (_selectedPhotoIndex1 == null || _selectedPhotoIndex2 == null) {
      return _buildGalleryView(photos, context.read<FitnessProvider>());
    }

    final photo1 = photos[_selectedPhotoIndex1!];
    final photo2 = photos[_selectedPhotoIndex2!];
    final sorted = [photo1, photo2]
      ..sort((a, b) => a.date.compareTo(b.date));
    final beforePhoto = sorted[0];
    final afterPhoto = sorted[1];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 40),
      child: Column(
        children: [
          // ── Шапка: ДО / ПОСЛЕ / период ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                _buildCompareInfoChip('ДО', beforePhoto, true),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Zal.lime,
                    borderRadius: BorderRadius.circular(12),
                    border:
                    Border.all(color: Zal.sage.withValues(alpha: .35)),
                  ),
                  child: Text(
                    '⏳ ${_getDaysBetween(beforePhoto.date, afterPhoto.date)}',
                    style: _T.number.copyWith(
                        color: Zal.forest, fontSize: 12),
                  ),
                ),
                const Spacer(),
                _buildCompareInfoChip('ПОСЛЕ', afterPhoto, false),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Ornament(width: 34, color: Zal.sage),
          ),
          const SizedBox(height: 16),

          // ── Фотографии (на всю ширину) ──
          _buildCompareImages(beforePhoto, afterPhoto),

          const SizedBox(height: 24),

          // ── Замеры ──
          _buildMeasurementsComparison(beforePhoto, afterPhoto),
        ],
      ),
    );
  }

  Widget _buildCompareInfoChip(
      String label, FitnessPhoto photo, bool isBefore) {
    final color = isBefore ? Zal.peach : Zal.sage;
    final soft = isBefore ? Zal.peachSoft : Zal.sageSoft;

    return Column(
      children: [
        Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: .30)),
          ),
          child: Text(label,
              style: _T.overline.copyWith(
                  fontSize: 9, color: color, letterSpacing: 1.0)),
        ),
        const SizedBox(height: 6),
        Text(_formatDateShort(photo.date),
            style:
            _T.number.copyWith(fontSize: 11.5, color: Zal.muted)),
        if (photo.weight != null)
          Text('${_fmtDecimal(photo.weight!, 1)} кг',
              style:
              _T.number.copyWith(fontSize: 14, color: Zal.ink)),
      ],
    );
  }

  Widget _buildCompareImages(FitnessPhoto before, FitnessPhoto after) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: _isSliderMode
          ? _buildSliderCompare(before, after)
          : _buildSideBySideCompare(before, after),
    );
  }

  Widget _buildSideBySideCompare(FitnessPhoto before, FitnessPhoto after) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: Row(
        children: [
          Expanded(
              child:
              _buildCompareImageContainer(before, 'ДО', Zal.peach)),
          const SizedBox(width: 6),
          Expanded(
              child:
              _buildCompareImageContainer(after, 'ПОСЛЕ', Zal.sage)),
        ],
      ),
    );
  }

  Widget _buildCompareImageContainer(
      FitnessPhoto photo, String label, Color borderColor) {
    return Container(
      decoration: BoxDecoration(
        color: Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: borderColor.withValues(alpha: .55), width: 2),
        boxShadow: [
          BoxShadow(
            color: Zal.forest.withValues(alpha: .06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Zal.paperAlt),
            _PhotoImage(
                path: photo.imageUrl,
                fit: BoxFit.contain,
                cachePx: 900),
            Positioned(
                top: 10,
                left: 10,
                child: _photoLabelChip(label, borderColor)),
            if (photo.measurementsCount > 0)
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('📏 ${photo.measurementsCount}',
                      style: _T.number.copyWith(
                          color: Colors.white, fontSize: 10)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _photoLabelChip(String label, Color color) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: .35)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: _onColor(color),
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  // =====================================================================
  // SLIDER COMPARE
  // =====================================================================

  Widget _buildSliderCompare(FitnessPhoto before, FitnessPhoto after) {
    return AspectRatio(
      aspectRatio: 0.85,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                _sliderPosition =
                    (d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0);
              });
            },
            onTapDown: (d) {
              setState(() {
                _sliderPosition =
                    (d.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0);
              });
            },
            child: Stack(
              children: [
                _buildSliderLayer(
                    photo: after,
                    label: 'ПОСЛЕ',
                    color: Zal.sage,
                    alignment: Alignment.topRight),
                ClipRect(
                  clipper: _HalfClipper(_sliderPosition),
                  child: _buildSliderLayer(
                      photo: before,
                      label: 'ДО',
                      color: Zal.peach,
                      alignment: Alignment.topLeft),
                ),
                Positioned(
                  left: constraints.maxWidth * _sliderPosition - 2,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Zal.peach, Zal.sage],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Zal.forest.withValues(alpha: .25),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left:
                  constraints.maxWidth * _sliderPosition - 22,
                  top: constraints.maxHeight / 2 - 22,
                  child: AnimatedContainer(
                    duration: _dur(140),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Zal.forest,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Zal.paper, width: 2.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chevron_left_rounded,
                            color: Zal.lime, size: 18),
                        Icon(Icons.chevron_right_rounded,
                            color: Zal.lime, size: 18),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color:
                        Zal.forest.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                          '${(_sliderPosition * 100).toInt()}%',
                          style: _T.number.copyWith(
                              color: Zal.lime, fontSize: 10)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSliderLayer({
    required FitnessPhoto photo,
    required String label,
    required Color color,
    required Alignment alignment,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: color.withValues(alpha: .55), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Zal.paperAlt),
            _PhotoImage(
                path: photo.imageUrl,
                fit: BoxFit.contain,
                cachePx: 1080),
            Positioned(
              top: 10,
              left: alignment == Alignment.topLeft ? 10 : null,
              right: alignment == Alignment.topRight ? 10 : null,
              child: _photoLabelChip(label, color),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // MEASUREMENTS COMPARISON
  // =====================================================================

  Widget _buildMeasurementsComparison(
      FitnessPhoto before, FitnessPhoto after) {
    final measurements = <_MeasurementItem>[
      _MeasurementItem('Вес', 'кг', before.weight, after.weight,
          isWeight: true),
      _MeasurementItem('Грудь', 'см', before.chest, after.chest),
      _MeasurementItem('Талия', 'см', before.waist, after.waist,
          smallerIsBetter: true),
      _MeasurementItem('Бёдра', 'см', before.hips, after.hips),
      _MeasurementItem(
          'Бицепс', 'см', before.biceps, after.biceps),
      _MeasurementItem('Бедро', 'см', before.thigh, after.thigh),
      _MeasurementItem('Икра', 'см', before.calf, after.calf),
      _MeasurementItem('Шея', 'см', before.neck, after.neck),
      _MeasurementItem(
          'Предплечье', 'см', before.forearm, after.forearm),
    ];

    final comparableItems = measurements
        .where((m) => m.before != null && m.after != null)
        .toList();
    final partialItems = measurements
        .where((m) =>
    (m.before != null || m.after != null) &&
        !(m.before != null && m.after != null))
        .toList();

    if (comparableItems.isEmpty && partialItems.isEmpty) {
      return _buildEmptyMeasurementsCard();
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Zal.peachSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Zal.peach.withValues(alpha: .28)),
                ),
                child: Icon(Icons.straighten_rounded,
                    color: Zal.peach, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('Измерения тела', style: _T.headline)),
              if (comparableItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Zal.sageSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('${comparableItems.length} совп.',
                      style: _T.number.copyWith(
                          fontSize: 10, color: Zal.sage)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
                vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              color: Zal.paperAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Zal.line),
            ),
            child: Row(
              children: [
                _headerCell('Параметр',
                    flex: 2, align: TextAlign.left),
                _headerCell('До'),
                _headerCell('После'),
                _headerCell('Δ'),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ...comparableItems
              .map((item) => _buildMeasurementRow(item, showDiff: true)),
          if (partialItems.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Zal.paperAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Zal.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: Zal.muted),
                  const SizedBox(width: 6),
                  Text('Частичные данные',
                      style: _T.caption.copyWith(
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ...partialItems
                .map((item) =>
                _buildMeasurementRow(item, showDiff: false)),
          ],
        ],
      ),
    );
  }

  Widget _headerCell(String label,
      {int flex = 1, TextAlign align = TextAlign.center}) {
    return Expanded(
      flex: flex,
      child: Text(label,
          textAlign: align,
          style:
          _T.overline.copyWith(fontSize: 8.5, color: Zal.sage)),
    );
  }

  Widget _buildEmptyMeasurementsCard() {
    return Container(
      margin: const EdgeInsets.all(18),
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: Zal.peach.withValues(alpha: .5),
          radius: 22,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Zal.paper,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Zal.peachSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Zal.peach.withValues(alpha: .22)),
                ),
                child: Icon(Icons.straighten_rounded,
                    size: 30, color: Zal.peach),
              ),
              const SizedBox(height: 16),
              Text('Нет данных для сравнения',
                  style: _T.headline.copyWith(fontSize: 14)),
              const SizedBox(height: 8),
              _Ornament(width: 26, color: Zal.peach),
              const SizedBox(height: 10),
              Text('Добавьте измерения к фото', style: _T.caption),
              const SizedBox(height: 16),
              _Pressable(
                onTap: () =>
                    setState(() => _isCompareMode = false),
                scale: 0.96,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: Zal.peachSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Zal.peach.withValues(alpha: .3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_rounded,
                          size: 16, color: Zal.peach),
                      const SizedBox(width: 6),
                      Text('Вернуться к галерее',
                          style: _T.caption.copyWith(
                              color: _inkAccent(Zal.peach),
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeasurementRow(
      _MeasurementItem item, {bool showDiff = true}) {
    final hasBoth = item.before != null && item.after != null;
    final diff = hasBoth ? item.after! - item.before! : 0.0;

    Color diffColor;
    IconData? diffIcon;
    if (!hasBoth || diff.abs() < 0.05) {
      diffColor = Zal.muted;
    } else {
      final isPositive =
      item.smallerIsBetter ? diff < 0 : diff > 0;
      diffColor = isPositive ? Zal.sage : Zal.rose;
      diffIcon = diff > 0
          ? Icons.arrow_upward_rounded
          : Icons.arrow_downward_rounded;
    }

    return Container(
      padding:
      const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Zal.line)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Text(item.icon,
                    style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _T.body.copyWith(
                          color: Zal.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5)),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
                item.before != null
                    ? _fmtDecimal(item.before!, 1)
                    : '—',
                textAlign: TextAlign.center,
                style: _T.number.copyWith(
                    fontSize: 13, color: Zal.muted)),
          ),
          Expanded(
            child: Text(
                item.after != null
                    ? _fmtDecimal(item.after!, 1)
                    : '—',
                textAlign: TextAlign.center,
                style: _T.number.copyWith(
                    fontSize: 13, color: Zal.ink)),
          ),
          if (showDiff)
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (diffIcon != null) ...[
                    Icon(diffIcon, size: 13, color: diffColor),
                    const SizedBox(width: 2),
                  ],
                  Flexible(
                    child: Text(
                        hasBoth ? _signed(diff) : '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _T.number.copyWith(
                            fontSize: 12, color: diffColor)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // =====================================================================
  // PHOTO DETAIL SHEET
  // =====================================================================

  void _showPhotoDetail(
      BuildContext context,
      FitnessPhoto photo,
      FitnessProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(
          color: Zal.canvas,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  decoration:
                  _surface(radius: 18, color: Zal.paperAlt),
                  clipBehavior: Clip.antiAlias,
                  child: _PhotoImage(
                      path: photo.imageUrl,
                      fit: BoxFit.contain,
                      cachePx: 1080,
                      iconSize: 64),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Zal.peachSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: Zal.peach.withValues(alpha: .28)),
                    ),
                    child: Text(_formatDate(photo.date),
                        style: _T.number.copyWith(
                            color: Zal.peach, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  if (photo.label != null &&
                      photo.label!.isNotEmpty)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Zal.paper,
                          borderRadius:
                          BorderRadius.circular(8),
                          border: Border.all(color: Zal.line),
                        ),
                        child: Text(photo.label!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _T.caption.copyWith(
                                color: Zal.ink)),
                      ),
                    ),
                ],
              ),
              if (photo.notes != null &&
                  photo.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(photo.notes!,
                    style: _T.body.copyWith(
                        height: 1.45, fontSize: 12.5)),
              ],
              if (photo.measurementsCount > 0) ...[
                const SizedBox(height: 12),
                Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildMeasurementsPreview(photo),
                    )),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.edit_rounded,
                    label: 'Изменить',
                    color: Zal.peach,
                    onTap: () {
                      Navigator.pop(ctx);
                      _showEditPhotoSheet(context, photo, provider);
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.compare_rounded,
                    label: 'Сравнить',
                    color: Zal.blue,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _isCompareMode = true;
                        _selectedPhotoIndex1 =
                            provider.photos.indexOf(photo);
                        _selectedPhotoIndex2 = null;
                      });
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.delete_rounded,
                    label: 'Удалить',
                    color: Zal.rose,
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeletePhoto(
                          context, photo, provider);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              shape: BoxShape.circle,
              border:
              Border.all(color: color.withValues(alpha: .30)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: _T.caption.copyWith(
                  color: _inkAccent(color),
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildMeasurementsPreview(FitnessPhoto photo) {
    final measurements = <MapEntry<String, String>>[];
    if (photo.weight != null)
      measurements.add(MapEntry(
          '⚖️ Вес', '${_fmtDecimal(photo.weight!, 1)} кг'));
    if (photo.chest != null)
      measurements.add(MapEntry(
          '📏 Грудь', '${_fmtDecimal(photo.chest!, 1)} см'));
    if (photo.waist != null)
      measurements.add(MapEntry(
          '📏 Талия', '${_fmtDecimal(photo.waist!, 1)} см'));
    if (photo.hips != null)
      measurements.add(MapEntry(
          '📏 Бёдра', '${_fmtDecimal(photo.hips!, 1)} см'));
    if (photo.biceps != null)
      measurements.add(MapEntry(
          '💪 Бицепс', '${_fmtDecimal(photo.biceps!, 1)} см'));
    if (photo.thigh != null)
      measurements.add(MapEntry(
          '🦵 Бедро', '${_fmtDecimal(photo.thigh!, 1)} см'));
    if (photo.calf != null)
      measurements.add(MapEntry(
          '🦵 Икра', '${_fmtDecimal(photo.calf!, 1)} см'));
    if (photo.neck != null)
      measurements.add(MapEntry(
          '📏 Шея', '${_fmtDecimal(photo.neck!, 1)} см'));
    if (photo.forearm != null)
      measurements.add(MapEntry(
          '💪 Предплечье',
          '${_fmtDecimal(photo.forearm!, 1)} см'));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Zal.paperAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Zal.line),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: measurements.map((m) {
          return Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Zal.paper,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Zal.line),
            ),
            child: Text('${m.key}: ${m.value}',
                style: _T.number.copyWith(
                    fontSize: 11, color: Zal.ink)),
          );
        }).toList(),
      ),
    );
  }

  // =====================================================================
  // PHOTO OPTIONS (long-press)
  // =====================================================================

  void _showPhotoOptions(
      BuildContext context,
      FitnessPhoto photo,
      FitnessProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: Zal.canvas,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
              Text(
                  photo.label?.isNotEmpty == true
                      ? photo.label!
                      : _formatDate(photo.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _T.headline.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              _Ornament(width: 30, color: Zal.sage),
              const SizedBox(height: 14),
              _menuTile(
                icon: Icons.edit_rounded,
                color: Zal.peach,
                label: 'Редактировать',
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditPhotoSheet(context, photo, provider);
                },
              ),
              _menuTile(
                icon: Icons.compare_rounded,
                color: Zal.blue,
                label: 'Сравнить с другим',
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _isCompareMode = true;
                    _selectedPhotoIndex1 =
                        provider.photos.indexOf(photo);
                    _selectedPhotoIndex2 = null;
                  });
                },
              ),
              _menuTile(
                icon: Icons.delete_rounded,
                color: Zal.rose,
                label: 'Удалить',
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeletePhoto(context, photo, provider);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      scale: 0.98,
      haptic: false,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: _surface(radius: 14, shadow: false),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(label,
                  style: _T.headline.copyWith(
                      color: color == Zal.rose ? Zal.rose : Zal.ink,
                      fontSize: 14)),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Zal.muted, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // ADD PHOTO — BOTTOM SHEET
  // =====================================================================

  void _showAddPhotoSheet(
      BuildContext context, FitnessProvider provider) {
    final labelController = TextEditingController();
    final weightController = TextEditingController();
    final notesController = TextEditingController();
    final chestController = TextEditingController();
    final waistController = TextEditingController();
    final hipsController = TextEditingController();
    final bicepsController = TextEditingController();
    final thighController = TextEditingController();
    final calfController = TextEditingController();
    final neckController = TextEditingController();
    final forearmController = TextEditingController();

    File? selectedImage;
    bool showMeasurements = true;
    bool isLoading = false;
    String? selectedCategory;
    String? selectedPoseCategory;

    final now = DateTime.now();
    final dateLabel =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .58),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          final screenHeight = MediaQuery.sizeOf(ctx).height;
          return AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              height: screenHeight * .965,
              decoration: BoxDecoration(
                color: Zal.canvas,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // Immersive archive header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 14, 8),
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Zal.muted.withValues(alpha: .35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 17),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('BODY JOURNAL',
                                      style: _T.overline.copyWith(
                                        color: Zal.sage,
                                        fontSize: 9,
                                        letterSpacing: 2.1,
                                      )),
                                  const SizedBox(height: 3),
                                  Text('Новая запись',
                                      style: _T.title1.copyWith(
                                        fontSize: 25,
                                        letterSpacing: -1.2,
                                      )),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('# NEW',
                                    style: _T.overline.copyWith(
                                      color: Zal.sage,
                                      fontSize: 10,
                                      letterSpacing: 1.4,
                                    )),
                                const SizedBox(height: 4),
                                Text(dateLabel,
                                    style: _T.caption.copyWith(
                                      color: Zal.muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    )),
                              ],
                            ),
                            const SizedBox(width: 10),
                            _Pressable(
                              onTap: () => Navigator.pop(ctx),
                              scale: .9,
                              haptic: false,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Zal.paper,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.close_rounded,
                                    color: Zal.ink, size: 19),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(height: 1, color: Zal.line.withValues(alpha: .7)),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 17, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('01',
                                  style: _T.number.copyWith(
                                    color: Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text('PHOTO / ОСНОВНОЙ КАДР',
                                    style: _T.overline.copyWith(
                                      color: Zal.muted,
                                      fontSize: 9,
                                      letterSpacing: 1.45,
                                    )),
                              ),
                              Text('ОБЯЗАТЕЛЬНО',
                                  style: _T.overline.copyWith(
                                    color: Zal.rose,
                                    fontSize: 8,
                                    letterSpacing: 1,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _Pressable(
                            onTap: () => _showImageSourcePicker(
                              context,
                                  (source) async {
                                try {
                                  final XFile? image = await _picker.pickImage(
                                    source: source,
                                    imageQuality: 88,
                                    maxWidth: 2200,
                                  );
                                  if (image != null && ctx.mounted) {
                                    setSheetState(
                                            () => selectedImage = File(image.path));
                                  }
                                } catch (e) {
                                  if (!mounted) return;
                                  _showSnack(context, 'Ошибка: $e', Zal.rose,
                                      icon: Icons.error_outline_rounded);
                                }
                              },
                            ),
                            scale: .99,
                            haptic: false,
                            child: AnimatedContainer(
                              duration: _dur(260),
                              height: 264,
                              width: double.infinity,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: Zal.paper,
                                borderRadius: BorderRadius.circular(21),
                              ),
                              child: selectedImage != null
                                  ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(selectedImage!,
                                      fit: BoxFit.cover,
                                      cacheWidth: 1200,
                                      gaplessPlayback: true),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black.withValues(
                                                alpha: .68),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 17,
                                    right: 17,
                                    bottom: 16,
                                    child: Row(
                                      children: [
                                        const Icon(
                                            Icons.verified_rounded,
                                            color: Color(0xFFD4FF83),
                                            size: 19),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text('КАДР ДОБАВЛЕН',
                                              style:
                                              _T.overline.copyWith(
                                                color: Colors.white,
                                                letterSpacing: 1.6,
                                                fontSize: 10,
                                              )),
                                        ),
                                        const Icon(
                                            Icons.swap_horiz_rounded,
                                            color: Colors.white,
                                            size: 19),
                                        const SizedBox(width: 5),
                                        Text('Заменить',
                                            style: _T.caption.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            )),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    top: 13,
                                    right: 13,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: .42),
                                        borderRadius:
                                        BorderRadius.circular(30),
                                      ),
                                      child: Text('PREVIEW',
                                          style: _T.overline.copyWith(
                                            color: Colors.white,
                                            fontSize: 8,
                                            letterSpacing: 1.3,
                                          )),
                                    ),
                                  ),
                                ],
                              )
                                  : Stack(
                                children: [
                                  Positioned(
                                    right: -55,
                                    top: -85,
                                    child: Container(
                                      width: 250,
                                      height: 250,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Zal.sage.withValues(
                                              alpha: .13),
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 5,
                                    bottom: -155,
                                    child: Container(
                                      width: 280,
                                      height: 280,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Zal.sage.withValues(
                                              alpha: .10),
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(21),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                                Icons
                                                    .photo_camera_back_outlined,
                                                color: Zal.sage,
                                                size: 18),
                                            const SizedBox(width: 8),
                                            Text('YOUR PROGRESS, FRAME BY FRAME',
                                                style:
                                                _T.overline.copyWith(
                                                  color: Zal.muted,
                                                  fontSize: 8,
                                                  letterSpacing: 1.1,
                                                )),
                                          ],
                                        ),
                                        const Spacer(),
                                        Row(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Добавьте\nсвой снимок',
                                                style: _T.title1.copyWith(
                                                  fontSize: 29,
                                                  height: 1.02,
                                                  letterSpacing: -1.3,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 62,
                                              height: 62,
                                              decoration: BoxDecoration(
                                                color: Zal.forest,
                                                borderRadius:
                                                BorderRadius.circular(
                                                    20),
                                              ),
                                              child: Icon(
                                                  Icons.add_rounded,
                                                  color: Zal.lime,
                                                  size: 33),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 9),
                                        Text('КАМЕРА  /  ГАЛЕРЕЯ',
                                            style: _T.overline.copyWith(
                                              color: Zal.sage,
                                              fontSize: 9,
                                              letterSpacing: 1.5,
                                            )),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          Row(
                            children: [
                              Text('02',
                                  style: _T.number.copyWith(
                                    color: Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 9),
                              Text('ANGLE / РАКУРС',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 9,
                                    letterSpacing: 1.45,
                                  )),
                              const Spacer(),
                              Text('ВЫБЕРИТЕ ОДИН',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 8,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 82,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _angles.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(width: 9),
                              itemBuilder: (context, index) {
                                final angle = _angles[index];
                                final id = angle['id'] as String;
                                final label = angle['label'] as String;
                                final emoji = angle['emoji'] as String;
                                final active = selectedPoseCategory == id;
                                return _Pressable(
                                  onTap: () => setSheetState(() =>
                                  selectedPoseCategory =
                                  active ? null : id),
                                  scale: .96,
                                  haptic: false,
                                  child: AnimatedContainer(
                                    duration: _dur(180),
                                    width: 91,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: active ? Zal.forest : Zal.paper,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        Text(emoji,
                                            style:
                                            const TextStyle(fontSize: 20)),
                                        const SizedBox(height: 5),
                                        Text(label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _T.caption.copyWith(
                                              color: active
                                                  ? Zal.lime
                                                  : Zal.ink,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            )),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 26),
                          Row(
                            children: [
                              Text('03',
                                  style: _T.number.copyWith(
                                    color: Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 9),
                              Text('RECORD / ДАННЫЕ ЗАПИСИ',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 9,
                                    letterSpacing: 1.35,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildCategorySelector(selectedCategory,
                                  (category) => setSheetState(
                                      () => selectedCategory = category)),
                          const SizedBox(height: 14),
                          _buildFieldGroup([
                            _styledTextField('Подпись', labelController,
                                Icons.label_rounded),
                            _styledTextField('Вес (кг)', weightController,
                                Icons.monitor_weight_outlined,
                                isNumber: true),
                          ]),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Text('04',
                                  style: _T.number.copyWith(
                                    color: Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text('BODY METRICS / ЗАМЕРЫ',
                                    style: _T.overline.copyWith(
                                      color: Zal.muted,
                                      fontSize: 9,
                                      letterSpacing: 1.35,
                                    )),
                              ),
                              Text('СМ',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 8,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 9),
                          _buildMeasurementToggle(
                              showMeasurements, setSheetState),
                          AnimatedSize(
                            duration: _dur(260),
                            curve: Curves.easeInOut,
                            child: showMeasurements
                                ? Padding(
                              padding: const EdgeInsets.only(top: 13),
                              child: _buildFieldGroup([
                                _measurementField('Грудь (см)',
                                    chestController,
                                    Icons.favorite_outline),
                                _measurementField('Талия (см)',
                                    waistController,
                                    Icons.hourglass_empty),
                                _measurementField('Бёдра (см)',
                                    hipsController,
                                    Icons.water_drop_outlined),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _measurementField(
                                          'Бицепс', bicepsController,
                                          Icons.fitness_center),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: _measurementField(
                                          'Предплечье', forearmController,
                                          Icons.fitness_center),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _measurementField(
                                          'Бедро', thighController,
                                          Icons
                                              .airline_seat_legroom_extra),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: _measurementField(
                                          'Икра', calfController,
                                          Icons
                                              .airline_seat_legroom_extra),
                                    ),
                                  ],
                                ),
                                _measurementField('Шея (см)',
                                    neckController,
                                    Icons.panorama_fish_eye),
                              ]),
                            )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Text('05',
                                  style: _T.number.copyWith(
                                    color: Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 9),
                              Text('NOTES / ЗАМЕТКА',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 9,
                                    letterSpacing: 1.35,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 11),
                          _styledTextField('Как проходит прогресс?',
                              notesController, Icons.note_rounded,
                              maxLines: 3),
                        ],
                      ),
                    ),
                  ),
                  // Persistent save action
                  Container(
                    padding: EdgeInsets.fromLTRB(
                        20, 12, 20, 12 + MediaQuery.paddingOf(ctx).bottom),
                    decoration: BoxDecoration(
                      color: Zal.canvas,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .07),
                          blurRadius: 18,
                          offset: const Offset(0, -5),
                        ),
                      ],
                      border: Border(
                        top: BorderSide(
                            color: Zal.line.withValues(alpha: .65)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('BODY JOURNAL',
                                  style: _T.overline.copyWith(
                                    color: Zal.muted,
                                    fontSize: 8,
                                    letterSpacing: 1.3,
                                  )),
                              const SizedBox(height: 3),
                              Text(
                                selectedImage == null
                                    ? 'Добавьте главный кадр'
                                    : 'Запись готова к сохранению',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _T.caption.copyWith(
                                  color: selectedImage == null
                                      ? Zal.muted
                                      : Zal.sage,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _Pressable(
                          onTap: isLoading
                              ? () {}
                              : () async {
                            if (selectedImage == null) {
                              HapticFeedback.mediumImpact();
                              _showSnack(context, 'Выберите фото',
                                  Zal.peach,
                                  icon: Icons.warning_amber_rounded);
                              return;
                            }
                            setSheetState(() => isLoading = true);
                            try {
                              String finalLabel =
                              labelController.text.trim();
                              if (selectedCategory != null &&
                                  selectedCategory!.isNotEmpty) {
                                const categoryMap = {
                                  'progress': '📈 Прогресс',
                                  'workout': '💪 Тренировка',
                                  'measurement': '📏 Замер',
                                };
                                final prefix =
                                    categoryMap[selectedCategory] ?? '';
                                if (prefix.isNotEmpty) {
                                  finalLabel = finalLabel.isNotEmpty
                                      ? '$prefix: $finalLabel'
                                      : prefix;
                                }
                              }

                              await provider.addPhoto(
                                imageUrl: selectedImage!.path,
                                label: finalLabel.isNotEmpty
                                    ? finalLabel
                                    : null,
                                weight: _parse(weightController.text),
                                notes: notesController.text.isNotEmpty
                                    ? notesController.text
                                    : null,
                                chest: _parse(chestController.text),
                                waist: _parse(waistController.text),
                                hips: _parse(hipsController.text),
                                biceps: _parse(bicepsController.text),
                                thigh: _parse(thighController.text),
                                calf: _parse(calfController.text),
                                neck: _parse(neckController.text),
                                forearm: _parse(forearmController.text),
                                poseCategory: selectedPoseCategory,
                              );

                              _scaleController.forward(from: 0.0);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (!mounted) return;
                              _showSnack(this.context, 'Фото добавлено! 📸',
                                  Zal.sage,
                                  icon: Icons.check_circle_rounded);
                            } catch (e) {
                              if (ctx.mounted) {
                                setSheetState(() => isLoading = false);
                              }
                              if (!mounted) return;
                              _showSnack(this.context, 'Ошибка: $e',
                                  Zal.rose,
                                  icon: Icons.error_outline_rounded);
                            }
                          },
                          scale: .97,
                          haptic: false,
                          child: AnimatedContainer(
                            duration: _dur(180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 15),
                            decoration: BoxDecoration(
                              color: Zal.forest,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Zal.forest.withValues(alpha: .2),
                                  blurRadius: 16,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: isLoading
                                ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Zal.lime,
                              ),
                            )
                                : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('СОХРАНИТЬ СНИМОК',
                                    style: _T.overline.copyWith(
                                      color: Zal.lime,
                                      fontSize: 10,
                                      letterSpacing: 1.2,
                                    )),
                                const SizedBox(width: 9),
                                Icon(Icons.arrow_forward_rounded,
                                    color: Zal.lime, size: 17),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      labelController.dispose();
      weightController.dispose();
      notesController.dispose();
      chestController.dispose();
      waistController.dispose();
      hipsController.dispose();
      bicepsController.dispose();
      thighController.dispose();
      calfController.dispose();
      neckController.dispose();
      forearmController.dispose();
    });
  }

  // =====================================================================
  // EDIT PHOTO — BOTTOM SHEET
  // =====================================================================

  void _showEditPhotoSheet(
      BuildContext context,
      FitnessPhoto photo,
      FitnessProvider provider) {
    final labelController =
    TextEditingController(text: photo.label);
    final weightController = TextEditingController(
        text: photo.weight?.toString() ?? '');
    final notesController =
    TextEditingController(text: photo.notes);
    final chestController = TextEditingController(
        text: photo.chest?.toString() ?? '');
    final waistController = TextEditingController(
        text: photo.waist?.toString() ?? '');
    final hipsController = TextEditingController(
        text: photo.hips?.toString() ?? '');
    final bicepsController = TextEditingController(
        text: photo.biceps?.toString() ?? '');
    final thighController = TextEditingController(
        text: photo.thigh?.toString() ?? '');
    final calfController = TextEditingController(
        text: photo.calf?.toString() ?? '');
    final neckController = TextEditingController(
        text: photo.neck?.toString() ?? '');
    final forearmController = TextEditingController(
        text: photo.forearm?.toString() ?? '');

    bool showMeasurements = photo.measurementsCount > 0;
    bool isLoading = false;
    String? selectedPoseCategory = photo.poseCategory;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Zal.ink.withValues(alpha: .32),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.94,
            ),
            padding: EdgeInsets.only(bottom: bottomInset),
            decoration: BoxDecoration(
              color: Zal.canvas,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 9, 18, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const _SheetHandle(),
                    const SizedBox(height: 13),
                    _buildDialogHeader(
                      icon: Icons.tune_rounded,
                      title: 'Детали снимка',
                      subtitle: 'Обновите параметры этого кадра',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 130,
                      width: double.infinity,
                      decoration: _surface(
                          radius: 14, color: Zal.paperAlt),
                      clipBehavior: Clip.antiAlias,
                      child: _PhotoImage(
                          path: photo.imageUrl,
                          fit: BoxFit.contain,
                          cachePx: 720),
                    ),
                    const SizedBox(height: 18),
                    _buildAngleSelector(
                        selectedPoseCategory, (a) {
                      setSheetState(
                              () => selectedPoseCategory = a);
                    }),
                    const SizedBox(height: 16),
                    _buildFieldGroup([
                      _styledTextField('Подпись',
                          labelController, Icons.label_rounded),
                      _styledTextField('Вес (кг)',
                          weightController,
                          Icons.monitor_weight_outlined,
                          isNumber: true),
                    ]),
                    const SizedBox(height: 16),
                    _buildMeasurementToggle(
                        showMeasurements, setSheetState),
                    AnimatedSize(
                      duration: _dur(300),
                      curve: Curves.easeInOut,
                      child: showMeasurements
                          ? Padding(
                        padding:
                        const EdgeInsets.only(top: 16),
                        child: _buildFieldGroup([
                          _measurementField('Грудь (см)',
                              chestController,
                              Icons.favorite_outline),
                          _measurementField('Талия (см)',
                              waistController,
                              Icons.hourglass_empty),
                          _measurementField('Бёдра (см)',
                              hipsController,
                              Icons.water_drop_outlined),
                          Row(children: [
                            Expanded(
                                child: _measurementField(
                                    'Бицепс',
                                    bicepsController,
                                    Icons.fitness_center)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _measurementField(
                                    'Предплечье',
                                    forearmController,
                                    Icons.fitness_center)),
                          ]),
                          Row(children: [
                            Expanded(
                                child: _measurementField(
                                    'Бедро',
                                    thighController,
                                    Icons
                                        .airline_seat_legroom_extra)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _measurementField(
                                    'Икра',
                                    calfController,
                                    Icons
                                        .airline_seat_legroom_extra)),
                          ]),
                          _measurementField('Шея (см)',
                              neckController,
                              Icons.panorama_fish_eye),
                        ]),
                      )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 16),
                    _styledTextField(
                        'Заметки', notesController,
                        Icons.note_rounded,
                        maxLines: 2),
                    const SizedBox(height: 22),
                    _buildDialogActions(
                      isLoading: isLoading,
                      onCancel: () => Navigator.pop(ctx),
                      onConfirm: () async {
                        setSheetState(() => isLoading = true);
                        try {
                          final updated = photo.copyWith(
                            label: labelController
                                .text.isNotEmpty
                                ? labelController.text
                                : null,
                            weight: _parse(
                                weightController.text),
                            notes: notesController
                                .text.isNotEmpty
                                ? notesController.text
                                : null,
                            chest: _parse(
                                chestController.text),
                            waist: _parse(
                                waistController.text),
                            hips: _parse(
                                hipsController.text),
                            biceps: _parse(
                                bicepsController.text),
                            thigh: _parse(
                                thighController.text),
                            calf: _parse(
                                calfController.text),
                            neck: _parse(
                                neckController.text),
                            forearm: _parse(
                                forearmController.text),
                            clearChest: chestController
                                .text
                                .isEmpty,
                            clearWaist: waistController
                                .text
                                .isEmpty,
                            clearHips: hipsController
                                .text
                                .isEmpty,
                            clearBiceps: bicepsController
                                .text
                                .isEmpty,
                            clearThigh: thighController
                                .text
                                .isEmpty,
                            clearCalf: calfController
                                .text
                                .isEmpty,
                            clearNeck: neckController
                                .text
                                .isEmpty,
                            clearForearm: forearmController
                                .text
                                .isEmpty,
                            poseCategory:
                            selectedPoseCategory,
                            clearPoseCategory:
                            selectedPoseCategory ==
                                null,
                          );

                          await provider.updatePhoto(updated);
                          _scaleController.forward(
                              from: 0.0);
                          if (ctx.mounted)
                            Navigator.pop(ctx);
                          if (!mounted) return;
                          _showSnack(this.context,
                              'Фото обновлено! ✨', Zal.sage,
                              icon:
                              Icons.check_circle_rounded);
                        } catch (e) {
                          if (ctx.mounted)
                            setSheetState(
                                    () => isLoading = false);
                          if (!mounted) return;
                          _showSnack(
                              this.context, 'Ошибка: $e',
                              Zal.rose,
                              icon:
                              Icons.error_outline_rounded);
                        }
                      },
                      confirmLabel: 'Сохранить',
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      labelController.dispose();
      weightController.dispose();
      notesController.dispose();
      chestController.dispose();
      waistController.dispose();
      hipsController.dispose();
      bicepsController.dispose();
      thighController.dispose();
      calfController.dispose();
      neckController.dispose();
      forearmController.dispose();
    });
  }

  double? _parse(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  // =====================================================================
  // SHARED DIALOG PIECES
  // =====================================================================

  Widget _buildAngleSelector(
      String? selected,
      ValueChanged<String?> onSelect,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Diamond(size: 4, color: Zal.sage),
            const SizedBox(width: 7),
            Text('РАКУРС',
                style: _T.overline.copyWith(
                    fontSize: 9, color: Zal.sage)),
            const SizedBox(width: 9),
            Expanded(child: Container(height: 1, color: Zal.line)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _angles.map((a) {
            final id = a['id'] as String;
            final label = a['label'] as String;
            final emoji = a['emoji'] as String;
            final isSelected = selected == id;

            return _Pressable(
              onTap: () =>
                  onSelect(isSelected ? null : id),
              scale: 0.96,
              haptic: false,
              child: AnimatedContainer(
                duration: _dur(200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Zal.forest.withValues(alpha: .1)
                      : Zal.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? Zal.forest.withValues(alpha: .5)
                        : Zal.line,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji,
                        style:
                        const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: _T.caption.copyWith(
                        color: isSelected
                            ? Zal.forest
                            : Zal.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDialogHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: Zal.sage),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _T.title2.copyWith(
                  fontSize: 19,
                  letterSpacing: -.65,
                )),
                const SizedBox(height: 2),
                Text(subtitle, style: _T.caption.copyWith(
                  fontSize: 11,
                  height: 1.25,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker({
    required File? selectedImage,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      scale: 0.985,
      haptic: false,
      child: AnimatedContainer(
        duration: _dur(280),
        height: selectedImage == null ? 194 : 226,
        decoration: BoxDecoration(
          color: Zal.paperAlt,
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: selectedImage != null
            ? Stack(
          fit: StackFit.expand,
          children: [
            Image.file(selectedImage,
                fit: BoxFit.cover, cacheWidth: 1000,
                gaplessPlayback: true),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .02),
                      Colors.transparent,
                      Colors.black.withValues(alpha: .62),
                    ],
                    stops: const [0, .42, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16, right: 16, bottom: 14,
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Color(0xFFD4FF83), size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('СНИМОК ВЫБРАН',
                        style: _T.overline.copyWith(
                          color: Colors.white,
                          fontSize: 10, letterSpacing: 1.5,
                        )),
                  ),
                  const Icon(Icons.swap_horiz_rounded,
                      color: Colors.white, size: 19),
                  const SizedBox(width: 5),
                  Text('Заменить',
                      style: _T.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      )),
                ],
              ),
            ),
            Positioned(
              top: 12, right: 12,
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .38),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
          ],
        )
            : Stack(
          children: [
            Positioned(
              right: -24, top: -38,
              child: Container(
                width: 170, height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Zal.sage.withValues(alpha: .12),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12, bottom: -64,
              child: Container(
                width: 190, height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Zal.sage.withValues(alpha: .10),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 17, 19, 17),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: Zal.sage.withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('PHOTO INPUT',
                              style: _T.overline.copyWith(
                                color: Zal.sage,
                                fontSize: 8, letterSpacing: 1.5,
                              )),
                        ),
                        const SizedBox(height: 13),
                        Text('Добавить\nфотографию',
                            style: _T.title2.copyWith(
                              fontSize: 23, height: 1.02,
                              letterSpacing: -.8,
                            )),
                        const SizedBox(height: 8),
                        Text('Камера  ·  Галерея',
                            style: _T.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 82, height: 82,
                    decoration: BoxDecoration(
                      color: Zal.forest,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Zal.forest.withValues(alpha: .18),
                          blurRadius: 22,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: Icon(Icons.add_a_photo_rounded,
                        color: Zal.lime, size: 31),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                height: 3,
                color: Zal.sage.withValues(alpha: .55),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Zal.paperAlt.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _buildMeasurementToggle(
      bool showMeasurements, StateSetter setSheetState) {
    return _Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        setSheetState(
                () => showMeasurements = !showMeasurements);
      },
      scale: 0.98,
      haptic: false,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: showMeasurements
              ? Zal.peachSoft
              : Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: showMeasurements
                ? Zal.peach.withValues(alpha: .40)
                : Zal.line,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: _dur(300),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: showMeasurements
                    ? Zal.peach
                    : Zal.paperAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: showMeasurements
                      ? Zal.peach
                      : Zal.line,
                ),
              ),
              child: Icon(Icons.straighten_rounded,
                  color: showMeasurements
                      ? Zal.paper
                      : Zal.muted,
                  size: 19),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text('Обхваты тела',
                      style: _T.headline.copyWith(
                          fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                      showMeasurements
                          ? 'Скрыть измерения'
                          : 'Добавить измерения',
                      style: _T.caption.copyWith(
                          fontSize: 11)),
                ],
              ),
            ),
            AnimatedRotation(
              duration: _dur(300),
              turns: showMeasurements ? 0.5 : 0,
              child: Icon(Icons.expand_more_rounded,
                  color: Zal.muted, size: 24),
            ),
          ],
        ),
      ),
    );
  }

  Widget _styledTextField(
      String label,
      TextEditingController controller,
      IconData icon,
      {bool isNumber = false, int maxLines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(
          decimal: true)
          : TextInputType.text,
      maxLines: maxLines,
      textCapitalization: isNumber
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      style: _T.body.copyWith(
          color: Zal.ink,
          fontWeight: FontWeight.w600,
          height: 1.4),
      cursorColor: Zal.sage,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Zal.sage, size: 19),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        filled: true,
        fillColor: Zal.paper,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        labelStyle: _T.caption,
        floatingLabelStyle: _T.caption.copyWith(
            color: Zal.sage, fontWeight: FontWeight.w800),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Zal.line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            BorderSide(color: Zal.sage, width: 1.4)),
      ),
    );
  }

  Widget _measurementField(
      String label,
      TextEditingController controller,
      IconData icon) {
    return TextField(
      controller: controller,
      keyboardType:
      const TextInputType.numberWithOptions(decimal: true),
      style:
      _T.number.copyWith(color: Zal.ink, fontSize: 13),
      cursorColor: Zal.sage,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Zal.sage, size: 17),
        prefixIconConstraints:
        const BoxConstraints(minWidth: 34, minHeight: 30),
        labelStyle: _T.caption.copyWith(fontSize: 11),
        floatingLabelStyle: _T.caption.copyWith(
            color: Zal.sage, fontWeight: FontWeight.w800),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 10, vertical: 10),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        filled: true,
        fillColor: Zal.paper,
        isDense: true,
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Zal.line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
            BorderSide(color: Zal.sage, width: 1.4)),
      ),
    );
  }

  Widget _buildDialogActions({
    required bool isLoading,
    required VoidCallback onCancel,
    required VoidCallback onConfirm,
    required String confirmLabel,
  }) {
    return Row(
      children: [
        Expanded(
          child: _Pressable(
            onTap: isLoading ? () {} : onCancel,
            scale: 0.96,
            haptic: false,
            child: Container(
              padding:
              const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Zal.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Zal.line),
              ),
              child: Text('Отмена',
                  style: _T.headline.copyWith(
                      color: Zal.muted, fontSize: 13)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: _Pressable(
            onTap: isLoading ? () {} : onConfirm,
            scale: 0.96,
            haptic: false,
            child: Container(
              padding:
              const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Zal.forest,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Zal.sage.withValues(alpha: .24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: isLoading
                  ? SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Zal.lime),
              )
                  : Text(confirmLabel,
                  style: _T.headline.copyWith(
                      color: Zal.lime, fontSize: 13)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector(
      String? selected, ValueChanged<String> onSelect) {
    const categories = [
      {
        'id': 'progress',
        'label': 'Прогресс',
        'color': Color(0xFF5C9975),
        'emoji': '📈'
      },
      {
        'id': 'workout',
        'label': 'Тренировка',
        'color': Color(0xFFC98760),
        'emoji': '💪'
      },
      {
        'id': 'measurement',
        'label': 'Замер',
        'color': Color(0xFF7296C6),
        'emoji': '📏'
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Diamond(size: 4, color: Zal.gold),
            const SizedBox(width: 7),
            Text('КАТЕГОРИЯ',
                style: _T.overline.copyWith(
                    fontSize: 9, color: Zal.sage)),
            const SizedBox(width: 9),
            Expanded(
                child: Container(height: 1, color: Zal.line)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories.map((cat) {
            final isSelected = selected == cat['id'];
            final color = cat['color'] as Color;
            final emoji = cat['emoji'] as String;
            final label = cat['label'] as String;
            final id = cat['id'] as String;
            final accent = _inkAccent(color);

            return _Pressable(
              onTap: () =>
                  onSelect(isSelected ? '' : id),
              scale: 0.96,
              haptic: false,
              child: AnimatedContainer(
                duration: _dur(200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: .16)
                      : Zal.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? accent.withValues(alpha: .45)
                        : Zal.line,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji,
                        style:
                        const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(label,
                        style: _T.caption.copyWith(
                            color: isSelected
                                ? accent
                                : Zal.ink,
                            fontWeight: FontWeight.w800)),
                    if (isSelected)
                      Padding(
                        padding:
                        const EdgeInsets.only(left: 4),
                        child: Icon(Icons.check_rounded,
                            size: 15, color: accent),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // =====================================================================
  // IMAGE SOURCE PICKER
  // =====================================================================

  void _showImageSourcePicker(
      BuildContext context, ValueChanged<ImageSource> onPick) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: Zal.canvas,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 16),
              Text('Выберите источник',
                  style:
                  _T.title2.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _Ornament(width: 30, color: Zal.sage),
              const SizedBox(height: 14),
              _sourceTile(
                icon: Icons.camera_alt_rounded,
                color: Zal.peach,
                title: 'Камера',
                subtitle: 'Сделать новое фото',
                onTap: () {
                  Navigator.pop(ctx);
                  onPick(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
              _sourceTile(
                icon: Icons.photo_library_rounded,
                color: Zal.blue,
                title: 'Галерея',
                subtitle: 'Выбрать из сохранённых',
                onTap: () {
                  Navigator.pop(ctx);
                  onPick(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      scale: 0.98,
      haptic: false,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: _surface(radius: 14, shadow: false),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: _T.headline.copyWith(
                          fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: _T.caption),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Zal.muted, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // DELETE CONFIRM
  // =====================================================================

  void _confirmDeletePhoto(
      BuildContext context,
      FitnessPhoto photo,
      FitnessProvider provider) {
    showDialog<void>(
      context: context,
      barrierColor: Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding:
        const EdgeInsets.symmetric(horizontal: 40),
        child: Container(
          decoration: BoxDecoration(
            color: Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Zal.line),
            boxShadow: [
              BoxShadow(
                color: Zal.forest.withValues(alpha: .12),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    20, 20, 20, 16),
                child: Column(
                  children: [
                    _Diamond(size: 5, color: Zal.gold),
                    const SizedBox(height: 12),
                    Text('Удалить фото?',
                        style: _T.title2.copyWith(
                            fontSize: 17)),
                    const SizedBox(height: 6),
                    Text('Фото будет удалено безвозвратно',
                        textAlign: TextAlign.center,
                        style: _T.caption.copyWith(
                            height: 1.45)),
                  ],
                ),
              ),
              Container(height: 1, color: Zal.line),
              Row(
                children: [
                  Expanded(
                    child: _Pressable(
                      onTap: () => Navigator.pop(ctx),
                      scale: 0.96,
                      haptic: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 14),
                        alignment: Alignment.center,
                        child: Text('Отмена',
                            style: _T.headline.copyWith(
                                fontSize: 14,
                                color: Zal.muted)),
                      ),
                    ),
                  ),
                  Container(
                      width: 1,
                      height: 49,
                      color: Zal.line),
                  Expanded(
                    child: _Pressable(
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        await provider.deletePhoto(
                            photo.id);
                        try {
                          final file =
                          File(photo.imageUrl);
                          if (await file.exists())
                            await file.delete();
                        } catch (_) {}
                        if (ctx.mounted)
                          Navigator.pop(ctx);
                      },
                      scale: 0.96,
                      haptic: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 14),
                        alignment: Alignment.center,
                        child: Text('Удалить',
                            style: _T.headline.copyWith(
                                fontSize: 14,
                                color: Zal.rose)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // HELPERS
  // =====================================================================

  void _showSnack(BuildContext context, String text,
      Color color,
      {IconData? icon}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Text(text,
                    style: GoogleFonts.inter(
                        color: Zal.ink,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          backgroundColor: Zal.paper,
          behavior: SnackBarBehavior.floating,
          elevation: 2,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: color.withValues(alpha: .35)),
          ),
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatDateShort(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]}';
  }

  String _getDaysBetween(DateTime start, DateTime end) {
    final days = end.difference(start).inDays;
    if (days < 30) return '$days дн.';
    if (days < 365) return '${(days / 30).round()} мес.';
    return '${_fmtDecimal(days / 365, 1)} г.';
  }
}

// ==================== ROUND BUTTON ====================

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Zal.paper,
        shape: CircleBorder(
          side: BorderSide(
              color: Zal.sage.withValues(alpha: .32)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child:
            Icon(icon, color: Zal.forest, size: 20),
          ),
        ),
      ),
    );
  }
}

// ==================== HELPER CLASSES ====================

class FilterOption {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  const FilterOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });
}

class _MeasurementItem {
  final String name;
  final String unit;
  final double? before;
  final double? after;
  final bool isWeight;
  final bool smallerIsBetter;

  String get icon {
    if (isWeight) return '⚖️';
    if (name == 'Грудь') return '👕';
    if (name == 'Талия') return '⏳';
    if (name == 'Бёдра') return '👖';
    if (name == 'Бицепс') return '💪';
    if (name == 'Бедро') return '🦵';
    if (name == 'Икра') return '🦵';
    if (name == 'Шея') return '👔';
    if (name == 'Предплечье') return '💪';
    return '📏';
  }

  _MeasurementItem(
      this.name, this.unit, this.before, this.after,
      {this.isWeight = false,
        this.smallerIsBetter = false});
}

class _HalfClipper extends CustomClipper<Rect> {
  final double position;
  _HalfClipper(this.position);

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, size.width * position, size.height);

  @override
  bool shouldReclip(_HalfClipper oldClipper) =>
      oldClipper.position != position;
}
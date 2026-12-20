// features/fitness/database/ui/screens/photo_comparison_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION
// Тот же дизайн-язык, что и DayFeedScreen: палитра _Zal, бумага,
// хайрлайны, орнаменты, Manrope (заголовки/цифры) + Inter (капс).
// Вся функциональность исходного экрана сохранена полностью.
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

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — эталон DayFeedScreen (light editorial)
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);

  static const ink = Color(0xFF202720);
  static const inkSoft = Color(0xFF4C564C);
  static const muted = Color(0xFF858D83);

  static const line = Color(0xFFE2E6DE);
  static const lineStrong = Color(0xFFCFD6CB);

  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);

  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF7E9EA);

  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF6EBE2);

  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EFF8);

  static const yellow = Color(0xFFC49B42);
  static const track = Color(0xFFE9ECE6);
  static const gold = Color(0xFFB98A3E);
  static const shadow = Color(0xFF344333);
}

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
      fontSize: 24,
      fontWeight: FontWeight.w900,
      letterSpacing: -0.8,
      color: _Zal.ink);
  static TextStyle title2 = GoogleFonts.manrope(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: _Zal.ink);
  static TextStyle headline = GoogleFonts.manrope(
      fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink);
  static TextStyle body = GoogleFonts.inter(
      fontSize: 14, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle caption = GoogleFonts.inter(
      fontSize: 12, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle overline = GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
      color: _Zal.muted);
  static TextStyle number = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()]);
}

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String _signed(double v, {int digits = 1}) {
  final sign = v > 0 ? '+' : (v < 0 ? '−' : '');
  return '$sign${_fmtDecimal(v.abs(), digits)}';
}

/// Яркий акцент не читается на бумаге как текст — притягиваем к лесному.
Color _inkAccent(Color c) => Color.lerp(c, _Zal.forest, .35)!;

Color _onColor(Color c) =>
    ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? _Zal.paper
        : _Zal.forest;

BoxDecoration _surface({
  Color color = _Zal.paper,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : color,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: _Zal.shadow.withValues(alpha: .045),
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

  const _Diamond({this.size = 4, this.color = _Zal.gold});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color color;

  const _Ornament({this.width = 24, this.color = _Zal.sage});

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
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        color: _Zal.line,
        borderRadius: BorderRadius.circular(5),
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
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

/// Единая загрузка фото: без existsSync в build и с ограничением декода.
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
      color: _Zal.paperAlt,
      child: Center(
        child: Icon(Icons.image_rounded, size: iconSize, color: _Zal.muted),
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
  bool _reduceMotion = false;

  final List<FilterOption> _filterOptions = const [
    FilterOption(
      id: 'all',
      label: 'Все фото',
      icon: Icons.grid_view_rounded,
      color: _Zal.muted,
    ),
    FilterOption(
      id: 'progress',
      label: 'Прогресс',
      icon: Icons.trending_up_rounded,
      color: _Zal.sage,
    ),
    FilterOption(
      id: 'workout',
      label: 'Тренировки',
      icon: Icons.fitness_center_rounded,
      color: _Zal.peach,
    ),
    FilterOption(
      id: 'measurements',
      label: 'Замеры',
      icon: Icons.straighten_rounded,
      color: _Zal.blue,
    ),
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
    final provider = context.watch<FitnessProvider>();
    final photos = provider.photos;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        appBar: _buildAppBar(provider),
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
      backgroundColor: _Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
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
                color: _Zal.peachSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _Zal.peach.withValues(alpha: .28)),
              ),
              child: const Icon(Icons.photo_camera_rounded,
                  color: _Zal.peach, size: 17),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              _isCompareMode ? 'Сравнение' : 'Фотоотчёты',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _T.headline.copyWith(fontSize: 16),
            ),
          ),
          if (!_isCompareMode && photos.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _Zal.sageSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${photos.length}',
                style: _T.number.copyWith(fontSize: 11, color: _Zal.sage),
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
                  color: _Zal.lime,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _Zal.sage.withValues(alpha: .35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.compare_rounded,
                        size: 14, color: _Zal.forest),
                    const SizedBox(width: 6),
                    Text(
                      'Сравнить',
                      style: _T.caption.copyWith(
                        color: _Zal.forest,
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
              color: _Zal.shadow.withValues(alpha: .18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: _Zal.sage.withValues(alpha: .22),
              blurRadius: 22,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showAddPhotoDialog(context, provider);
          },
          backgroundColor: _Zal.forest,
          foregroundColor: _Zal.lime,
          elevation: 0,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_a_photo_rounded, size: 25),
        ),
      ),
    );
  }

  // =====================================================================
  // GALLERY
  // =====================================================================

  Widget _buildGalleryView(
      List<FitnessPhoto> photos,
      FitnessProvider provider,
      ) {
    final filteredPhotos = _applyFilter(photos);

    if (photos.isEmpty) return _buildEmptyState(provider);

    return Column(
      children: [
        if (!_isCompareMode) _buildBeautifulFilterBar(photos),
        if (_isCompareMode) _buildCompareInfoBanner(),
        Expanded(
          child: filteredPhotos.isEmpty
              ? _buildEmptyFilterState()
              : GridView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(18),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.75,
            ),
            itemCount: filteredPhotos.length,
            itemBuilder: (context, index) {
              final photo = filteredPhotos[index];
              final realIndex = photos.indexOf(photo);
              final isSelected = _selectedPhotoIndex1 == realIndex ||
                  _selectedPhotoIndex2 == realIndex;
              final selectionNumber = _selectedPhotoIndex1 == realIndex
                  ? 1
                  : _selectedPhotoIndex2 == realIndex
                  ? 2
                  : null;

              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: _Pressable(
                    onTap: () => _handlePhotoTap(realIndex, provider),
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      _showPhotoOptions(context, photo, provider);
                    },
                    child: _buildPhotoCard(
                        photo, isSelected, selectionNumber),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // FILTER BAR
  // =====================================================================

  Widget _buildBeautifulFilterBar(List<FitnessPhoto> photos) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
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
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? filter.color.withValues(alpha: .16)
                    : _Zal.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive
                      ? accent.withValues(alpha: .45)
                      : _Zal.line,
                ),
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: filter.color.withValues(alpha: .16),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(filter.icon,
                      color: isActive ? accent : _Zal.muted, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    filter.label,
                    style: _T.caption.copyWith(
                      color: isActive ? accent : _Zal.inkSoft,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (filter.id != 'all') ...[
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: _T.number.copyWith(
                        fontSize: 11,
                        color: isActive ? accent : _Zal.muted,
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

  int _getFilteredCount(List<FitnessPhoto> photos, String filterId) =>
      _applyFilterWithId(photos, filterId).length;

  List<FitnessPhoto> _applyFilter(List<FitnessPhoto> photos) =>
      _applyFilterWithId(photos, _selectedFilter);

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
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: _Zal.sage.withValues(alpha: .5),
            radius: 22,
          ),
          child: Container(
            width: double.infinity,
            padding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    shape: BoxShape.circle,
                    border:
                    Border.all(color: _Zal.sage.withValues(alpha: .22)),
                  ),
                  child: const Icon(Icons.filter_alt_rounded,
                      size: 32, color: _Zal.sage),
                ),
                const SizedBox(height: 16),
                Text(
                  'Нет фото в этой категории',
                  textAlign: TextAlign.center,
                  style: _T.headline.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 9),
                const _Ornament(width: 26),
                const SizedBox(height: 10),
                Text('Попробуйте выбрать другой фильтр',
                    style: _T.caption),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompareInfoBanner() {
    final ready =
        _selectedPhotoIndex1 != null && _selectedPhotoIndex2 != null;

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      decoration: BoxDecoration(
        color: _Zal.peachSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.peach.withValues(alpha: .28)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: _Zal.peach, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _selectedPhotoIndex1 == null
                  ? '👆 Выберите первое фото'
                  : _selectedPhotoIndex2 == null
                  ? '👆 Выберите второе фото для сравнения'
                  : '✅ Готово! Нажмите на фото для просмотра',
              style: _T.caption.copyWith(
                color: _inkAccent(_Zal.peach),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (ready)
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _Zal.lime,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _Zal.sage.withValues(alpha: .35)),
              ),
              child: Text(
                '2/2',
                style: _T.number.copyWith(color: _Zal.forest, fontSize: 10),
              ),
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? _Zal.sage : _Zal.line,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? _Zal.sage.withValues(alpha: .22)
                : _Zal.shadow.withValues(alpha: .05),
            blurRadius: isSelected ? 16 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isSelected ? 16 : 17),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PhotoImage(path: photo.imageUrl, cachePx: 360, iconSize: 30),

            // Скрим только поверх фото — текст остаётся читаемым.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xCC1B241C), Colors.transparent],
                  stops: [0.0, 0.5],
                ),
              ),
            ),

            if (selectionNumber != null)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _Zal.lime,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.forest, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      '$selectionNumber',
                      style: _T.number
                          .copyWith(fontSize: 12, color: _Zal.forest),
                    ),
                  ),
                ),
              ),

            if (photo.label != null && photo.label!.isNotEmpty)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 82),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .42),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .18)),
                  ),
                  child: Text(
                    photo.label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _T.caption.copyWith(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatDateShort(photo.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _T.number
                                .copyWith(fontSize: 10.5, color: Colors.white),
                          ),
                          if (photo.weight != null)
                            Text(
                              '⚖️ ${_fmtDecimal(photo.weight!, 1)} кг',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _T.caption.copyWith(
                                color: Colors.white.withValues(alpha: .82),
                                fontSize: 9.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (photo.measurementsCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: _Zal.blue,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '📏 ${photo.measurementsCount}',
                          style: _T.number
                              .copyWith(fontSize: 9.5, color: Colors.white),
                        ),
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
            color: _Zal.sage.withValues(alpha: .55),
            radius: 24,
          ),
          child: Container(
            width: double.infinity,
            padding:
            const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    shape: BoxShape.circle,
                    border:
                    Border.all(color: _Zal.sage.withValues(alpha: .22)),
                  ),
                  child: const Icon(Icons.photo_camera_rounded,
                      size: 44, color: _Zal.sage),
                ),
                const SizedBox(height: 20),
                Text('ФОТОАРХИВ',
                    style: _T.overline.copyWith(color: _Zal.sage, fontSize: 9)),
                const SizedBox(height: 6),
                Text('Нет фотографий',
                    style: _T.title2.copyWith(fontSize: 19)),
                const SizedBox(height: 10),
                const _Ornament(width: 30),
                const SizedBox(height: 12),
                Text(
                  'Добавьте фото, чтобы отслеживать\nвизуальный прогресс',
                  textAlign: TextAlign.center,
                  style: _T.body.copyWith(fontSize: 12.5, height: 1.5),
                ),
                const SizedBox(height: 24),
                _Pressable(
                  onTap: () => _showAddPhotoDialog(context, provider),
                  scale: 0.96,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: _Zal.forest,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.sage.withValues(alpha: .25),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_a_photo_rounded,
                            color: _Zal.lime, size: 19),
                        const SizedBox(width: 8),
                        Text(
                          'Добавить первое фото',
                          style: _T.headline
                              .copyWith(color: _Zal.lime, fontSize: 13),
                        ),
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
  // COMPARE VIEW
  // =====================================================================

  Widget _buildCompareView(List<FitnessPhoto> photos) {
    if (_selectedPhotoIndex1 == null || _selectedPhotoIndex2 == null) {
      return _buildGalleryView(photos, context.read<FitnessProvider>());
    }

    final photo1 = photos[_selectedPhotoIndex1!];
    final photo2 = photos[_selectedPhotoIndex2!];
    final sorted = [photo1, photo2]..sort((a, b) => a.date.compareTo(b.date));
    final beforePhoto = sorted[0];
    final afterPhoto = sorted[1];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: _surface(radius: 22),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildCompareInfoChip('ДО', beforePhoto, true),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: _Zal.lime,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: _Zal.sage.withValues(alpha: .35)),
                        ),
                        child: Text(
                          '⏳ ${_getDaysBetween(beforePhoto.date, afterPhoto.date)}',
                          style: _T.number
                              .copyWith(color: _Zal.forest, fontSize: 12),
                        ),
                      ),
                      const Spacer(),
                      _buildCompareInfoChip('ПОСЛЕ', afterPhoto, false),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _Ornament(width: 34),
                ],
              ),
            ),
          ),
          _buildCompareImages(beforePhoto, afterPhoto),
          const SizedBox(height: 18),
          _buildMeasurementsComparison(beforePhoto, afterPhoto),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildCompareInfoChip(
      String label,
      FitnessPhoto photo,
      bool isBefore,
      ) {
    final color = isBefore ? _Zal.peach : _Zal.sage;
    final soft = isBefore ? _Zal.peachSoft : _Zal.sageSoft;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: .30)),
          ),
          child: Text(
            label,
            style: _T.overline
                .copyWith(fontSize: 9, color: color, letterSpacing: 1.0),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _formatDateShort(photo.date),
          style: _T.number.copyWith(fontSize: 11.5, color: _Zal.muted),
        ),
        if (photo.weight != null)
          Text(
            '${_fmtDecimal(photo.weight!, 1)} кг',
            style: _T.number.copyWith(fontSize: 14, color: _Zal.ink),
          ),
      ],
    );
  }

  Widget _buildCompareImages(FitnessPhoto before, FitnessPhoto after) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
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
            child: _buildCompareImageContainer(before, 'ДО', _Zal.peach),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: 2,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(1),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_Zal.peach, _Zal.sage],
              ),
            ),
          ),
          Expanded(
            child: _buildCompareImageContainer(after, 'ПОСЛЕ', _Zal.sage),
          ),
        ],
      ),
    );
  }

  Widget _buildCompareImageContainer(
      FitnessPhoto photo,
      String label,
      Color borderColor,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor.withValues(alpha: .55), width: 2),
        boxShadow: [
          BoxShadow(
            color: _Zal.shadow.withValues(alpha: .06),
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
            const ColoredBox(color: _Zal.paperAlt),
            _PhotoImage(
              path: photo.imageUrl,
              fit: BoxFit.contain,
              cachePx: 900,
            ),
            Positioned(
              top: 10,
              left: 10,
              child: _photoLabelChip(label, borderColor),
            ),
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
                  child: Text(
                    '📏 ${photo.measurementsCount}',
                    style: _T.number.copyWith(
                        color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _photoLabelChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                  color: _Zal.sage,
                  alignment: Alignment.topRight,
                ),
                ClipRect(
                  clipper: _HalfClipper(_sliderPosition),
                  child: _buildSliderLayer(
                    photo: before,
                    label: 'ДО',
                    color: _Zal.peach,
                    alignment: Alignment.topLeft,
                  ),
                ),
                Positioned(
                  left: constraints.maxWidth * _sliderPosition - 2,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_Zal.peach, _Zal.sage],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.shadow.withValues(alpha: .25),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: constraints.maxWidth * _sliderPosition - 22,
                  top: constraints.maxHeight / 2 - 22,
                  child: AnimatedContainer(
                    duration: _dur(140),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _Zal.forest,
                      shape: BoxShape.circle,
                      border: Border.all(color: _Zal.paper, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.sage.withValues(alpha: .35),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chevron_left_rounded,
                            color: _Zal.lime, size: 18),
                        Icon(Icons.chevron_right_rounded,
                            color: _Zal.lime, size: 18),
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
                        color: _Zal.forest.withValues(alpha: .88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${(_sliderPosition * 100).toInt()}%',
                        style: _T.number
                            .copyWith(color: _Zal.lime, fontSize: 10),
                      ),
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
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .55), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: _Zal.paperAlt),
            _PhotoImage(
              path: photo.imageUrl,
              fit: BoxFit.contain,
              cachePx: 1080,
            ),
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

  Widget _buildMeasurementsComparison(FitnessPhoto before, FitnessPhoto after) {
    final measurements = <_MeasurementItem>[
      _MeasurementItem('Вес', 'кг', before.weight, after.weight,
          isWeight: true),
      _MeasurementItem('Грудь', 'см', before.chest, after.chest),
      _MeasurementItem('Талия', 'см', before.waist, after.waist,
          smallerIsBetter: true),
      _MeasurementItem('Бёдра', 'см', before.hips, after.hips),
      _MeasurementItem('Бицепс', 'см', before.biceps, after.biceps),
      _MeasurementItem('Бедро', 'см', before.thigh, after.thigh),
      _MeasurementItem('Икра', 'см', before.calf, after.calf),
      _MeasurementItem('Шея', 'см', before.neck, after.neck),
      _MeasurementItem('Предплечье', 'см', before.forearm, after.forearm),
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
      margin: const EdgeInsets.all(18),
      padding: const EdgeInsets.all(18),
      decoration: _surface(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _Zal.peach.withValues(alpha: .28)),
                ),
                child: const Icon(Icons.straighten_rounded,
                    color: _Zal.peach, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Измерения тела', style: _T.headline),
              ),
              if (comparableItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${comparableItems.length} совп.',
                    style:
                    _T.number.copyWith(fontSize: 10, color: _Zal.sage),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              color: _Zal.paperAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              children: [
                _headerCell('Параметр', flex: 2, align: TextAlign.left),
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
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _Zal.paperAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 14, color: _Zal.muted),
                  const SizedBox(width: 6),
                  Text(
                    'Частичные данные',
                    style: _T.caption.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ...partialItems
                .map((item) => _buildMeasurementRow(item, showDiff: false)),
          ],
        ],
      ),
    );
  }

  Widget _headerCell(
      String label, {
        int flex = 1,
        TextAlign align = TextAlign.center,
      }) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        textAlign: align,
        style: _T.overline.copyWith(fontSize: 8.5, color: _Zal.sage),
      ),
    );
  }

  Widget _buildEmptyMeasurementsCard() {
    return Container(
      margin: const EdgeInsets.all(18),
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: _Zal.peach.withValues(alpha: .5),
          radius: 22,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.peach.withValues(alpha: .22)),
                ),
                child: const Icon(Icons.straighten_rounded,
                    size: 30, color: _Zal.peach),
              ),
              const SizedBox(height: 16),
              Text('Нет данных для сравнения',
                  style: _T.headline.copyWith(fontSize: 14)),
              const SizedBox(height: 8),
              const _Ornament(width: 26, color: _Zal.peach),
              const SizedBox(height: 10),
              Text('Добавьте измерения к фото', style: _T.caption),
              const SizedBox(height: 16),
              _Pressable(
                onTap: () => setState(() => _isCompareMode = false),
                scale: 0.96,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(12),
                    border:
                    Border.all(color: _Zal.peach.withValues(alpha: .3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_rounded,
                          size: 16, color: _Zal.peach),
                      const SizedBox(width: 6),
                      Text(
                        'Вернуться к галерее',
                        style: _T.caption.copyWith(
                          color: _inkAccent(_Zal.peach),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
      _MeasurementItem item, {
        bool showDiff = true,
      }) {
    final hasBoth = item.before != null && item.after != null;
    final diff = hasBoth ? item.after! - item.before! : 0.0;

    Color diffColor;
    IconData? diffIcon;
    if (!hasBoth || diff.abs() < 0.05) {
      diffColor = _Zal.muted;
    } else {
      final isPositive = item.smallerIsBetter ? diff < 0 : diff > 0;
      diffColor = isPositive ? _Zal.sage : _Zal.rose;
      diffIcon = diff > 0
          ? Icons.arrow_upward_rounded
          : Icons.arrow_downward_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _Zal.line)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Text(item.icon, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _T.body.copyWith(
                      color: _Zal.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              item.before != null ? _fmtDecimal(item.before!, 1) : '—',
              textAlign: TextAlign.center,
              style: _T.number.copyWith(fontSize: 13, color: _Zal.muted),
            ),
          ),
          Expanded(
            child: Text(
              item.after != null ? _fmtDecimal(item.after!, 1) : '—',
              textAlign: TextAlign.center,
              style: _T.number.copyWith(fontSize: 13, color: _Zal.ink),
            ),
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
                      style: _T.number
                          .copyWith(fontSize: 12, color: diffColor),
                    ),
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
      BuildContext context, FitnessPhoto photo, FitnessProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                  decoration: _surface(radius: 18, color: _Zal.paperAlt),
                  clipBehavior: Clip.antiAlias,
                  child: _PhotoImage(
                    path: photo.imageUrl,
                    fit: BoxFit.contain,
                    cachePx: 1080,
                    iconSize: 64,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _Zal.peachSoft,
                      borderRadius: BorderRadius.circular(8),
                      border:
                      Border.all(color: _Zal.peach.withValues(alpha: .28)),
                    ),
                    child: Text(
                      _formatDate(photo.date),
                      style: _T.number
                          .copyWith(color: _Zal.peach, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (photo.label != null && photo.label!.isNotEmpty)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _Zal.line),
                        ),
                        child: Text(
                          photo.label!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _T.caption.copyWith(color: _Zal.ink),
                        ),
                      ),
                    ),
                ],
              ),
              if (photo.notes != null && photo.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(photo.notes!,
                    style: _T.body.copyWith(height: 1.45, fontSize: 12.5)),
              ],
              if (photo.measurementsCount > 0) ...[
                const SizedBox(height: 12),
                Flexible(child: SingleChildScrollView(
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
                    color: _Zal.peach,
                    onTap: () {
                      Navigator.pop(ctx);
                      _showEditPhotoDialog(context, photo, provider);
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.compare_rounded,
                    label: 'Сравнить',
                    color: _Zal.blue,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _isCompareMode = true;
                        _selectedPhotoIndex1 = provider.photos.indexOf(photo);
                        _selectedPhotoIndex2 = null;
                      });
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.delete_rounded,
                    label: 'Удалить',
                    color: _Zal.rose,
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeletePhoto(context, photo, provider);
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
              border: Border.all(color: color.withValues(alpha: .30)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: _T.caption.copyWith(
              color: _inkAccent(color),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeasurementsPreview(FitnessPhoto photo) {
    final measurements = <MapEntry<String, String>>[];
    if (photo.weight != null) {
      measurements.add(
          MapEntry('⚖️ Вес', '${_fmtDecimal(photo.weight!, 1)} кг'));
    }
    if (photo.chest != null) {
      measurements.add(
          MapEntry('📏 Грудь', '${_fmtDecimal(photo.chest!, 1)} см'));
    }
    if (photo.waist != null) {
      measurements.add(
          MapEntry('📏 Талия', '${_fmtDecimal(photo.waist!, 1)} см'));
    }
    if (photo.hips != null) {
      measurements.add(
          MapEntry('📏 Бёдра', '${_fmtDecimal(photo.hips!, 1)} см'));
    }
    if (photo.biceps != null) {
      measurements.add(
          MapEntry('💪 Бицепс', '${_fmtDecimal(photo.biceps!, 1)} см'));
    }
    if (photo.thigh != null) {
      measurements.add(
          MapEntry('🦵 Бедро', '${_fmtDecimal(photo.thigh!, 1)} см'));
    }
    if (photo.calf != null) {
      measurements
          .add(MapEntry('🦵 Икра', '${_fmtDecimal(photo.calf!, 1)} см'));
    }
    if (photo.neck != null) {
      measurements
          .add(MapEntry('📏 Шея', '${_fmtDecimal(photo.neck!, 1)} см'));
    }
    if (photo.forearm != null) {
      measurements.add(MapEntry(
          '💪 Предплечье', '${_fmtDecimal(photo.forearm!, 1)} см'));
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.paperAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.line),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: measurements.map((m) {
          return Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _Zal.line),
            ),
            child: Text(
              '${m.key}: ${m.value}',
              style: _T.number.copyWith(fontSize: 11, color: _Zal.ink),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =====================================================================
  // PHOTO OPTIONS (long-press)
  // =====================================================================

  void _showPhotoOptions(
      BuildContext context, FitnessPhoto photo, FitnessProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                style: _T.headline.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 10),
              const _Ornament(width: 30),
              const SizedBox(height: 14),
              _menuTile(
                icon: Icons.edit_rounded,
                color: _Zal.peach,
                label: 'Редактировать',
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditPhotoDialog(context, photo, provider);
                },
              ),
              _menuTile(
                icon: Icons.compare_rounded,
                color: _Zal.blue,
                label: 'Сравнить с другим',
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _isCompareMode = true;
                    _selectedPhotoIndex1 = provider.photos.indexOf(photo);
                    _selectedPhotoIndex2 = null;
                  });
                },
              ),
              _menuTile(
                icon: Icons.delete_rounded,
                color: _Zal.rose,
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
              child: Text(
                label,
                style: _T.headline.copyWith(
                  color: color == _Zal.rose ? _Zal.rose : _Zal.ink,
                  fontSize: 14,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: _Zal.muted, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // ADD PHOTO DIALOG
  // =====================================================================

  void _showAddPhotoDialog(BuildContext context, FitnessProvider provider) {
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

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          backgroundColor: _Zal.canvas,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogHeader(
                    icon: Icons.add_a_photo_rounded,
                    title: 'Новое фото',
                    subtitle: 'Добавьте фото для отслеживания прогресса',
                  ),
                  const SizedBox(height: 12),
                  const _Ornament(width: 30),
                  const SizedBox(height: 16),
                  _buildImagePicker(
                    selectedImage: selectedImage,
                    onTap: () =>
                        _showImageSourcePicker(context, (source) async {
                          try {
                            final XFile? image = await _picker.pickImage(
                                source: source, imageQuality: 85, maxWidth: 2000);
                            if (image != null && ctx.mounted) {
                              setDialogState(
                                      () => selectedImage = File(image.path));
                            }
                          } catch (e) {
                            if (!mounted) return;
                            _showSnack(context, 'Ошибка: $e', _Zal.rose,
                                icon: Icons.error_outline_rounded);
                          }
                        }),
                  ),
                  const SizedBox(height: 18),
                  _buildCategorySelector(
                    selectedCategory,
                        (category) =>
                        setDialogState(() => selectedCategory = category),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldGroup([
                    _styledTextField(
                        'Подпись', labelController, Icons.label_rounded),
                    _styledTextField('Вес (кг)', weightController,
                        Icons.monitor_weight_outlined,
                        isNumber: true),
                  ]),
                  const SizedBox(height: 16),
                  _buildMeasurementToggle(showMeasurements, setDialogState),
                  AnimatedSize(
                    duration: _dur(300),
                    curve: Curves.easeInOut,
                    child: showMeasurements
                        ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildFieldGroup([
                        _measurementField('Грудь (см)', chestController,
                            Icons.favorite_outline),
                        _measurementField('Талия (см)', waistController,
                            Icons.hourglass_empty),
                        _measurementField('Бёдра (см)', hipsController,
                            Icons.water_drop_outlined),
                        Row(
                          children: [
                            Expanded(
                              child: _measurementField('Бицепс',
                                  bicepsController, Icons.fitness_center),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _measurementField(
                                  'Предплечье',
                                  forearmController,
                                  Icons.fitness_center),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _measurementField(
                                  'Бедро',
                                  thighController,
                                  Icons.airline_seat_legroom_extra),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _measurementField(
                                  'Икра',
                                  calfController,
                                  Icons.airline_seat_legroom_extra),
                            ),
                          ],
                        ),
                        _measurementField('Шея (см)', neckController,
                            Icons.panorama_fish_eye),
                      ]),
                    )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 16),
                  _styledTextField(
                      'Заметки', notesController, Icons.note_rounded,
                      maxLines: 2),
                  const SizedBox(height: 22),
                  _buildDialogActions(
                    isLoading: isLoading,
                    onCancel: () => Navigator.pop(ctx),
                    onConfirm: () async {
                      if (selectedImage == null) {
                        HapticFeedback.mediumImpact();
                        _showSnack(context, 'Выберите фото', _Zal.peach,
                            icon: Icons.warning_amber_rounded);
                        return;
                      }
                      setDialogState(() => isLoading = true);
                      try {
                        String finalLabel = labelController.text.trim();
                        if (selectedCategory != null &&
                            selectedCategory!.isNotEmpty) {
                          const categoryMap = {
                            'progress': '📈 Прогресс',
                            'workout': '💪 Тренировка',
                            'measurement': '📏 Замер',
                          };
                          final prefix = categoryMap[selectedCategory] ?? '';
                          if (prefix.isNotEmpty) {
                            finalLabel = finalLabel.isNotEmpty
                                ? '$prefix: $finalLabel'
                                : prefix;
                          }
                        }

                        await provider.addPhoto(
                          imageUrl: selectedImage!.path,
                          label: finalLabel.isNotEmpty ? finalLabel : null,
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
                        );

                        _scaleController.forward(from: 0.0);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        _showSnack(
                            this.context, 'Фото добавлено! 📸', _Zal.sage,
                            icon: Icons.check_circle_rounded);
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isLoading = false);
                        }
                        if (!mounted) return;
                        _showSnack(this.context, 'Ошибка: $e', _Zal.rose,
                            icon: Icons.error_outline_rounded);
                      }
                    },
                    confirmLabel: 'Добавить',
                  ),
                ],
              ),
            ),
          ),
        ),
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
  // EDIT PHOTO DIALOG
  // =====================================================================

  void _showEditPhotoDialog(
      BuildContext context, FitnessPhoto photo, FitnessProvider provider) {
    final labelController = TextEditingController(text: photo.label);
    final weightController =
    TextEditingController(text: photo.weight?.toString() ?? '');
    final notesController = TextEditingController(text: photo.notes);
    final chestController =
    TextEditingController(text: photo.chest?.toString() ?? '');
    final waistController =
    TextEditingController(text: photo.waist?.toString() ?? '');
    final hipsController =
    TextEditingController(text: photo.hips?.toString() ?? '');
    final bicepsController =
    TextEditingController(text: photo.biceps?.toString() ?? '');
    final thighController =
    TextEditingController(text: photo.thigh?.toString() ?? '');
    final calfController =
    TextEditingController(text: photo.calf?.toString() ?? '');
    final neckController =
    TextEditingController(text: photo.neck?.toString() ?? '');
    final forearmController =
    TextEditingController(text: photo.forearm?.toString() ?? '');

    bool showMeasurements = photo.measurementsCount > 0;
    bool isLoading = false;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          backgroundColor: _Zal.canvas,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogHeader(
                    icon: Icons.edit_rounded,
                    title: 'Редактировать фото',
                    subtitle: 'Измените данные фото',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 130,
                    width: double.infinity,
                    decoration: _surface(radius: 14, color: _Zal.paperAlt),
                    clipBehavior: Clip.antiAlias,
                    child: _PhotoImage(
                      path: photo.imageUrl,
                      fit: BoxFit.contain,
                      cachePx: 720,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildFieldGroup([
                    _styledTextField(
                        'Подпись', labelController, Icons.label_rounded),
                    _styledTextField('Вес (кг)', weightController,
                        Icons.monitor_weight_outlined,
                        isNumber: true),
                  ]),
                  const SizedBox(height: 16),
                  _buildMeasurementToggle(showMeasurements, setDialogState),
                  AnimatedSize(
                    duration: _dur(300),
                    curve: Curves.easeInOut,
                    child: showMeasurements
                        ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildFieldGroup([
                        _measurementField('Грудь (см)', chestController,
                            Icons.favorite_outline),
                        _measurementField('Талия (см)', waistController,
                            Icons.hourglass_empty),
                        _measurementField('Бёдра (см)', hipsController,
                            Icons.water_drop_outlined),
                        Row(
                          children: [
                            Expanded(
                              child: _measurementField('Бицепс',
                                  bicepsController, Icons.fitness_center),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _measurementField(
                                  'Предплечье',
                                  forearmController,
                                  Icons.fitness_center),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _measurementField(
                                  'Бедро',
                                  thighController,
                                  Icons.airline_seat_legroom_extra),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _measurementField(
                                  'Икра',
                                  calfController,
                                  Icons.airline_seat_legroom_extra),
                            ),
                          ],
                        ),
                        _measurementField('Шея (см)', neckController,
                            Icons.panorama_fish_eye),
                      ]),
                    )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 16),
                  _styledTextField(
                      'Заметки', notesController, Icons.note_rounded,
                      maxLines: 2),
                  const SizedBox(height: 22),
                  _buildDialogActions(
                    isLoading: isLoading,
                    onCancel: () => Navigator.pop(ctx),
                    onConfirm: () async {
                      setDialogState(() => isLoading = true);
                      try {
                        final updated = photo.copyWith(
                          label: labelController.text.isNotEmpty
                              ? labelController.text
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
                          clearChest: chestController.text.isEmpty,
                          clearWaist: waistController.text.isEmpty,
                          clearHips: hipsController.text.isEmpty,
                          clearBiceps: bicepsController.text.isEmpty,
                          clearThigh: thighController.text.isEmpty,
                          clearCalf: calfController.text.isEmpty,
                          clearNeck: neckController.text.isEmpty,
                          clearForearm: forearmController.text.isEmpty,
                        );

                        await provider.updatePhoto(updated);
                        _scaleController.forward(from: 0.0);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        _showSnack(
                            this.context, 'Фото обновлено! ✨', _Zal.sage,
                            icon: Icons.check_circle_rounded);
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isLoading = false);
                        }
                        if (!mounted) return;
                        _showSnack(this.context, 'Ошибка: $e', _Zal.rose,
                            icon: Icons.error_outline_rounded);
                      }
                    },
                    confirmLabel: 'Сохранить',
                  ),
                ],
              ),
            ),
          ),
        ),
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

  Widget _buildDialogHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withValues(alpha: .26),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: _Zal.lime, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _T.title2.copyWith(fontSize: 18)),
              const SizedBox(height: 2),
              Text(subtitle, style: _T.caption.copyWith(fontSize: 10.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImagePicker({
    required File? selectedImage,
    required VoidCallback onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      scale: 0.98,
      haptic: false,
      child: AnimatedContainer(
        duration: _dur(300),
        height: selectedImage == null ? 180 : 220,
        decoration: BoxDecoration(
          color: _Zal.paperAlt,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selectedImage != null ? _Zal.sage : _Zal.line,
            width: selectedImage != null ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: selectedImage != null
            ? Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              selectedImage,
              fit: BoxFit.cover,
              cacheWidth: 900,
              gaplessPlayback: true,
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _Zal.lime,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: _Zal.sage.withValues(alpha: .35)),
                ),
                child: const Icon(Icons.check_rounded,
                    color: _Zal.forest, size: 17),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      _Zal.forest.withValues(alpha: .82),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Center(
                  child: Text(
                    'Нажмите, чтобы изменить фото',
                    style: _T.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        )
            : CustomPaint(
          painter: _DashedBorderPainter(
            color: _Zal.sage.withValues(alpha: .45),
            radius: 18,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: _Zal.peach.withValues(alpha: .28)),
                ),
                child: const Icon(Icons.add_a_photo_rounded,
                    color: _Zal.peach, size: 38),
              ),
              const SizedBox(height: 12),
              Text(
                'Нажмите, чтобы выбрать фото',
                style: _T.body.copyWith(
                  color: _Zal.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text('Камера или галерея', style: _T.caption),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _Zal.paperAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.line),
      ),
      padding: const EdgeInsets.all(14),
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
      bool showMeasurements,
      StateSetter setDialogState,
      ) {
    return _Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        setDialogState(() => showMeasurements = !showMeasurements);
      },
      scale: 0.98,
      haptic: false,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: showMeasurements ? _Zal.peachSoft : _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: showMeasurements
                ? _Zal.peach.withValues(alpha: .40)
                : _Zal.line,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: _dur(300),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: showMeasurements ? _Zal.peach : _Zal.paperAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: showMeasurements ? _Zal.peach : _Zal.line,
                ),
              ),
              child: Icon(
                Icons.straighten_rounded,
                color: showMeasurements ? _Zal.paper : _Zal.muted,
                size: 19,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Обхваты тела',
                      style: _T.headline.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    showMeasurements ? 'Скрыть измерения' : 'Добавить измерения',
                    style: _T.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            AnimatedRotation(
              duration: _dur(300),
              turns: showMeasurements ? 0.5 : 0,
              child: const Icon(Icons.expand_more_rounded,
                  color: _Zal.muted, size: 24),
            ),
          ],
        ),
      ),
    );
  }

  Widget _styledTextField(
      String label,
      TextEditingController controller,
      IconData icon, {
        bool isNumber = false,
        int maxLines = 1,
      }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: maxLines,
      textCapitalization:
      isNumber ? TextCapitalization.none : TextCapitalization.sentences,
      style: _T.body.copyWith(
        color: _Zal.ink,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      cursorColor: _Zal.sage,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _Zal.sage, size: 19),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: _Zal.paper,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: _T.caption,
        floatingLabelStyle: _T.caption
            .copyWith(color: _Zal.sage, fontWeight: FontWeight.w800),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _Zal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
        ),
      ),
    );
  }

  Widget _measurementField(
      String label,
      TextEditingController controller,
      IconData icon,
      ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: _T.number.copyWith(color: _Zal.ink, fontSize: 13),
      cursorColor: _Zal.sage,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _Zal.sage, size: 17),
        prefixIconConstraints:
        const BoxConstraints(minWidth: 34, minHeight: 30),
        labelStyle: _T.caption.copyWith(fontSize: 11),
        floatingLabelStyle: _T.caption
            .copyWith(color: _Zal.sage, fontWeight: FontWeight.w800),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: _Zal.paper,
        isDense: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _Zal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
        ),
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
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _Zal.lineStrong),
              ),
              child: Text(
                'Отмена',
                style: _T.headline.copyWith(color: _Zal.muted, fontSize: 13),
              ),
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
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _Zal.forest,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _Zal.sage.withValues(alpha: .24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: isLoading
                  ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _Zal.lime,
                ),
              )
                  : Text(
                confirmLabel,
                style: _T.headline
                    .copyWith(color: _Zal.lime, fontSize: 13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector(
      String? selected,
      ValueChanged<String> onSelect,
      ) {
    const categories = [
      {
        'id': 'progress',
        'label': 'Прогресс',
        'color': _Zal.sage,
        'emoji': '📈',
      },
      {
        'id': 'workout',
        'label': 'Тренировка',
        'color': _Zal.peach,
        'emoji': '💪',
      },
      {
        'id': 'measurement',
        'label': 'Замер',
        'color': _Zal.blue,
        'emoji': '📏',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Diamond(size: 4, color: _Zal.gold),
            const SizedBox(width: 7),
            Text('КАТЕГОРИЯ',
                style: _T.overline.copyWith(fontSize: 9, color: _Zal.sage)),
            const SizedBox(width: 9),
            Expanded(child: Container(height: 1, color: _Zal.line)),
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
              onTap: () => onSelect(isSelected ? '' : id),
              scale: 0.96,
              haptic: false,
              child: AnimatedContainer(
                duration: _dur(200),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: .16)
                      : _Zal.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? accent.withValues(alpha: .45)
                        : _Zal.line,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: _T.caption.copyWith(
                        color: isSelected ? accent : _Zal.inkSoft,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child:
                        Icon(Icons.check_rounded, size: 15, color: accent),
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
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                  style: _T.title2.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              const _Ornament(width: 30),
              const SizedBox(height: 14),
              _sourceTile(
                icon: Icons.camera_alt_rounded,
                color: _Zal.peach,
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
                color: _Zal.blue,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _T.headline.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: _T.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: _Zal.muted, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // DELETE CONFIRM
  // =====================================================================

  void _confirmDeletePhoto(
      BuildContext context, FitnessPhoto photo, FitnessProvider provider) {
    showDialog<void>(
      context: context,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: Container(
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _Zal.line),
            boxShadow: [
              BoxShadow(
                color: _Zal.shadow.withValues(alpha: .12),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  children: [
                    const _Diamond(size: 5, color: _Zal.gold),
                    const SizedBox(height: 12),
                    Text('Удалить фото?',
                        style: _T.title2.copyWith(fontSize: 17)),
                    const SizedBox(height: 6),
                    Text(
                      'Фото будет удалено безвозвратно',
                      textAlign: TextAlign.center,
                      style: _T.caption.copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: _Zal.line),
              Row(
                children: [
                  Expanded(
                    child: _Pressable(
                      onTap: () => Navigator.pop(ctx),
                      scale: 0.96,
                      haptic: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        alignment: Alignment.center,
                        child: Text(
                          'Отмена',
                          style: _T.headline
                              .copyWith(fontSize: 14, color: _Zal.muted),
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 49, color: _Zal.line),
                  Expanded(
                    child: _Pressable(
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        await provider.deletePhoto(photo.id);
                        try {
                          final file = File(photo.imageUrl);
                          if (await file.exists()) await file.delete();
                        } catch (_) {}
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      scale: 0.96,
                      haptic: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        alignment: Alignment.center,
                        child: Text(
                          'Удалить',
                          style: _T.headline
                              .copyWith(fontSize: 14, color: _Zal.rose),
                        ),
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

  void _showSnack(
      BuildContext context,
      String text,
      Color color, {
        IconData? icon,
      }) {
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
                child: Text(
                  text,
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: _Zal.paper,
          behavior: SnackBarBehavior.floating,
          elevation: 2,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: color.withValues(alpha: .35)),
          ),
        ),
      );
  }

  String _formatDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatDateShort(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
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
        color: _Zal.paper,
        shape: CircleBorder(
          side: BorderSide(color: _Zal.sage.withValues(alpha: .32)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: _Zal.forest, size: 20),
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
      this.name,
      this.unit,
      this.before,
      this.after, {
        this.isWeight = false,
        this.smallerIsBetter = false,
      });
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
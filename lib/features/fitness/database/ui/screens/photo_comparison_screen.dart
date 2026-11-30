// features/fitness/database/ui/screens/photo_comparison_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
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

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
      fontSize: 24,
      fontWeight: FontWeight.w800,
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
      fontWeight: FontWeight.w800,
      letterSpacing: 1.4,
      color: _Zal.muted);
  static TextStyle number = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()]);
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
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ==================== SCREEN ====================

class PhotoComparisonScreen extends StatefulWidget {
  final bool isDark;
  const PhotoComparisonScreen({super.key, this.isDark = true});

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

  final List<FilterOption> _filterOptions = [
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
      color: _Zal.limeDark,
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
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final photos = provider.photos;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      appBar: _buildAppBar(provider),
      body: _isCompareMode
          ? _buildCompareView(photos)
          : _buildGalleryView(photos, provider),
      floatingActionButton: _buildFloatingButton(provider),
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
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.only(left: 18),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _Zal.paper,
            shape: BoxShape.circle,
            border: Border.all(color: _Zal.line),
          ),
          child: const Icon(Icons.chevron_left_rounded,
              color: _Zal.ink, size: 22),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_isCompareMode)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _Zal.peachSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _Zal.peach.withOpacity(0.3)),
              ),
              child: const Icon(Icons.photo_camera_rounded,
                  color: _Zal.peach, size: 18),
            ),
          const SizedBox(width: 10),
          Text(
            _isCompareMode ? 'Сравнение' : 'Фотоотчёты',
            style: _T.headline.copyWith(fontSize: 16),
          ),
          if (!_isCompareMode && photos.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _Zal.peach.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _Zal.peach.withOpacity(0.3)),
              ),
              child: Text(
                '${photos.length}',
                style: _T.number.copyWith(fontSize: 11, color: _Zal.peach),
              ),
            ),
        ],
      ),
      actions: [
        if (_isCompareMode) ...[
          GestureDetector(
            onTap: () => setState(() => _isSliderMode = !_isSliderMode),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  _isSliderMode
                      ? Icons.compare_arrows_rounded
                      : Icons.swipe_rounded,
                  key: ValueKey(_isSliderMode),
                  color: _Zal.peach,
                  size: 20,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _isCompareMode = false;
                _selectedPhotoIndex1 = null;
                _selectedPhotoIndex2 = null;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 18),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line),
              ),
              child: const Icon(Icons.close_rounded,
                  color: _Zal.ink, size: 20),
            ),
          ),
        ] else if (photos.length >= 2) ...[
          GestureDetector(
            onTap: () => setState(() => _isCompareMode = true),
            child: Container(
              margin: const EdgeInsets.only(right: 18),
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _Zal.peachSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _Zal.peach.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.compare_rounded,
                      size: 14, color: _Zal.peach),
                  const SizedBox(width: 6),
                  Text(
                    'Сравнить',
                    style: _T.caption.copyWith(
                        color: _Zal.peach, fontWeight: FontWeight.w700),
                  ),
                ],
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
      child: FloatingActionButton(
        onPressed: () {
          HapticFeedback.mediumImpact();
          _showAddPhotoDialog(context, provider);
        },
        backgroundColor: _Zal.lime,
        foregroundColor: _Zal.forest,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_a_photo_rounded, size: 26),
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
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        itemCount: _filterOptions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filterOptions[index];
          final count = _getFilteredCount(photos, filter.id);
          final isActive = _selectedFilter == filter.id;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = filter.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? filter.color.withOpacity(0.12)
                    : _Zal.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive
                      ? filter.color.withOpacity(0.4)
                      : _Zal.line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(filter.icon,
                      color: isActive ? filter.color : _Zal.muted,
                      size: 16),
                  const SizedBox(width: 8),
                  Text(
                    filter.label,
                    style: _T.caption.copyWith(
                      color: isActive ? filter.color : _Zal.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (filter.id != 'all') ...[
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: _T.number.copyWith(
                          fontSize: 11,
                          color: isActive ? filter.color : _Zal.muted),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: _Zal.paper,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: const Icon(
              Icons.filter_alt_rounded,
              size: 40,
              color: _Zal.muted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет фото в этой категории',
            style: _T.headline.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Попробуйте выбрать другой фильтр',
            style: _T.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildCompareInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      decoration: BoxDecoration(
        color: _Zal.peachSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.peach.withOpacity(0.3)),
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
                  color: _Zal.peach, fontWeight: FontWeight.w700),
            ),
          ),
          if (_selectedPhotoIndex1 != null && _selectedPhotoIndex2 != null)
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _Zal.limeDark.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _Zal.limeDark.withOpacity(0.3)),
              ),
              child: Text(
                '2/2',
                style: _T.number.copyWith(
                    color: _Zal.limeDark, fontSize: 10),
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
          color: isSelected ? _Zal.limeDark : _Zal.line,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
          BoxShadow(
            color: _Zal.limeDark.withOpacity(0.15),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ]
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius:
            BorderRadius.circular(isSelected ? 16 : 17),
            child: _buildPhotoImage(photo),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withOpacity(0.8),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5],
              ),
            ),
          ),
          if (selectionNumber != null)
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _Zal.lime,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.forest, width: 1.5),
                ),
                child: Center(
                  child: Text('$selectionNumber',
                      style: _T.number.copyWith(
                          fontSize: 13, color: _Zal.forest)),
                ),
              ),
            ),
          if (photo.label != null && photo.label!.isNotEmpty)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Text(photo.label!,
                    style: _T.caption.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_formatDate(photo.date),
                            style: _T.number.copyWith(
                                fontSize: 11, color: Colors.white)),
                        if (photo.weight != null)
                          Text('⚖️ ${photo.weight!.toStringAsFixed(1)} кг',
                              style: _T.caption.copyWith(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 10)),
                      ],
                    ),
                  ),
                  if (photo.measurementsCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: _Zal.blue.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('📏 ${photo.measurementsCount}',
                          style: _T.number.copyWith(
                              fontSize: 10, color: Colors.white)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoImage(FitnessPhoto photo) {
    final file = File(photo.imageUrl);
    if (file.existsSync()) return Image.file(file, fit: BoxFit.cover);
    return Container(
      color: _Zal.forest2,
      child: const Center(
        child: Icon(
          Icons.image_rounded,
          size: 48,
          color: _Zal.muted,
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: _Zal.paper,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: const Icon(
              Icons.photo_camera_rounded,
              size: 56,
              color: _Zal.muted,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Нет фотографий',
            style: _T.title2.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Добавьте фото, чтобы отслеживать\nвизуальный прогресс',
            textAlign: TextAlign.center,
            style: _T.body,
          ),
          const SizedBox(height: 32),
          _Pressable(
            onTap: () => _showAddPhotoDialog(context, provider),
            scale: 0.96,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                color: _Zal.lime,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_a_photo_rounded,
                      color: _Zal.forest, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Добавить первое фото',
                    style: _T.headline.copyWith(
                        color: _Zal.forest, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // COMPARE VIEW
  // =====================================================================

  Widget _buildCompareView(List<FitnessPhoto> photos) {
    if (_selectedPhotoIndex1 == null || _selectedPhotoIndex2 == null) {
      return _buildGalleryView(
          photos, context.read<FitnessProvider>());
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
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  _buildCompareInfoChip('ДО', beforePhoto, true),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _Zal.peachSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _Zal.peach.withOpacity(0.3)),
                    ),
                    child: Text(
                      '⏳ ${_getDaysBetween(beforePhoto.date, afterPhoto.date)}',
                      style: _T.number.copyWith(
                          color: _Zal.peach, fontSize: 12),
                    ),
                  ),
                  const Spacer(),
                  _buildCompareInfoChip('ПОСЛЕ', afterPhoto, false),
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
    final color = isBefore ? _Zal.peach : _Zal.limeDark;
    return Column(
      children: [
        Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Text(
            label,
            style: _T.overline.copyWith(
                fontSize: 9, color: color, letterSpacing: 1.0),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _formatDate(photo.date),
          style: _T.number.copyWith(fontSize: 12, color: _Zal.muted),
        ),
        if (photo.weight != null)
          Text(
            '${photo.weight!.toStringAsFixed(1)} кг',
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
              gradient: LinearGradient(
                colors: [_Zal.peach, _Zal.limeDark],
              ),
            ),
          ),
          Expanded(
            child: _buildCompareImageContainer(after, 'ПОСЛЕ', _Zal.limeDark),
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
    final file = File(photo.imageUrl);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor.withOpacity(0.4), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: _Zal.forest2),
            file.existsSync()
                ? Image.file(file, fit: BoxFit.contain)
                : const Center(
              child: Icon(Icons.image_rounded,
                  size: 48, color: _Zal.muted),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: borderColor.withOpacity(0.5), width: 1),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: borderColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            if (photo.measurementsCount > 0)
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '📏 ${photo.measurementsCount}',
                    style: _T.number.copyWith(
                        color: Colors.white70, fontSize: 10),
                  ),
                ),
              ),
          ],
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
                    (d.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
              });
            },
            onTapDown: (d) {
              setState(() {
                _sliderPosition =
                    (d.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
              });
            },
            child: Stack(
              children: [
                _buildSliderLayer(
                  photo: after,
                  label: 'ПОСЛЕ',
                  color: _Zal.limeDark,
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
                      gradient: LinearGradient(
                        colors: [_Zal.peach, _Zal.limeDark],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.peach.withOpacity(0.4),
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
                    duration: const Duration(milliseconds: 140),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _Zal.lime,
                      shape: BoxShape.circle,
                      border: Border.all(color: _Zal.forest, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.limeDark.withOpacity(0.4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chevron_left_rounded,
                            color: _Zal.forest, size: 18),
                        Icon(Icons.chevron_right_rounded,
                            color: _Zal.forest, size: 18),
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
                          horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${(_sliderPosition * 100).toInt()}%',
                        style: _T.number.copyWith(
                            color: Colors.white, fontSize: 10),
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
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.4), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: _Zal.forest2),
            _buildCompareImageForSlider(photo),
            Positioned(
              top: 10,
              left: alignment == Alignment.topLeft ? 10 : null,
              right: alignment == Alignment.topRight ? 10 : null,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withOpacity(0.5), width: 1),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompareImageForSlider(FitnessPhoto photo) {
    final file = File(photo.imageUrl);
    if (file.existsSync()) return Image.file(file, fit: BoxFit.contain);
    return const Center(
      child: Icon(
        Icons.image_rounded,
        size: 48,
        color: _Zal.muted,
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
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Zal.line),
      ),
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
                  border: Border.all(color: _Zal.peach.withOpacity(0.3)),
                ),
                child: const Icon(Icons.straighten_rounded,
                    color: _Zal.peach, size: 20),
              ),
              const SizedBox(width: 14),
              Text(
                'Измерения тела',
                style: _T.headline,
              ),
              const Spacer(),
              if (comparableItems.isNotEmpty)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _Zal.limeDark.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _Zal.limeDark.withOpacity(0.3)),
                  ),
                  child: Text(
                    '${comparableItems.length} совпад.',
                    style: _T.number.copyWith(
                        fontSize: 10, color: _Zal.limeDark),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              color: _Zal.forest2,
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
          const SizedBox(height: 8),
          ...comparableItems.map((item) =>
              _buildMeasurementRow(item, showDiff: true)),
          if (partialItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: _Zal.muted),
                  const SizedBox(width: 6),
                  Text(
                    'Частичные данные',
                    style: _T.caption.copyWith(
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...partialItems.map((item) =>
                _buildMeasurementRow(item, showDiff: false)),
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
        style: _T.overline.copyWith(fontSize: 9, color: _Zal.muted),
      ),
    );
  }

  Widget _buildEmptyMeasurementsCard() {
    return Container(
      margin: const EdgeInsets.all(18),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _Zal.forest2,
              shape: BoxShape.circle,
              border: Border.all(color: _Zal.line),
            ),
            child: const Icon(Icons.straighten_rounded,
                size: 32, color: _Zal.muted),
          ),
          const SizedBox(height: 16),
          Text(
            'Нет данных для сравнения',
            style: _T.headline.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Добавьте измерения к фото',
            style: _T.caption,
          ),
          const SizedBox(height: 16),
          _Pressable(
            onTap: () => setState(() => _isCompareMode = false),
            scale: 0.96,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: _Zal.peachSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _Zal.peach.withOpacity(0.3)),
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
                        color: _Zal.peach, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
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
      diffColor = isPositive ? _Zal.limeDark : _Zal.rose;
      diffIcon = diff > 0
          ? Icons.arrow_upward_rounded
          : Icons.arrow_downward_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _Zal.line, width: 0.5),
        ),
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
                    style: _T.body.copyWith(
                        color: _Zal.ink, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              item.before != null ? item.before!.toStringAsFixed(1) : '—',
              textAlign: TextAlign.center,
              style: _T.number.copyWith(fontSize: 13, color: _Zal.muted),
            ),
          ),
          Expanded(
            child: Text(
              item.after != null ? item.after!.toStringAsFixed(1) : '—',
              textAlign: TextAlign.center,
              style: _T.number.copyWith(fontSize: 13, color: _Zal.muted),
            ),
          ),
          if (showDiff)
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (diffIcon != null)
                    AnimatedRotation(
                      duration: const Duration(milliseconds: 300),
                      turns: diff > 0 ? 0.0 : 0.5,
                      child: Icon(diffIcon, size: 14, color: diffColor),
                    ),
                  const SizedBox(width: 2),
                  Text(
                    hasBoth
                        ? '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(1)}'
                        : '—',
                    style: _T.number.copyWith(
                        fontSize: 12, color: diffColor),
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: File(photo.imageUrl).existsSync()
                    ? Image.file(File(photo.imageUrl), fit: BoxFit.contain)
                    : Container(
                  color: _Zal.forest2,
                  child: const Icon(Icons.image_rounded,
                      size: 80, color: _Zal.muted),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _Zal.peach.withOpacity(0.3)),
                  ),
                  child: Text(
                    _formatDate(photo.date),
                    style: _T.number.copyWith(
                        color: _Zal.peach, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 10),
                if (photo.label != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _Zal.forest2,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Text(
                      photo.label!,
                      style: _T.caption.copyWith(color: _Zal.ink),
                    ),
                  ),
              ],
            ),
            if (photo.notes != null && photo.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                photo.notes!,
                style: _T.body,
              ),
            ],
            if (photo.measurementsCount > 0) ...[
              const SizedBox(height: 12),
              _buildMeasurementsPreview(photo),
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
            const SizedBox(height: 12),
          ],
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
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: _T.caption.copyWith(
                color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildMeasurementsPreview(FitnessPhoto photo) {
    final measurements = <MapEntry<String, String>>[];
    if (photo.weight != null)
      measurements.add(MapEntry(
          '⚖️ Вес', '${photo.weight!.toStringAsFixed(1)} кг'));
    if (photo.chest != null)
      measurements.add(MapEntry(
          '📏 Грудь', '${photo.chest!.toStringAsFixed(1)} см'));
    if (photo.waist != null)
      measurements.add(MapEntry(
          '📏 Талия', '${photo.waist!.toStringAsFixed(1)} см'));
    if (photo.hips != null)
      measurements.add(MapEntry(
          '📏 Бёдра', '${photo.hips!.toStringAsFixed(1)} см'));
    if (photo.biceps != null)
      measurements.add(MapEntry(
          '💪 Бицепс', '${photo.biceps!.toStringAsFixed(1)} см'));
    if (photo.thigh != null)
      measurements.add(MapEntry(
          '🦵 Бедро', '${photo.thigh!.toStringAsFixed(1)} см'));
    if (photo.calf != null)
      measurements.add(MapEntry(
          '🦵 Икра', '${photo.calf!.toStringAsFixed(1)} см'));
    if (photo.neck != null)
      measurements.add(MapEntry(
          '📏 Шея', '${photo.neck!.toStringAsFixed(1)} см'));
    if (photo.forearm != null)
      measurements.add(MapEntry(
          '💪 Предплечье', '${photo.forearm!.toStringAsFixed(1)} см'));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.forest2,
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
              border: Border.all(color: _Zal.line, width: 0.6),
            ),
            child: Text(
              '${m.key}: ${m.value}',
              style: _T.number.copyWith(
                  fontSize: 11, color: _Zal.ink),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =====================================================================
  // PHOTO OPTIONS (long-press)
  // =====================================================================

  void _showPhotoOptions(BuildContext context, FitnessPhoto photo,
      FitnessProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: _T.headline.copyWith(color: color, fontSize: 14),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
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
    final ImagePicker picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: _Zal.canvas,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogHeader(
                    icon: Icons.add_a_photo_rounded,
                    title: 'Новое фото',
                    subtitle: 'Добавьте фото для отслеживания прогресса',
                  ),
                  const SizedBox(height: 20),
                  _buildImagePicker(
                    selectedImage: selectedImage,
                    onTap: () => _showImageSourcePicker(context, (source) async {
                      try {
                        final XFile? image = await picker.pickImage(
                            source: source, imageQuality: 85);
                        if (image != null) {
                          setDialogState(
                                  () => selectedImage = File(image.path));
                        }
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Ошибка: $e'),
                            backgroundColor: _Zal.rose,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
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
                    _styledTextField('Подпись', labelController,
                        Icons.label_rounded),
                    _styledTextField('Вес (кг)', weightController,
                        Icons.monitor_weight_outlined,
                        isNumber: true),
                  ]),
                  const SizedBox(height: 16),
                  _buildMeasurementToggle(
                      showMeasurements, setDialogState),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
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
                              child: _measurementField(
                                  'Бицепс',
                                  bicepsController,
                                  Icons.fitness_center),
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
                  _styledTextField('Заметки', notesController,
                      Icons.note_rounded,
                      maxLines: 2),
                  const SizedBox(height: 24),
                  _buildDialogActions(
                    isLoading: isLoading,
                    onCancel: () => Navigator.pop(ctx),
                    onConfirm: () async {
                      if (selectedImage == null) {
                        HapticFeedback.mediumImpact();
                        _showSnack(
                          context,
                          'Выберите фото',
                          _Zal.peach,
                          icon: Icons.warning_rounded,
                        );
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
                          label:
                          finalLabel.isNotEmpty ? finalLabel : null,
                          weight: double.tryParse(weightController.text),
                          notes: notesController.text.isNotEmpty
                              ? notesController.text
                              : null,
                          chest: double.tryParse(chestController.text),
                          waist: double.tryParse(waistController.text),
                          hips: double.tryParse(hipsController.text),
                          biceps: double.tryParse(bicepsController.text),
                          thigh: double.tryParse(thighController.text),
                          calf: double.tryParse(calfController.text),
                          neck: double.tryParse(neckController.text),
                          forearm: double.tryParse(forearmController.text),
                        );
                        _scaleController.forward(from: 0.0);
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          _showSnack(
                            context,
                            'Фото добавлено! 📸',
                            _Zal.limeDark,
                            icon: Icons.check_circle_rounded,
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (!context.mounted) return;
                        _showSnack(context, 'Ошибка: $e', _Zal.rose);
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
    );
  }

  // =====================================================================
  // EDIT PHOTO DIALOG
  // =====================================================================

  void _showEditPhotoDialog(BuildContext context,
      FitnessPhoto photo, FitnessProvider provider) {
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

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: _Zal.canvas,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogHeader(
                    icon: Icons.edit_rounded,
                    title: 'Редактировать фото',
                    subtitle: 'Измените данные фото',
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: _Zal.forest2,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _Zal.line, width: 0.5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: File(photo.imageUrl).existsSync()
                          ? Image.file(File(photo.imageUrl),
                          fit: BoxFit.contain)
                          : const Center(
                        child: Icon(Icons.image_rounded,
                            size: 48, color: _Zal.muted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildFieldGroup([
                    _styledTextField('Подпись', labelController,
                        Icons.label_rounded),
                    _styledTextField('Вес (кг)', weightController,
                        Icons.monitor_weight_outlined,
                        isNumber: true),
                  ]),
                  const SizedBox(height: 16),
                  _buildMeasurementToggle(
                      showMeasurements, setDialogState),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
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
                              child: _measurementField(
                                  'Бицепс',
                                  bicepsController,
                                  Icons.fitness_center),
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
                  _styledTextField('Заметки', notesController,
                      Icons.note_rounded,
                      maxLines: 2),
                  const SizedBox(height: 24),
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
                          weight: double.tryParse(weightController.text),
                          notes: notesController.text.isNotEmpty
                              ? notesController.text
                              : null,
                          chest: double.tryParse(chestController.text),
                          waist: double.tryParse(waistController.text),
                          hips: double.tryParse(hipsController.text),
                          biceps: double.tryParse(bicepsController.text),
                          thigh: double.tryParse(thighController.text),
                          calf: double.tryParse(calfController.text),
                          neck: double.tryParse(neckController.text),
                          forearm: double.tryParse(forearmController.text),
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
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          _showSnack(
                            context,
                            'Фото обновлено! ✨',
                            _Zal.limeDark,
                            icon: Icons.check_circle_rounded,
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (!context.mounted) return;
                        _showSnack(context, 'Ошибка: $e', _Zal.rose);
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
    );
  }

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
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _Zal.peachSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _Zal.peach.withOpacity(0.3)),
          ),
          child: Icon(icon, color: _Zal.peach, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _T.title2.copyWith(fontSize: 18)),
              Text(subtitle, style: _T.caption),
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
        duration: const Duration(milliseconds: 300),
        height: selectedImage == null ? 180 : 220,
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selectedImage != null ? _Zal.limeDark : _Zal.line,
            width: selectedImage != null ? 2 : 1,
          ),
        ),
        child: selectedImage != null
            ? ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(selectedImage, fit: BoxFit.cover),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _Zal.lime,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: _Zal.forest, size: 18),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Нажмите, чтобы изменить фото',
                      style: _T.caption.copyWith(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _Zal.peachSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.peach.withOpacity(0.3)),
              ),
              child: const Icon(Icons.add_a_photo_rounded,
                  color: _Zal.peach, size: 44),
            ),
            const SizedBox(height: 14),
            Text(
              'Нажмите, чтобы выбрать фото',
              style: _T.body.copyWith(
                  color: _Zal.ink, fontWeight: FontWeight.w700),
            ),
            Text(
              'Камера или галерея',
              style: _T.caption,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _Zal.forest2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.line, width: 0.5),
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
      onTap: () => setDialogState(() => showMeasurements = !showMeasurements),
      scale: 0.98,
      haptic: false,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: showMeasurements ? _Zal.peachSoft : _Zal.forest2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: showMeasurements
                ? _Zal.peach.withOpacity(0.4)
                : _Zal.line,
            width: 0.6,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: showMeasurements ? _Zal.peach : _Zal.paper,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: showMeasurements
                        ? _Zal.peach
                        : _Zal.line),
              ),
              child: Icon(
                Icons.straighten_rounded,
                color: showMeasurements ? Colors.white : _Zal.muted,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Обхваты тела',
                    style: _T.headline.copyWith(fontSize: 14),
                  ),
                  Text(
                    showMeasurements
                        ? 'Скрыть измерения'
                        : 'Добавить измерения',
                    style: _T.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            AnimatedRotation(
              duration: const Duration(milliseconds: 300),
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
      style: _T.body.copyWith(color: _Zal.ink, fontWeight: FontWeight.w600),
      cursorColor: _Zal.limeDark,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _Zal.peach, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: _Zal.paper,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: _T.caption,
        floatingLabelStyle: _T.caption.copyWith(
            color: _Zal.limeDark, fontWeight: FontWeight.w700),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _Zal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _Zal.limeDark, width: 1.5),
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
      cursorColor: _Zal.limeDark,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _Zal.peach, size: 18),
        labelStyle: _T.caption.copyWith(fontSize: 11),
        floatingLabelStyle: _T.caption.copyWith(
            color: _Zal.limeDark, fontWeight: FontWeight.w700),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          borderSide: const BorderSide(color: _Zal.limeDark, width: 1.5),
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
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _Zal.line),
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
                color: _Zal.lime,
                borderRadius: BorderRadius.circular(14),
              ),
              child: isLoading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _Zal.forest,
                ),
              )
                  : Text(
                confirmLabel,
                style: _T.headline.copyWith(
                    color: _Zal.forest, fontSize: 13),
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
        'color': _Zal.limeDark,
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
            Icon(Icons.category_rounded, color: _Zal.muted, size: 16),
            const SizedBox(width: 6),
            Text(
              'Категория',
              style: _T.overline.copyWith(fontSize: 9),
            ),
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
            return _Pressable(
              onTap: () => onSelect(isSelected ? '' : id),
              scale: 0.96,
              haptic: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withOpacity(0.12)
                      : _Zal.forest2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? color.withOpacity(0.4) : _Zal.line,
                    width: isSelected ? 1.6 : 0.6,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: _T.caption.copyWith(
                        color: isSelected ? color : _Zal.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isSelected)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child:
                        Icon(Icons.check_rounded, size: 16, color: color),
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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Выберите источник',
                style: _T.title2.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 18),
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
              const SizedBox(height: 8),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: _T.headline.copyWith(fontSize: 14),
                  ),
                  Text(subtitle, style: _T.caption),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // DELETE CONFIRM (iOS style)
  // =====================================================================

  void _confirmDeletePhoto(
      BuildContext context, FitnessPhoto photo, FitnessProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: Container(
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _Zal.line),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  children: [
                    Text(
                      'Удалить фото?',
                      style: _T.title2.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Фото будет удалено безвозвратно',
                      textAlign: TextAlign.center,
                      style: _T.caption,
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
                          style: _T.headline.copyWith(
                              fontSize: 15, color: _Zal.peach),
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 50, color: _Zal.line),
                  Expanded(
                    child: _Pressable(
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        await provider.deletePhoto(photo.id);
                        try {
                          final file = File(photo.imageUrl);
                          if (file.existsSync()) await file.delete();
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
                          style: _T.headline.copyWith(
                              fontSize: 15, color: _Zal.rose),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
            ],
            Expanded(child: Text(text, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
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

  String _getDaysBetween(DateTime start, DateTime end) {
    final days = end.difference(start).inDays;
    if (days < 30) return '$days дн.';
    if (days < 365) return '${(days / 30).round()} мес.';
    return '${(days / 365).toStringAsFixed(1)} г.';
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
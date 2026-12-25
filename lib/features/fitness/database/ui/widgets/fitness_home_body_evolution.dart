// features/fitness/ui/widgets/fitness_home_body_evolution.dart
//
// ZAL LIFE — BODY EVOLUTION / VISUAL TIME MACHINE
// Full replacement. Uses the existing FitnessProvider and FitnessPhoto.
// No provider, database, or model changes.

import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/features/fitness/models/fitness_models.dart';
import 'package:zal_life/features/fitness/providers/fitness_provider.dart';
import 'package:zal_life/features/fitness/database/ui/screens/photo_comparison_screen.dart';

class FitnessHomeBodyEvolution extends StatefulWidget {
  final FitnessProvider provider;
  final VoidCallback? onOpenArchive;

  const FitnessHomeBodyEvolution({
    super.key,
    required this.provider,
    this.onOpenArchive,
  });

  @override
  State<FitnessHomeBodyEvolution> createState() =>
      _FitnessHomeBodyEvolutionState();
}

class _FitnessHomeBodyEvolutionState extends State<FitnessHomeBodyEvolution> {
  static const Color _acid = Color(0xFFD4FF83);
  static const Color _forest = Color(0xFF304536);
  static const Color _darkCanvas = Color(0xFF090C0B);
  static const Color _darkSurface = Color(0xFF171D19);
  static const Color _lightCanvas = Color(0xFFFAFAF8);
  static const Color _lightSurface = Color(0xFFF0F2EC);

  static const List<_Filter> _filters = [
    _Filter('all', 'Все'),
    _Filter('front', 'Спереди'),
    _Filter('back', 'Сзади'),
    _Filter('side', 'Профиль'),
    _Filter('arms', 'Руки'),
    _Filter('legs', 'Ноги'),
  ];

  String _filter = 'all';
  int _activeIndex = 0;
  late final ScrollController _railController;
  bool _compareMode = false;
  int? _compareFirstIndex;

  bool get _dark => Theme.of(context).brightness == Brightness.dark;
  Color get _ink => _dark ? const Color(0xFFF2F5EF) : const Color(0xFF202820);
  Color get _muted =>
      _dark ? const Color(0xFF96A198) : const Color(0xFF818A7F);
  Color get _surface => _dark ? _darkSurface : _lightSurface;
  Color get _line => _dark
      ? Colors.white.withValues(alpha: .10)
      : Colors.black.withValues(alpha: .09);
  Color get _accent => _dark ? const Color(0xFFD4FF83) : const Color(0xFF368653);

  @override
  void initState() {
    super.initState();
    _railController = ScrollController();
  }

  @override
  void dispose() {
    _railController.dispose();
    super.dispose();
  }

  List<FitnessPhoto> get _allPhotos {
    final photos = List<FitnessPhoto>.of(widget.provider.photos);
    photos.sort((a, b) => b.date.compareTo(a.date));
    return photos;
  }

  List<FitnessPhoto> get _photos =>
      _allPhotos.where(_matches).toList(growable: false);

  bool _matches(FitnessPhoto photo) {
    switch (_filter) {
      case 'front':
        return photo.poseCategory == 'front';
      case 'back':
        return photo.poseCategory == 'back';
      case 'side':
        return photo.poseCategory == 'left' ||
            photo.poseCategory == 'right';
      case 'arms':
        return photo.poseCategory == 'arms';
      case 'legs':
        return photo.poseCategory == 'legs';
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.provider,
      builder: (context, _) {
        final all = _allPhotos;
        final photos = all.where(_matches).toList(growable: false);
        final safeIndex = photos.isEmpty
            ? 0
            : _activeIndex.clamp(0, photos.length - 1).toInt();
        final active = photos.isEmpty ? null : photos[safeIndex];

        if (safeIndex != _activeIndex && photos.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _activeIndex = safeIndex);
          });
        }

        // iOS-inspired surface: restrained, luminous and editorial.
        // The photos remain the hero; the background only adds depth.
        final backgroundBase = _dark
            ? const Color(0xFF0B100D)
            : const Color(0xFFF7F8F3);
        final edge = _dark
            ? Colors.white.withValues(alpha: .075)
            : const Color(0xFF49634D).withValues(alpha: .12);

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: backgroundBase,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _dark
                  ? const [
                Color(0xFF121B15),
                Color(0xFF0D130F),
                Color(0xFF0A0E0C),
              ]
                  : const [
                Color(0xFFFFFEFB),
                Color(0xFFF7F9F3),
                Color(0xFFF1F5EE),
              ],
              stops: const [0, .52, 1],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: edge, width: .8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _dark ? .24 : .055),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                // A restrained ambient highlight gives the surface depth
                // without competing with the progress photographs.
                Positioned(
                  top: -135,
                  right: -105,
                  child: IgnorePointer(
                    child: Container(
                      width: 270,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: _dark
                              ? [
                            const Color(0xFF8FCB72).withValues(alpha: .095),
                            const Color(0xFF8FCB72).withValues(alpha: .025),
                            Colors.transparent,
                          ]
                              : [
                            const Color(0xFFB6D99A).withValues(alpha: .16),
                            const Color(0xFFB6D99A).withValues(alpha: .035),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 25, bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(all.length, photos.length),
                      const SizedBox(height: 23),
                      _filterRail(all),
                      const SizedBox(height: 17),
                      if (active == null)
                        _emptyState()
                      else ...[
                        _visualStage(photos, safeIndex),
                        const SizedBox(height: 15),
                        _timeMarkers(photos, safeIndex),
                        const SizedBox(height: 21),
                        _activeInformation(photos, safeIndex, active),
                      ],
                      const SizedBox(height: 21),
                      _archiveLink(all.length),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(int total, int filtered) {
    final archiveFill = _dark
        ? const Color(0xFF1B2820)
        : const Color(0xFFE7F0E4);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _accent.withValues(alpha: .42),
                            blurRadius: 7,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'ПРОЕКТ ТЕЛА 01',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 1.65,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Прогресс по фото',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 29,
                    height: 1.0,
                    letterSpacing: -1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'ТВОЯ ФОРМА. ТВОЁ ВРЕМЯ.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    letterSpacing: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
            decoration: BoxDecoration(
              color: archiveFill,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _line.withValues(alpha: .75)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  total.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: _accent,
                    fontSize: 25,
                    height: .95,
                    letterSpacing: -1.1,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'В АРХИВЕ',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 7,
                    letterSpacing: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterRail(List<FitnessPhoto> all) {
    int count(String key) {
      if (key == 'all') return all.length;
      return all.where((photo) {
        switch (key) {
          case 'front':
            return photo.poseCategory == 'front';
          case 'back':
            return photo.poseCategory == 'back';
          case 'side':
            return photo.poseCategory == 'left' ||
                photo.poseCategory == 'right';
          case 'arms':
            return photo.poseCategory == 'arms';
          case 'legs':
            return photo.poseCategory == 'legs';
          default:
            return false;
        }
      }).length;
    }

    return SizedBox(
      height: 36,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 19),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final item = _filters[index];
          final selected = _filter == item.key;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _filter = item.key;
                _activeIndex = 0;
                _compareMode = false;
                _compareFirstIndex = null;
              });
              if (_railController.hasClients) {
                _railController.jumpTo(0);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: selected
                    ? (_dark ? const Color(0xFFD4FF83) : const Color(0xFF243E2D))
                    : (_dark
                    ? Colors.white.withValues(alpha: .055)
                    : const Color(0xFFE9EEE6)),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected
                      ? _accent.withValues(alpha: .95)
                      : (_dark
                      ? Colors.white.withValues(alpha: .055)
                      : const Color(0xFF657D67).withValues(alpha: .10)),
                  width: .8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? (_dark ? const Color(0xFF172014) : Colors.white) : _muted,
                      fontSize: 11,
                      fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    count(item.key).toString(),
                    style: TextStyle(
                      color: selected ? (_dark ? const Color(0xFF172014).withValues(alpha: .72) : Colors.white.withValues(alpha: .78)) : _muted.withValues(alpha: .7),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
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

  // The selected frame stays visually dominant. Five neighboring frames on
  // either side remain in the scrollable time-flow rail when available.
  Widget _visualStage(List<FitnessPhoto> photos, int selected) {
    final active = photos[selected];
    final choosing = _compareMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 278,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sideSpace = ((constraints.maxWidth - 204) / 2)
                  .clamp(0.0, double.infinity)
                  .toDouble();
              return NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollUpdateNotification ||
                      notification is ScrollEndNotification) {
                    _syncIndexFromScroll(photos.length, constraints.maxWidth);
                  }
                  return false;
                },
                child: ListView.builder(
                  controller: _railController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: sideSpace),
                  itemExtent: 213,
                  itemCount: photos.length,
                  itemBuilder: (context, index) {
                    final isActive = index == selected;
                    final isCompareFirst = _compareFirstIndex == index && choosing;
                    return GestureDetector(
                      onTap: () {
                        if (_compareMode) {
                          _handleCompareSelection(photos, index);
                        } else {
                          _selectPhoto(index, photos.length);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        width: 204,
                        height: 264,
                        margin: const EdgeInsets.only(right: 9, top: 7, bottom: 7),
                        child: AnimatedScale(
                          scale: isActive ? 1 : .86,
                          alignment: Alignment.centerLeft,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: isActive ? 1 : .72,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(isActive ? 23 : 19),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  _photoImage(photos[index].imageUrl),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: .10),
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: .70),
                                        ],
                                        stops: const [0, .43, 1],
                                      ),
                                    ),
                                  ),
                                  if (isActive)
                                    Positioned(left: 13, top: 13, child: _liveTag()),
                                  if (isCompareFirst)
                                    Positioned(
                                      left: 12,
                                      top: 48,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _accent,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Text(
                                          'СНИМОК 1',
                                          style: TextStyle(
                                            color: Color(0xFF101820),
                                            fontSize: 8,
                                            letterSpacing: 1,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    left: 13,
                                    right: 10,
                                    bottom: 14,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _dateLabel(photos[index].date),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: isActive ? 14 : 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (isActive && active.weight != null) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            '${active.weight!.toStringAsFixed(1)} КГ',
                                            style: const TextStyle(
                                              color: _acid,
                                              fontSize: 10,
                                              letterSpacing: 1.2,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (isActive)
                                    Positioned(
                                      right: 12,
                                      top: 13,
                                      child: _imageCounter(selected + 1, photos.length),
                                    ),
                                  if (isActive && !_compareMode)
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: _dark
                                                  ? const Color(0xFFD4FF83)
                                                  .withValues(alpha: .82)
                                                  : const Color(0xFFBDEB82),
                                              width: 1.6,
                                            ),
                                            borderRadius: BorderRadius.circular(23),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (_compareMode)
                                    Positioned.fill(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: isCompareFirst
                                                ? _accent
                                                : Colors.white.withValues(alpha: .75),
                                            width: isCompareFirst ? 3 : 1,
                                          ),
                                          borderRadius: BorderRadius.circular(23),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              if (choosing) ...[
                const Icon(
                  Icons.touch_app_rounded,
                  size: 13,
                  color: Color(0xFF79B9FF),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _compareFirstIndex == null
                        ? 'ВЫБЕРИ ПЕРВЫЙ СНИМОК'
                        : 'ТЕПЕРЬ ВЫБЕРИ ВТОРОЙ СНИМОК',
                    style: const TextStyle(
                      color: Color(0xFF79B9FF),
                      fontSize: 7,
                      letterSpacing: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              if (choosing)
                GestureDetector(
                  onTap: _cancelCompareSelection,
                  child: Text(
                    'ОТМЕНА',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 8,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                )
              else
                GestureDetector(
                  onTap: () {
                    if (photos.length < 2) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Для сравнения нужно минимум два снимка.')),
                      );
                      return;
                    }
                    HapticFeedback.selectionClick();
                    setState(() {
                      _compareMode = true;
                      _compareFirstIndex = null;
                    });
                  },
                  child: Row(
                    children: [
                      Icon(Icons.compare_arrows_rounded, size: 14, color: _accent),
                      const SizedBox(width: 5),
                      Text(
                        'СРАВНИТЬ',
                        style: TextStyle(
                          color: _accent,
                          fontSize: 8,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _liveTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .42),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .24)),
      ),
      child: const Text(
        'ПОСЛЕДНИЙ СНИМОК',
        style: TextStyle(
          color: Colors.white,
          fontSize: 7,
          letterSpacing: .85,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _imageCounter(int current, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .24)),
      ),
      child: Text(
        '${current.toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w800,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  void _selectPhoto(int index, int length) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeIndex = index.clamp(0, length - 1);
      _compareMode = false;
    });
    if (_railController.hasClients) {
      final target = (index * 213.0)
          .clamp(0.0, _railController.position.maxScrollExtent)
          .toDouble();
      _railController.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _activeInformation(
      List<FitnessPhoto> photos,
      int index,
      FitnessPhoto photo,
      ) {
    final previous = _previousWithWeight(photos, index);
    final delta = photo.weight != null && previous?.weight != null
        ? photo.weight! - previous!.weight!
        : null;
    final measurements = <_Measurement>[
      _Measurement('ГРУДЬ', photo.chest),
      _Measurement('ТАЛИЯ', photo.waist),
      _Measurement('БЁДРА', photo.hips),
      _Measurement('БИЦЕПС', photo.biceps),
      _Measurement('БЕДРО', photo.thigh),
    ].where((item) => item.value != null).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _poseName(photo.poseCategory).toUpperCase(),
                      style: TextStyle(
                        color: _accent,
                        fontSize: 8,
                        letterSpacing: 1.55,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      photo.label?.trim().isNotEmpty == true
                          ? photo.label!.trim()
                          : 'Этап трансформации',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 19,
                        height: 1.05,
                        letterSpacing: -.55,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (photo.weight != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${photo.weight!.toStringAsFixed(1)}',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 27,
                        height: .95,
                        letterSpacing: -1.1,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'КГ',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (photo.notes?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 9),
            Text(
              photo.notes!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _muted,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _dataColumn(
                  'ИЗМЕНЕНИЕ ВЕСА',
                  delta == null
                      ? '—'
                      : '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} кг',
                  delta != null && delta < 0,
                ),
              ),
              Container(width: 1, height: 30, color: _line),
              const SizedBox(width: 15),
              Expanded(
                child: _dataColumn(
                  'ИНТЕРВАЛ',
                  previous == null
                      ? 'Первый этап'
                      : '${photo.date.difference(previous.date).inDays.abs()} дней',
                  false,
                ),
              ),
              Container(width: 1, height: 30, color: _line),
              const SizedBox(width: 15),
              Expanded(
                child: _dataColumn(
                  'ЗАМЕРЫ',
                  '${measurements.length} / 5',
                  false,
                ),
              ),
            ],
          ),
          if (measurements.isNotEmpty) ...[
            const SizedBox(height: 15),
            Container(height: 1, color: _line),
            const SizedBox(height: 12),
            Row(
              children: measurements
                  .map(
                    (item) => Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 7,
                          letterSpacing: .8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.value!.toStringAsFixed(1)}',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _openPhoto(photo),
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: _accent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fullscreen_rounded,
                          size: 17,
                          color: _dark ? _darkCanvas : Colors.white,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'ОТКРЫТЬ СНИМОК',
                          style: TextStyle(
                            color: _dark ? _darkCanvas : Colors.white,
                            fontSize: 9,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _compareMode = true;
                    _compareFirstIndex = null;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Сначала выбери первый снимок, затем второй.')),
                  );
                },
                child: Container(
                  width: 48,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _dark
                        ? Colors.white.withValues(alpha: .045)
                        : Colors.white.withValues(alpha: .72),
                    border: Border.all(color: _line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.compare_rounded,
                    size: 18,
                    color: _accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dataColumn(String label, String value, bool positive) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _muted,
            fontSize: 7,
            letterSpacing: .8,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: positive ? _accent : _ink,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _timeMarkers(List<FitnessPhoto> photos, int selected) {
    if (photos.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'ЛИНИЯ ВРЕМЕНИ',
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  letterSpacing: 1.7,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${photos.length} МОМЕНТОВ',
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 34,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final count = photos.length;
                final gap = count <= 1 ? 0.0 : constraints.maxWidth / (count - 1);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TimeRayPainter(
                          count: count,
                          selected: selected,
                          color: _accent,
                          inactive: _line,
                        ),
                      ),
                    ),
                    for (var i = 0; i < count; i++)
                      Positioned(
                        left: (gap * i) - 12,
                        top: 0,
                        width: 24,
                        height: 34,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectPhoto(i, photos.length),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: i == selected ? 11 : 6,
                              height: i == selected ? 11 : 6,
                              decoration: BoxDecoration(
                                color: i == selected
                                    ? _accent
                                    : (_dark
                                    ? const Color(0xFF536057)
                                    : const Color(0xFFB7BEB3)),
                                shape: BoxShape.circle,
                                border: i == selected
                                    ? Border.all(
                                  color: _accent.withValues(alpha: .24),
                                  width: 5,
                                )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Row(
            children: [
              Text(
                _dateLabel(photos.first.date),
                style: TextStyle(color: _muted, fontSize: 8),
              ),
              const Spacer(),
              Text(
                _dateLabel(photos.last.date),
                style: TextStyle(color: _muted, fontSize: 8),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _archiveLink(int total) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _openArchiveScreen,
        child: Container(
          padding: const EdgeInsets.only(top: 15, bottom: 2),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: _line.withValues(alpha: .85))),
          ),
          child: Row(
            children: [
              Text(
                'ОТКРЫТЬ ВЕСЬ АРХИВ',
                style: TextStyle(
                  color: _ink,
                  fontSize: 9,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$total ФОТО',
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  letterSpacing: .8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_rounded, size: 17, color: _accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19),
      child: GestureDetector(
        onTap: _openArchiveScreen,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 22),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: _line),
              bottom: BorderSide(color: _line),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.add_a_photo_outlined, color: _accent, size: 25),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'История начинается здесь',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Добавь первый фотоотчёт, чтобы увидеть свою трансформацию.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: _muted, size: 17),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoImage(String path) {
    final value = path.trim();
    if (value.isEmpty) return _imageFallback();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return Image.network(
        value,
        fit: BoxFit.cover,
        cacheWidth: 800,
        errorBuilder: (_, __, ___) => _imageFallback(),
      );
    }
    if (value.startsWith('assets/')) {
      return Image.asset(
        value,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imageFallback(),
      );
    }
    return Image.file(
      File(value),
      fit: BoxFit.cover,
      cacheWidth: 800,
      errorBuilder: (_, __, ___) => _imageFallback(),
    );
  }

  Widget _imageFallback() {
    return ColoredBox(
      color: _surface,
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: _muted,
          size: 25,
        ),
      ),
    );
  }

  void _openPhoto(FitnessPhoto photo) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .96),
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: InteractiveViewer(
                  minScale: .8,
                  maxScale: 4,
                  child: _photoImage(photo.imageUrl),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(dialogContext).padding.top + 8,
              right: 12,
              child: IconButton(
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: MediaQuery.of(dialogContext).padding.bottom + 22,
              child: Text(
                '${_dateLabel(photo.date)}  /  ${_poseName(photo.poseCategory)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  letterSpacing: .8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleCompareSelection(List<FitnessPhoto> photos, int index) {
    if (_compareFirstIndex == null) {
      setState(() => _compareFirstIndex = index);
      HapticFeedback.selectionClick();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Первый снимок выбран. Теперь выбери второй.')),
      );
      return;
    }
    if (_compareFirstIndex == index) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выбери другой снимок для сравнения.')),
      );
      return;
    }
    final first = photos[_compareFirstIndex!];
    final second = photos[index];
    setState(() {
      _compareMode = false;
      _compareFirstIndex = null;
      _activeIndex = index;
    });
    HapticFeedback.selectionClick();
    _showSliderComparison(first, second);
  }

  void _cancelCompareSelection() {
    setState(() {
      _compareMode = false;
      _compareFirstIndex = null;
    });
  }

  void _showSliderComparison(FitnessPhoto first, FitnessPhoto second) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .88),
      builder: (dialogContext) => Dialog(
        backgroundColor: _dark ? _darkSurface : _lightCanvas,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 16, 15, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'СРАВНЕНИЕ ФОТОГРАФИЙ',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 8,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'До / После',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 23,
                            letterSpacing: -.7,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: Icon(Icons.close_rounded, color: _muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: MediaQuery.of(dialogContext).size.height * .52,
                width: double.infinity,
                child: _BeforeAfterSlider(
                  before: _photoImage(first.imageUrl),
                  after: _photoImage(second.imageUrl),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _compareCaption('01  /  ДО', first),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _compareCaption('02  /  ПОСЛЕ', second),
                  ),
                ],
              ),
              if (first.weight != null && second.weight != null) ...[
                const SizedBox(height: 13),
                Container(height: 1, color: _line),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'ИЗМЕНЕНИЕ ВЕСА',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${first.weight!.toStringAsFixed(1)} → ${second.weight!.toStringAsFixed(1)} кг',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _compareCaption(String title, FitnessPhoto photo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _accent,
            fontSize: 8,
            letterSpacing: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          _dateLabel(photo.date),
          style: TextStyle(
            color: _ink,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  void _syncIndexFromScroll(int length, double viewportWidth) {
    if (!_railController.hasClients || length == 0 || _compareMode) return;
    // The nearest card to the viewport centre is the active focus. Dynamic
    // side padding allows both the newest and oldest photos to be centered.
    final sideSpace = ((viewportWidth - 204) / 2)
        .clamp(0.0, double.infinity)
        .toDouble();
    final centeredOffset =
        _railController.offset + viewportWidth / 2 - sideSpace - 102;
    final next = (centeredOffset / 213.0)
        .round()
        .clamp(0, length - 1)
        .toInt();
    if (next != _activeIndex && mounted) {
      setState(() => _activeIndex = next);
    }
  }

  void _openArchiveScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<FitnessProvider>.value(
          value: widget.provider,
          child: PhotoComparisonScreen(isDark: _dark),
        ),
      ),
    );
  }

  FitnessPhoto? _previousComparable(List<FitnessPhoto> photos, int index) {
    if (index < 0 || index >= photos.length) return null;
    final current = photos[index];
    for (var i = index + 1; i < photos.length; i++) {
      if (current.poseCategory == null ||
          photos[i].poseCategory == current.poseCategory) {
        return photos[i];
      }
    }
    return null;
  }

  FitnessPhoto? _previousWithWeight(List<FitnessPhoto> photos, int index) {
    for (var i = index + 1; i < photos.length; i++) {
      if (photos[i].weight != null) return photos[i];
    }
    return null;
  }

  String _poseName(String? pose) {
    switch (pose) {
      case 'front':
        return 'Вид спереди';
      case 'back':
        return 'Вид сзади';
      case 'left':
        return 'Левый профиль';
      case 'right':
        return 'Правый профиль';
      case 'arms':
        return 'Руки';
      case 'legs':
        return 'Ноги';
      default:
        return 'Фото прогресса';
    }
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.${date.year}';

  String _dayWord(int value) {
    final n = value.abs() % 100;
    final last = n % 10;
    if (n > 10 && n < 20) return 'дней';
    if (last == 1) return 'день';
    if (last >= 2 && last <= 4) return 'дня';
    return 'дней';
  }
}

class _Filter {
  final String key;
  final String label;
  const _Filter(this.key, this.label);
}

class _Measurement {
  final String label;
  final double? value;
  const _Measurement(this.label, this.value);
}


class _BeforeAfterSlider extends StatefulWidget {
  final Widget before;
  final Widget after;

  const _BeforeAfterSlider({
    required this.before,
    required this.after,
  });

  @override
  State<_BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<_BeforeAfterSlider> {
  double _position = .5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _setPosition(details.localPosition.dx, width),
          onHorizontalDragUpdate: (details) =>
              _setPosition(_position * width + details.delta.dx, width),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.after,
                ClipRect(
                  clipper: _BeforeClipper(_position),
                  child: widget.before,
                ),
                Positioned(
                  left: (width * _position) - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: Colors.white),
                ),
                Positioned(
                  left: (width * _position) - 20,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .25),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.drag_indicator_rounded,
                        color: Color(0xFF172015),
                        size: 22,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: _tag('ДО'),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: _tag('ПОСЛЕ'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _setPosition(double x, double width) {
    setState(() => _position = (x / width).clamp(.02, .98).toDouble());
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          letterSpacing: 1,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _BeforeClipper extends CustomClipper<Rect> {
  final double position;
  const _BeforeClipper(this.position);

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * position, size.height);

  @override
  bool shouldReclip(covariant _BeforeClipper oldClipper) =>
      oldClipper.position != position;
}

class _TimeRayPainter extends CustomPainter {
  final int count;
  final int selected;
  final Color color;
  final Color inactive;

  const _TimeRayPainter({
    required this.count,
    required this.selected,
    required this.color,
    required this.inactive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (count < 2) return;
    final y = size.height / 2;
    final step = size.width / (count - 1);
    for (var i = 0; i < count - 1; i++) {
      final x1 = step * i;
      final x2 = step * (i + 1);
      final distance = (i - selected).abs();
      final activeSegment = i == selected || i + 1 == selected;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = activeSegment ? 1.6 : 1
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: activeSegment
              ? [color.withValues(alpha: .95), color.withValues(alpha: .12)]
              : [
            inactive.withValues(alpha: .0),
            inactive.withValues(alpha: .65 / (distance + 1)),
          ],
        ).createShader(Rect.fromLTRB(x1, y - 1, x2, y + 1));
      canvas.drawLine(Offset(x1, y), Offset(x2, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TimeRayPainter oldDelegate) =>
      oldDelegate.count != count ||
          oldDelegate.selected != selected ||
          oldDelegate.color != color ||
          oldDelegate.inactive != inactive;
}

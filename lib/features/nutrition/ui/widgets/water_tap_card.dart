
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class WaterTapCard extends StatefulWidget {
  final int totalMl;
  final int goalMl;
  final Future<void> Function(int ml) onAdd;

  const WaterTapCard({
    super.key,
    required this.totalMl,
    required this.goalMl,
    required this.onAdd,
  });

  @override
  State<WaterTapCard> createState() => _WaterTapCardState();
}

class _WaterTapCardState extends State<WaterTapCard>
    with TickerProviderStateMixin {
  static const Color _background = Color(0xFF07151B);
  static const Color _cyan = Color(0xFF64E7E4);
  static const Color _cyanBright = Color(0xFFB1FFF5);
  static const Color _blue = Color(0xFF55B9E9);
  static const Color _muted = Color(0xFF77949B);
  static const Color _white = Color(0xFFF0FAFA);

  static const int _pourMs = 1900;
  static const int _pulseGapMs = 180;
  static const int _impactDelayMs = 28;

  late final AnimationController _ambient;
  late final AnimationController _pour;
  late final Animation<double> _pourCurve;

  int _displayMl = 0;
  int _pourAmount = 0;
  int _pourStartMl = 0;

  int _nextPulseMs = 0;
  int _lastFireMs = -1000;

  bool _pouring = false;

  double get _progress {
    if (widget.goalMl <= 0) return 0;
    return (_displayMl / widget.goalMl).clamp(0.0, 1.0);
  }

  int get _remaining => math.max(0, widget.goalMl - _displayMl);

  bool get _goalReached =>
      widget.goalMl > 0 && _displayMl >= widget.goalMl;

  @override
  void initState() {
    super.initState();

    _displayMl = widget.totalMl;

    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _pour = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _pourMs),
    );

    _pourCurve = CurvedAnimation(
      parent: _pour,
      curve: Curves.easeInOutCubic,
    );

    _pour.addListener(_onPourTick);
  }

  @override
  void didUpdateWidget(covariant WaterTapCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_pouring && widget.totalMl != _displayMl) {
      _displayMl = widget.totalMl;
    }
  }

  @override
  void dispose() {
    _pour.removeListener(_onPourTick);
    _ambient.dispose();
    _pour.dispose();
    super.dispose();
  }

  // ================================================================
  // ЕДИНЫЙ ТАКТ НАЛИВА: ЦИФРЫ + ВИБРАЦИЯ
  // ================================================================

  void _onPourTick() {
    if (!mounted || !_pouring) return;

    final t = _pourCurve.value;
    final ml = (_pourStartMl + _pourAmount * t).round();

    if (ml != _displayMl) {
      setState(() => _displayMl = ml);
    }

    final elapsedMs = (_pour.value * _pourMs).round();

    while (_nextPulseMs < _pourMs && elapsedMs >= _nextPulseMs) {
      _firePulse();
      _nextPulseMs += _pulseGapMs;
    }
  }

  void _firePulse({bool last = false}) {
    final now = (_pour.value * _pourMs).round();

    if (!last && now - _lastFireMs < 45) return;

    _lastFireMs = now;

    try {
      HapticFeedback.vibrate();

      Future.delayed(
        const Duration(milliseconds: _impactDelayMs),
            () {
          if (!mounted) return;

          try {
            HapticFeedback.heavyImpact();
          } catch (_) {}
        },
      );
    } catch (_) {
      // Вибрация не должна прерывать добавление воды.
    }
  }

  Future<void> _addWater(int ml) async {
    if (_pouring || ml <= 0) return;

    _pour.reset();

    _pourStartMl = _displayMl;
    _nextPulseMs = _pulseGapMs;
    _lastFireMs = -1000;

    setState(() {
      _pouring = true;
      _pourAmount = ml;
    });

    _firePulse();

    final addFuture = widget.onAdd(ml);
    addFuture.catchError((_) {});

    try {
      await _pour.forward(from: 0);
      await addFuture;

      if (!mounted) return;

      setState(() {
        _displayMl = _pourStartMl + ml;
        _pouring = false;
        _pourAmount = 0;
      });

      _firePulse(last: true);

      if (_goalReached) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (!mounted) return;

          try {
            HapticFeedback.vibrate();
          } catch (_) {}
        });
      }
    } catch (error) {
      if (!mounted) return;

      _pour.reset();

      setState(() {
        _displayMl = _pourStartMl;
        _pouring = false;
        _pourAmount = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF243B42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: Color(0xFFFFB49D),
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Не удалось добавить воду. Попробуй ещё раз.',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _openCustomAmount() async {
    if (_pouring) return;

    final controller = TextEditingController();

    try {
      final result = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _CustomWaterSheet(
          controller: controller,
          cyan: _cyan,
          cyanBright: _cyanBright,
          background: _background,
        ),
      );

      if (!mounted || result == null || result <= 0) return;

      await _addWater(result);
    } finally {
      controller.dispose();
    }
  }

  String _formatNumber(int value) {
    final text = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) {
        buffer.write(' ');
      }

      buffer.write(text[i]);
    }

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: _cyan.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: _cyan.withValues(alpha: 0.035),
            blurRadius: 34,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 17),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) =>
                    _buildWaterOrb(_progress, diameter: constraints.maxWidth),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _buildCompactStatistics(_progress),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _buildQuickActions(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaterOrb(double progress, {required double diameter}) {
    return GestureDetector(
      onTap: _pouring ? null : () => _addWater(250),
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: AnimatedBuilder(
          animation: Listenable.merge([_ambient, _pour]),
          builder: (context, child) {
            final sceneProgress = _pouring && widget.goalMl > 0
                ? ((_pourStartMl + _pourAmount * _pourCurve.value) /
                widget.goalMl)
                .clamp(0.0, 1.0)
                .toDouble()
                : progress;

            return Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              Color(0xFF17414A),
                              Color(0xFF0A2028),
                              Color(0xFF07151B),
                            ],
                            stops: [0.0, 0.66, 1.0],
                          ),
                        ),
                      ),
                      // Contain keeps the complete faucet + glass illustration
                      // visible inside the circular viewport.
                      Image.asset(
                        'assets/images/water_scene.webp',
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                        errorBuilder: (_, __, ___) => Center(
                          child: Icon(
                            Icons.water_drop_rounded,
                            color: _cyanBright.withValues(alpha: .75),
                            size: 48,
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _WaterScenePainter(
                            ambient: _ambient.value,
                            pour: _pourCurve.value,
                            progress: sceneProgress,
                            pouring: _pouring,
                            pourAmount: _pourAmount,
                            goalMl: widget.goalMl,
                            cyan: _cyan,
                            cyanBright: _cyanBright,
                            blue: _blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompactStatistics(double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'ВЫПИТО СЕГОДНЯ',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: _muted,
            fontSize: 8,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${_formatNumber(_displayMl)} мл',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _white,
              fontSize: 29,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.3,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'ЦЕЛЬ  ${_formatNumber(widget.goalMl)} МЛ',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: _cyanBright,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: .4,
          ),
        ),
        const SizedBox(height: 9),
        _buildProgressTrack(progress),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                _goalReached
                    ? 'Норма выполнена'
                    : 'Осталось ${_formatNumber(_remaining)} мл',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            InkWell(
              onTap: _pouring ? null : _openCustomAmount,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded,
                        color: _cyanBright, size: 13),
                    const SizedBox(width: 2),
                    Text(
                      'Своё',
                      style: GoogleFonts.inter(
                        color: _cyanBright,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _cyan.withValues(alpha: 0.18),
              ),
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: _cyan,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HYDRATION',
                  style: GoogleFonts.inter(
                    color: _cyan,
                    fontSize: 9,
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Водный баланс',
                  style: GoogleFonts.inter(
                    color: _white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: _goalReached
                  ? const Color(0xFF173E39)
                  : _cyan.withValues(alpha: 0.075),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _cyan.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _cyanBright,
                    boxShadow: [
                      BoxShadow(
                        color: _cyan.withValues(alpha: 0.65),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  _goalReached ? 'ЦЕЛЬ' : 'LIVE',
                  style: GoogleFonts.inter(
                    color: _cyanBright,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // WATER SCENE
  // ================================================================

  Widget _buildScene(double progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: SizedBox(
        // 360 px — высота только сцены, не всей карточки.
        height: 360,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: Listenable.merge([_ambient, _pour]),
          builder: (context, child) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      gradient: RadialGradient(
                        center: const Alignment(0.05, 0.1),
                        radius: 0.9,
                        colors: [
                          _cyan.withValues(
                            alpha: 0.055 + progress * 0.055,
                          ),
                          const Color(0xFF0A2028),
                          _background,
                        ],
                        stops: const [0, 0.55, 1],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pouring ? null : () => _addWater(250),
                    child: Image.asset(
                      'assets/images/water_scene.webp',
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildImageFallback();
                      },
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _WaterScenePainter(
                        ambient: _ambient.value,
                        pour: _pourCurve.value,
                        progress: progress,
                        pouring: _pouring,
                        pourAmount: _pourAmount,
                        goalMl: widget.goalMl,
                        cyan: _cyan,
                        cyanBright: _cyanBright,
                        blue: _blue,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  top: 45,
                  bottom: 45,
                  child: _buildVerticalGauge(progress),
                ),
                Positioned(
                  top: 15,
                  right: 12,
                  child: IgnorePointer(
                    child: _buildSceneLabel(),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _pouring
                              ? 'ВОДА ДОБАВЛЯЕТСЯ'
                              : _goalReached
                              ? 'ДНЕВНАЯ ЦЕЛЬ ДОСТИГНУТА'
                              : 'КОСНИСЬ ИЗОБРАЖЕНИЯ · +250 МЛ',
                          key: ValueKey(
                            'hint_$_pouring$_goalReached',
                          ),
                          style: GoogleFonts.inter(
                            color: _cyanBright.withValues(alpha: 0.8),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_pouring)
                  Positioned(
                    right: 12,
                    bottom: 42,
                    child: IgnorePointer(
                      child: _buildPourIndicator(),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildImageFallback() {
    return Center(
      child: Container(
        width: 190,
        height: 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          gradient: RadialGradient(
            colors: [
              _cyan.withValues(alpha: 0.18),
              _blue.withValues(alpha: 0.04),
              Colors.transparent,
            ],
          ),
        ),
        child: Icon(
          Icons.water_drop_rounded,
          size: 70,
          color: _cyan.withValues(alpha: 0.55),
        ),
      ),
    );
  }

  Widget _buildSceneLabel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'YOUR DAILY',
          style: GoogleFonts.inter(
            color: _muted.withValues(alpha: 0.8),
            fontSize: 8,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'WATER LEVEL',
          style: GoogleFonts.inter(
            color: _cyanBright,
            fontSize: 9,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalGauge(double progress) {
    return SizedBox(
      width: 25,
      child: Column(
        children: [
          Text(
            '${(progress * 100).round()}%',
            style: GoogleFonts.inter(
              color: _cyanBright,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 9),
          Expanded(
            child: Container(
              width: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xFF268BA8),
                        Color(0xFF64E7E4),
                        Color(0xFFB4FFF4),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _cyan.withValues(alpha: 0.6),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Icon(
            Icons.water_drop_rounded,
            color: _cyan.withValues(alpha: 0.65),
            size: 13,
          ),
        ],
      ),
    );
  }

  Widget _buildPourIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xDD102A32),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _cyan.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.water_drop_rounded,
            size: 14,
            color: _cyanBright,
          ),
          const SizedBox(width: 6),
          Text(
            '+$_pourAmount мл',
            style: GoogleFonts.inter(
              color: _white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // STATISTICS
  // ================================================================

  Widget _buildStatistics(double progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(23, 4, 23, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ВЫПИТО СЕГОДНЯ',
                      style: GoogleFonts.inter(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _formatNumber(_displayMl),
                      style: GoogleFonts.inter(
                        color: _white,
                        fontSize: 39,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'ДНЕВНАЯ ЦЕЛЬ',
                      style: GoogleFonts.inter(
                        color: _muted,
                        fontSize: 9,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_formatNumber(widget.goalMl)} мл',
                      style: GoogleFonts.inter(
                        color: _cyanBright,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          _buildProgressTrack(progress),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(progress * 100).round()}% выполнено',
                style: GoogleFonts.inter(
                  color: _cyan.withValues(alpha: 0.85),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                widget.goalMl > 0
                    ? 'Осталось ${_formatNumber(_remaining)} мл'
                    : 'Цель не задана',
                style: GoogleFonts.inter(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressTrack(double progress) {
    return AnimatedBuilder(
      animation: _ambient,
      builder: (context, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.white.withValues(alpha: 0.065),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF247E99),
                          Color(0xFF48C6C9),
                          Color(0xFFB1FFF1),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _cyan.withValues(alpha: 0.38),
                          blurRadius: 9,
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: (_ambient.value * 150) % 180,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 35,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.38),
                                  Colors.transparent,
                                ],
                              ),
                            ),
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
      },
    );
  }

  // ================================================================
  // QUICK ACTIONS
  // ================================================================

  Widget _buildQuickActions() {
    const amounts = [200, 250, 330, 500];

    return Padding(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          for (int i = 0; i < amounts.length; i++) ...[
            Expanded(
              child: _QuickWaterButton(
                amount: amounts[i],
                enabled: !_pouring,
                primary: i == 2,
                onTap: () => _addWater(amounts[i]),
              ),
            ),
            if (i != amounts.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  // ================================================================
  // FOOTER
  // ================================================================

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 19, 22, 22),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _goalReached
                        ? _cyan.withValues(alpha: 0.13)
                        : Colors.white.withValues(alpha: 0.055),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    _goalReached
                        ? Icons.check_rounded
                        : Icons.flag_rounded,
                    color: _cyan,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _goalReached ? 'Отличный результат!' : 'Твоя цель',
                        style: GoogleFonts.inter(
                          color: _white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _goalReached
                            ? 'Норма воды выполнена'
                            : 'Продолжай поддерживать баланс',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _muted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _pouring ? null : _openCustomAmount,
              borderRadius: BorderRadius.circular(15),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _cyan.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _cyan.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      color: _cyanBright,
                      size: 17,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Своё',
                      style: GoogleFonts.inter(
                        color: _cyanBright,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// QUICK WATER BUTTON
// ================================================================

class _QuickWaterButton extends StatefulWidget {
  final int amount;
  final bool enabled;
  final bool primary;
  final VoidCallback onTap;

  const _QuickWaterButton({
    required this.amount,
    required this.enabled,
    required this.primary,
    required this.onTap,
  });

  @override
  State<_QuickWaterButton> createState() => _QuickWaterButtonState();
}

class _QuickWaterButtonState extends State<_QuickWaterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: widget.enabled
          ? (_) {
        setState(() => _pressed = false);
        widget.onTap();
      }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 130),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 39,
          decoration: BoxDecoration(
            color: widget.primary
                ? const Color(0xFF17434A)
                : const Color(0xFF10262D),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.primary
                  ? const Color(0xFF64E7E4).withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.075),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '+${widget.amount}',
                style: GoogleFonts.inter(
                  color: widget.primary
                      ? const Color(0xFFB1FFF1)
                      : Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  fontFeatures: const [
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'мл',
                style: GoogleFonts.inter(
                  color: const Color(0xFF77949B),
                  fontSize: 7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================
// CUSTOM AMOUNT SHEET
// ================================================================

class _CustomWaterSheet extends StatefulWidget {
  final TextEditingController controller;
  final Color cyan;
  final Color cyanBright;
  final Color background;

  const _CustomWaterSheet({
    required this.controller,
    required this.cyan,
    required this.cyanBright,
    required this.background,
  });

  @override
  State<_CustomWaterSheet> createState() => _CustomWaterSheetState();
}

class _CustomWaterSheetState extends State<_CustomWaterSheet> {
  int? _selectedPreset;

  static const List<int> _presets = [
    150, 200, 300, 400, 500, 750,
  ];

  int? get _amount {
    final value = int.tryParse(widget.controller.text.trim());

    if (value == null || value < 1 || value > 5000) {
      return null;
    }

    return value;
  }

  void _selectPreset(int value) {
    HapticFeedback.selectionClick();

    setState(() {
      _selectedPreset = value;
      widget.controller.text = value.toString();
    });
  }

  void _submit() {
    final amount = _amount;
    if (amount == null) return;

    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(23, 12, 23, 28),
        decoration: BoxDecoration(
          color: widget.background,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(30),
          ),
          border: Border.all(
            color: widget.cyan.withValues(alpha: 0.17),
          ),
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
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: widget.cyan.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.water_drop_rounded,
                      color: widget.cyanBright,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Свой объём',
                          style: GoogleFonts.inter(
                            color: const Color(0xFFF0FAFA),
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Укажи, сколько воды ты выпил',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF77949B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              Text(
                'БЫСТРЫЙ ВЫБОР',
                style: GoogleFonts.inter(
                  color: const Color(0xFF77949B),
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final preset in _presets)
                    _PresetChip(
                      value: preset,
                      selected: _selectedPreset == preset,
                      onTap: () => _selectPreset(preset),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'ОБЪЁМ В МИЛЛИЛИТРАХ',
                style: GoogleFonts.inter(
                  color: const Color(0xFF77949B),
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: widget.controller,
                keyboardType: TextInputType.number,
                style: GoogleFonts.inter(
                  color: const Color(0xFFF0FAFA),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [
                    FontFeature.tabularFigures(),
                  ],
                ),
                onChanged: (_) {
                  setState(() => _selectedPreset = null);
                },
                decoration: InputDecoration(
                  hintText: 'Например, 350',
                  hintStyle: GoogleFonts.inter(
                    color: const Color(0xFF526D75),
                    fontSize: 17,
                  ),
                  suffixText: 'мл',
                  suffixStyle: GoogleFonts.inter(
                    color: widget.cyanBright,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF10262D),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 17,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide(
                      color: widget.cyan.withValues(alpha: 0.14),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide(
                      color: widget.cyan.withValues(alpha: 0.14),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(17),
                    borderSide: BorderSide(
                      color: widget.cyan.withValues(alpha: 0.65),
                      width: 1.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Можно добавить от 1 до 5000 мл за раз',
                style: GoogleFonts.inter(
                  color: const Color(0xFF617D85),
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _amount == null ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.cyan,
                    disabledBackgroundColor: const Color(0xFF29434A),
                    foregroundColor: const Color(0xFF062027),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: Text(
                    'Добавить воду',
                    style: GoogleFonts.inter(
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
}

class _PresetChip extends StatelessWidget {
  final int value;
  final bool selected;
  final VoidCallback onTap;

  const _PresetChip({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF64E7E4);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: selected
                ? cyan.withValues(alpha: 0.15)
                : const Color(0xFF10262D),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? cyan.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Text(
            '$value мл',
            style: GoogleFonts.inter(
              color: selected
                  ? const Color(0xFFB1FFF1)
                  : const Color(0xFFB8CCCF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ================================================================
// REALISTIC WATER SCENE PAINTER
// ================================================================

class _WaterScenePainter extends CustomPainter {
  final double ambient;
  final double pour;
  final double progress;
  final bool pouring;
  final int pourAmount;
  final int goalMl;

  final Color cyan;
  final Color cyanBright;
  final Color blue;

  _WaterScenePainter({
    required this.ambient,
    required this.pour,
    required this.progress,
    required this.pouring,
    required this.pourAmount,
    required this.goalMl,
    required this.cyan,
    required this.cyanBright,
    required this.blue,
  });

  static const double _glassTop = 0.535;
  static const double _glassBottom = 0.850;

  double get _fill => progress.clamp(0.0, 1.0);

  double get _phase => ambient * math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    _drawAtmosphere(canvas, size);
    _drawGlassLiquid(canvas, size);

    if (pouring) {
      _drawWaterStream(canvas, size);
    }

    _drawCaustics(canvas, size);
    _drawParticles(canvas, size);

    if (pouring) {
      _drawImpact(canvas, size);
    }

    if (progress >= 0.98) {
      _drawGoalGlow(canvas, size);
    }
  }

  Rect _imageRect(Size size) {
    const imageSize = Size(1024, 1536);

    final fitted = applyBoxFit(
      BoxFit.contain,
      imageSize,
      size,
    );

    return Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
  }

  Offset _p(Rect rect, double x, double y) {
    return Offset(
      rect.left + rect.width * x,
      rect.top + rect.height * y,
    );
  }

  Path _glassPath(Rect rect) {
    final topLeft = _p(rect, 0.225, 0.535);
    final topRight = _p(rect, 0.574, 0.535);
    final bottomRight = _p(rect, 0.510, 0.842);
    final bottomLeft = _p(rect, 0.305, 0.842);

    return Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..cubicTo(
        _p(rect, 0.565, 0.620).dx,
        _p(rect, 0.565, 0.620).dy,
        _p(rect, 0.535, 0.755).dx,
        _p(rect, 0.535, 0.755).dy,
        bottomRight.dx,
        bottomRight.dy,
      )
      ..quadraticBezierTo(
        _p(rect, 0.410, 0.858).dx,
        _p(rect, 0.410, 0.858).dy,
        bottomLeft.dx,
        bottomLeft.dy,
      )
      ..cubicTo(
        _p(rect, 0.280, 0.755).dx,
        _p(rect, 0.280, 0.755).dy,
        _p(rect, 0.245, 0.620).dx,
        _p(rect, 0.245, 0.620).dy,
        topLeft.dx,
        topLeft.dy,
      )
      ..close();
  }

  // --------------------------------------------------------------
  // ЖИДКОСТЬ В СТАКАНЕ
  // --------------------------------------------------------------

  void _drawGlassLiquid(Canvas canvas, Size size) {
    final rect = _imageRect(size);
    final fill = _fill;

    if (fill <= 0.001) return;

    final glass = _glassPath(rect);

    final topY = rect.top + rect.height * _glassTop;
    final bottomY = rect.top + rect.height * _glassBottom;
    final levelY = bottomY - (bottomY - topY) * fill;

    canvas.save();
    canvas.clipPath(glass);

    final liquidRect = Rect.fromLTRB(
      rect.left + rect.width * 0.20,
      levelY - 5,
      rect.left + rect.width * 0.60,
      bottomY + rect.height * 0.02,
    );

    final liquidPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xBCE7FFFF),
          Color(0xA65EDFED),
          Color(0xD52B9DBB),
          Color(0xF01A6688),
          Color(0xF91A476A),
        ],
        stops: [0.0, 0.12, 0.40, 0.78, 1.0],
      ).createShader(liquidRect);

    canvas.drawRect(liquidRect, liquidPaint);

    canvas.drawRect(
      liquidRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.45, -0.65),
          radius: 1.0,
          colors: [
            Colors.white.withValues(alpha: 0.23),
            cyan.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(liquidRect),
    );

    for (int i = 0; i < 3; i++) {
      final x = 0.265 + i * 0.17;

      final reflection = Rect.fromLTWH(
        rect.left + rect.width * x,
        levelY + 9,
        rect.width * 0.018,
        math.max(1, bottomY - levelY - 15),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          reflection,
          const Radius.circular(10),
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.075),
      );
    }

    final waveAmplitude = pouring ? 4.8 : 1.5;
    final surface = Path();

    for (int i = 0; i <= 80; i++) {
      final x = 0.20 + i / 80 * 0.40;

      final wave1 = math.sin(
        x * 25 + _phase * (pouring ? 2.0 : 0.65),
      ) * waveAmplitude;

      final wave2 = math.sin(
        x * 47 - _phase * 1.3,
      ) * waveAmplitude * 0.25;

      final y = levelY + wave1 + wave2;

      final point = Offset(
        rect.left + rect.width * x,
        y,
      );

      if (i == 0) {
        surface.moveTo(point.dx, point.dy);
      } else {
        surface.lineTo(point.dx, point.dy);
      }
    }

    final surfaceArea = Path.from(surface)
      ..lineTo(rect.left + rect.width * 0.60, bottomY)
      ..lineTo(rect.left + rect.width * 0.20, bottomY)
      ..close();

    canvas.drawPath(
      surfaceArea,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xA9AFFFFF),
            Color(0x553BD2EA),
          ],
        ).createShader(liquidRect),
    );

    canvas.drawPath(
      surface,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          1.4,
        ),
    );

    canvas.drawPath(
      surface,
      Paint()
        ..color = cyanBright.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          3,
        ),
    );

    for (int i = 0; i < 5; i++) {
      final x = 0.30 + i * 0.052;

      final y = levelY +
          (bottomY - levelY) * (0.25 + (i % 3) * 0.18);

      final line = Path()
        ..moveTo(
          rect.left + rect.width * x,
          y,
        )
        ..cubicTo(
          rect.left + rect.width * (x + 0.015),
          y + 8,
          rect.left + rect.width * (x - 0.012),
          y + 18,
          rect.left + rect.width * (x + 0.002),
          y + 27,
        );

      canvas.drawPath(
        line,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.13)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            2,
          ),
      );
    }

    for (int i = 0; i < 18; i++) {
      final seed = i * 19.17;
      final x = 0.31 + (i % 5) * 0.045;
      final travel = (ambient * 1.35 + i * 0.137) % 1.0;

      final y = bottomY -
          (bottomY - levelY) * (0.12 + travel * 0.78);

      final radius = 1.1 + (i % 4) * 0.65;

      final opacity = (
          0.12 + math.sin(seed + _phase).abs() * 0.30
      ).clamp(0.0, 0.4);

      final center = Offset(
        rect.left + rect.width * x,
        y,
      );

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );

      canvas.drawCircle(
        center.translate(-radius * 0.3, -radius * 0.3),
        radius * 0.24,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity),
      );
    }

    final bottomCenter = Offset(
      rect.left + rect.width * 0.41,
      bottomY - 5,
    );

    final bottomOval = Rect.fromCenter(
      center: bottomCenter,
      width: rect.width * 0.34,
      height: rect.height * 0.06,
    );

    canvas.drawOval(
      bottomOval,
      Paint()
        ..shader = RadialGradient(
          colors: [
            cyanBright.withValues(alpha: 0.25),
            Colors.transparent,
          ],
        ).createShader(bottomOval),
    );

    canvas.restore();
  }

  // --------------------------------------------------------------
  // ОБЪЁМНАЯ СТРУЯ ВОДЫ
  // --------------------------------------------------------------

  void _drawWaterStream(Canvas canvas, Size size) {
    final rect = _imageRect(size);
    final t = pour.clamp(0.0, 1.0);

    final topY = rect.top + rect.height * _glassTop;
    final bottomY = rect.top + rect.height * _glassBottom;
    final levelY = bottomY - (bottomY - topY) * _fill;

    final start = _p(rect, 0.435, 0.305);

    final end = Offset(
      rect.left + rect.width * 0.405,
      levelY - 2,
    );

    final appearance = Curves.easeOutCubic.transform(
      (t / 0.20).clamp(0.0, 1.0),
    );

    final disappearance = t > 0.90
        ? 1 - Curves.easeIn.transform((t - 0.90) / 0.10)
        : 1.0;

    final opacity = (appearance * disappearance).clamp(0.0, 1.0);
    final height = end.dy - start.dy;
    final flowPhase = t * 38;

    final centerPath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        start.dx - 1.5,
        start.dy + height * 0.32,
        end.dx + 4,
        start.dy + height * 0.70,
        end.dx,
        end.dy,
      );

    final outline = Path();
    const segments = 36;

    final leftPoints = <Offset>[];
    final rightPoints = <Offset>[];

    for (int i = 0; i <= segments; i++) {
      final u = i / segments;

      final point = _cubic(
        start,
        Offset(start.dx - 1.5, start.dy + height * 0.32),
        Offset(end.dx + 4, start.dy + height * 0.70),
        end,
        u,
      );

      final width = (
          2.2 +
              1.0 * math.sin(u * math.pi) +
              0.45 * math.sin(flowPhase + u * 19)
      );

      final dx = end.dx - start.dx;
      final dy = height;
      final length = math.sqrt(dx * dx + dy * dy);

      final nx = dy / length;
      final ny = -dx / length;

      leftPoints.add(
        Offset(
          point.dx + nx * width,
          point.dy + ny * width,
        ),
      );

      rightPoints.add(
        Offset(
          point.dx - nx * width * 0.75,
          point.dy - ny * width * 0.75,
        ),
      );
    }

    outline.moveTo(leftPoints.first.dx, leftPoints.first.dy);

    for (final point in leftPoints.skip(1)) {
      outline.lineTo(point.dx, point.dy);
    }

    for (final point in rightPoints.reversed) {
      outline.lineTo(point.dx, point.dy);
    }

    outline.close();

    canvas.drawPath(
      centerPath,
      Paint()
        ..color = cyan.withValues(alpha: 0.36 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          8,
        ),
    );

    canvas.drawPath(
      outline,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFF8BF7FF).withValues(alpha: 0.42 * opacity),
            const Color(0xFFD8FFFF).withValues(alpha: 0.85 * opacity),
            const Color(0xFF64CFEA).withValues(alpha: 0.55 * opacity),
          ],
        ).createShader(
          Rect.fromPoints(start, end),
        ),
    );

    canvas.drawPath(
      centerPath,
      Paint()
        ..color = const Color(0xFFDFFFFF).withValues(
          alpha: 0.83 * opacity,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    final highlight = Path()
      ..moveTo(start.dx - 0.7, start.dy + 2)
      ..cubicTo(
        start.dx - 1,
        start.dy + height * 0.30,
        end.dx + 2,
        start.dy + height * 0.65,
        end.dx - 0.8,
        end.dy - 3,
      );

    canvas.drawPath(
      highlight,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.90 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < 3; i++) {
      final u = ((t * 1.7 + i * 0.34) % 1.0);

      final point = _cubic(
        start,
        Offset(start.dx - 1.5, start.dy + height * 0.32),
        Offset(end.dx + 4, start.dy + height * 0.70),
        end,
        u,
      );

      final radius = 1.0 + (i % 2) * 0.6;

      canvas.drawCircle(
        point,
        radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8 * opacity)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            1.2,
          ),
      );
    }

    for (int i = 0; i < 5; i++) {
      final phase = (t * 1.8 + i * 0.21) % 1.0;

      final dropY = end.dy - 12 + phase * 25;
      final dropX = end.dx + math.sin(t * 20 + i * 2) * 3;

      final dropOpacity = (
          math.sin(phase * math.pi) * opacity
      ).clamp(0.0, 1.0);

      if (dropOpacity <= 0.01) continue;

      canvas.save();
      canvas.translate(dropX, dropY);
      canvas.rotate(-0.12 + math.sin(t * 15 + i) * 0.15);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 2.3,
          height: 5.2,
        ),
        Paint()
          ..color = const Color(0xFFC9FFFF).withValues(
            alpha: dropOpacity,
          ),
      );

      canvas.drawCircle(
        const Offset(-0.3, -1.2),
        0.65,
        Paint()
          ..color = Colors.white.withValues(alpha: dropOpacity),
      );

      canvas.restore();
    }

    canvas.drawCircle(
      end,
      7,
      Paint()
        ..color = cyanBright.withValues(alpha: 0.32 * opacity)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          7,
        ),
    );
  }

  Offset _cubic(
      Offset p0,
      Offset p1,
      Offset p2,
      Offset p3,
      double t,
      ) {
    final u = 1 - t;

    return Offset(
      u * u * u * p0.dx +
          3 * u * u * t * p1.dx +
          3 * u * t * t * p2.dx +
          t * t * t * p3.dx,
      u * u * u * p0.dy +
          3 * u * u * t * p1.dy +
          3 * u * t * t * p2.dy +
          t * t * t * p3.dy,
    );
  }

  // --------------------------------------------------------------
  // УДАР СТРУИ И ВСПЛЕСК
  // --------------------------------------------------------------

  void _drawImpact(Canvas canvas, Size size) {
    final rect = _imageRect(size);

    final topY = rect.top + rect.height * _glassTop;
    final bottomY = rect.top + rect.height * _glassBottom;
    final levelY = bottomY - (bottomY - topY) * _fill;

    final center = Offset(
      rect.left + rect.width * 0.405,
      levelY,
    );

    final t = pour.clamp(0.0, 1.0);
    final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 12);

    for (int i = 0; i < 3; i++) {
      final ringProgress = ((t * 2.8 + i * 0.34) % 1.0);
      final radius = 5 + ringProgress * 24;

      final opacity = (
          (1 - ringProgress) * 0.55
      ).clamp(0.0, 1.0);

      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: radius * 2.1,
          height: radius * 0.48,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = cyanBright.withValues(alpha: opacity),
      );
    }

    for (int i = 0; i < 11; i++) {
      final angle = math.pi * 2 * i / 11 + t * 9;
      final distance = 7 + pulse * 10 + (i % 3) * 3;

      final point = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance * 0.48,
      );

      final radius = 1.0 + (i % 3) * 0.45;

      canvas.drawCircle(
        point,
        radius,
        Paint()
          ..color = cyanBright.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            1.3,
          ),
      );
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: 25 + pulse * 9,
        height: 8 + pulse * 4,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          5,
        ),
    );

    for (int i = 0; i < 8; i++) {
      final seed = i * 1.7;
      final life = (t * 2.2 + i * 0.13) % 1.0;
      final distance = life * (12 + (i % 4) * 7);

      final x = center.dx + math.cos(seed * 3) * distance;
      final y = center.dy -
          math.sin(life * math.pi * 0.85) * distance;

      final opacity = (
          math.sin(life * math.pi) * 0.85
      ).clamp(0.0, 1.0);

      if (opacity < 0.02) continue;

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 2,
          height: 4,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: opacity),
      );
    }
  }

  // --------------------------------------------------------------
  // АТМОСФЕРА
  // --------------------------------------------------------------

  void _drawAtmosphere(Canvas canvas, Size size) {
    final center = Offset(
      size.width * (0.50 + math.sin(_phase) * 0.035),
      size.height * (0.47 + math.cos(_phase * 0.7) * 0.025),
    );

    final radius = size.width * (0.34 + progress * 0.08);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            cyan.withValues(alpha: 0.045 + progress * 0.045),
            blue.withValues(alpha: 0.018),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: center,
            radius: radius,
          ),
        ),
    );
  }

  // --------------------------------------------------------------
  // ПОДВИЖНЫЕ СВЕТОВЫЕ ОТРАЖЕНИЯ
  // --------------------------------------------------------------

  void _drawCaustics(Canvas canvas, Size size) {
    for (int i = 0; i < 7; i++) {
      final x = size.width *
          (0.24 +
              (i % 4) * 0.17 +
              math.sin(_phase + i * 1.4) * 0.025);

      final y = size.height *
          (0.22 +
              (i % 3) * 0.19 +
              math.cos(_phase * 0.8 + i) * 0.025);

      final width = 17.0 + (i % 3) * 9.0;
      final height = 4.0 + (i % 2) * 3.0;

      final opacity = (0.035 + progress * 0.045) *
          (0.65 + 0.35 * math.sin(_phase + i).abs());

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(_phase + i) * 0.35);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: width,
          height: height,
        ),
        Paint()
          ..color = cyanBright.withValues(alpha: opacity)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            5,
          ),
      );

      canvas.restore();
    }
  }

  // --------------------------------------------------------------
  // МЕЛКИЕ ЧАСТИЦЫ
  // --------------------------------------------------------------

  void _drawParticles(Canvas canvas, Size size) {
    for (int i = 0; i < 24; i++) {
      final seed = i * 17.31;

      final xBase = math.sin(seed * 1.71) * 0.5 + 0.5;
      final yBase = math.cos(seed * 0.93) * 0.5 + 0.5;

      final drift = math.sin(_phase + seed) * 0.012;
      final rise = ambient * (0.15 + (i % 4) * 0.04);

      final x = size.width * (0.12 + xBase * 0.76 + drift);
      final y = size.height * (0.18 + ((yBase + rise) % 0.68));

      final radius = 0.7 + (i % 3) * 0.55;

      final opacity = (
          0.10 +
              progress * 0.13 +
              math.sin(_phase + seed).abs() * 0.12
      ).clamp(0.0, 0.35);

      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..color = (i % 3 == 0 ? cyanBright : blue)
              .withValues(alpha: opacity)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            1,
          ),
      );
    }
  }

  void _drawGoalGlow(Canvas canvas, Size size) {
    final pulse = 0.5 + 0.5 * math.sin(_phase);

    final center = Offset(
      size.width * 0.5,
      size.height * 0.48,
    );

    final radius = size.width * 0.28;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            cyanBright.withValues(alpha: 0.045 + pulse * 0.025),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: center,
            radius: radius,
          ),
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _WaterScenePainter oldDelegate) {
    return oldDelegate.ambient != ambient ||
        oldDelegate.pour != pour ||
        oldDelegate.progress != progress ||
        oldDelegate.pouring != pouring ||
        oldDelegate.pourAmount != pourAmount ||
        oldDelegate.goalMl != goalMl;
  }
}

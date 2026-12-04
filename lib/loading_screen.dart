import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoadingScreen extends StatefulWidget {
  final ValueNotifier<double> progress;
  const LoadingScreen({super.key, required this.progress});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _glowController;
  late final AnimationController _progressController;

  double _displayedProgress = 0.0;
  int _lastVibrationPercent = 0;

  static const _platform =
  MethodChannel('com.example.zal_life/vibration');

  @override
  void initState() {
    super.initState();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    // Единственный источник плавности: 0 → 100% ровно за 3 секунды.
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..addListener(_updateDisplayed);

    widget.progress.addListener(_updateDisplayed);
    _progressController.forward(from: 0);
  }

  void _updateDisplayed() {
    if (!mounted) return;

    final animValue = _progressController.value;
    final realValue = widget.progress.value;
    final displayed = animValue < realValue ? animValue : realValue;

    if ((displayed - _displayedProgress).abs() < 0.0005) return;

    setState(() => _displayedProgress = displayed);

    final currentPercent = (_displayedProgress * 100).floor();
    while (_lastVibrationPercent + 5 <= currentPercent) {
      _lastVibrationPercent += 5;
      _fireVibration(_lastVibrationPercent);
    }
  }

  void _fireVibration(int percent) {
    final t = (percent / 100.0).clamp(0.0, 1.0);
    final durationMs = (25 + t * 30).round();
    final amplitude = (60 + t * 195).round().clamp(1, 255);

    _platform.invokeMethod('vibrate', {
      'duration': durationMs,
      'amplitude': amplitude,
    }).catchError((_) {
      HapticFeedback.lightImpact();
    });
  }

  @override
  void dispose() {
    widget.progress.removeListener(_updateDisplayed);
    _progressController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  String _statusText() {
    final p = _displayedProgress;
    if (p < 0.30) return 'ПРОБУЖДЕНИЕ';
    if (p < 0.60) return 'СИНХРОНИЗАЦИЯ';
    if (p < 0.90) return 'ПОДГОТОВКА';
    if (p < 1.0) return 'ПОЧТИ ГОТОВО';
    return 'ГОТОВО';
  }

  @override
  Widget build(BuildContext context) {
    final percentInt =
    (_displayedProgress * 100).round().clamp(0, 100);

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF050505),
              Color(0xFF0A0A0A),
              Color(0xFF121212),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Мягкое радиальное свечение в центре — «дышит»
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _glowController,
                builder: (context, _) {
                  final intensity = 0.04 + _glowController.value * 0.04;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.3),
                        radius: 0.9,
                        colors: [
                          const Color(0xFFFF5500).withOpacity(intensity),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Кинематографичный вигнет сверху/снизу
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.35),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withOpacity(0.55),
                      ],
                      stops: const [0.0, 0.2, 0.8, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildImageCircle(),
                  const SizedBox(height: 90),
                  _buildProgressLine(percentInt),
                  const SizedBox(height: 20),
                  _buildStatusLabel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageCircle() {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) {
        final progressBoost = _displayedProgress * 0.35;
        final glowIntensity =
        (0.25 + _glowController.value * 0.35 + progressBoost)
            .clamp(0.0, 1.0);
        final scale = 1.0 + (_glowController.value * 0.03);

        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Внешнее свечение — разрастается вместе с прогрессом
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                        const Color(0xFFFF5500).withOpacity(glowIntensity),
                        blurRadius: 50,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),

                // Кольцо прогресса с градиентом и светящимся остриём
                CustomPaint(
                  size: const Size(180, 180),
                  painter: _ProgressArcPainter(progress: _displayedProgress),
                ),

                // Круглая картинка с тонкой рамкой
                Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF1A1A1A),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.05),
                      width: 1,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/nature_hero21.jpg',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(
                            Icons.image_not_supported_rounded,
                            color: Color(0xFFFF5500),
                            size: 40,
                          ),
                        );
                      },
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

  Widget _buildProgressLine(int percentInt) {
    return SizedBox(
      width: 280,
      child: Column(
        children: [
          // Тонкая линия прогресса + светящаяся точка на конце
          SizedBox(
            height: 6,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Трек
                Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                // Заполнение с градиентом и мягким свечением
                FractionallySizedBox(
                  widthFactor: _displayedProgress.clamp(0.0, 1.0),
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFF5500),
                          Color(0xFFFF8844),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(1),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF5500).withOpacity(0.55),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                // Светящаяся точка на острие
                if (_displayedProgress > 0.01 &&
                    _displayedProgress < 0.995)
                  Positioned(
                    left: (280 * _displayedProgress).clamp(0, 274) - 4,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFCCAA),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF5500).withOpacity(0.9),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: const Color(0xFFFF8844).withOpacity(0.5),
                            blurRadius: 22,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ZAL LIFE ─── 75%
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 1,
                    color: const Color(0xFFFF5500).withOpacity(0.5),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'ZAL LIFE',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      letterSpacing: 5.0,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              Text(
                '$percentInt%',
                style: const TextStyle(
                  color: Color(0xFFFF5500),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLabel() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: Text(
        _statusText(),
        key: ValueKey(_statusText()),
        style: TextStyle(
          color: Colors.white.withOpacity(0.32),
          fontSize: 10,
          letterSpacing: 4.0,
          fontWeight: FontWeight.w600,
          height: 1.0,
        ),
      ),
    );
  }
}

class _ProgressArcPainter extends CustomPainter {
  final double progress;
  _ProgressArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Тонкий трек кольца
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withOpacity(0.06);
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    // Заполняющая дуга с градиентом
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: const [
          Color(0xFFFF5500),
          Color(0xFFFF7733),
          Color(0xFFFFAA66),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    // Светящееся остриё — пока не дошли до 100%
    if (progress < 0.999) {
      final tipAngle = startAngle + sweepAngle;
      final tip = Offset(
        center.dx + radius * math.cos(tipAngle),
        center.dy + radius * math.sin(tipAngle),
      );

      final glowPaint = Paint()
        ..color = const Color(0xFFFF7733).withOpacity(0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(tip, 5, glowPaint);

      final dotPaint = Paint()..color = const Color(0xFFFFCCAA);
      canvas.drawCircle(tip, 2.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
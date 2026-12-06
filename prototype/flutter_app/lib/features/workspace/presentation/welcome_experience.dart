import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../theme/app_theme.dart';

class WelcomeExperience extends StatefulWidget {
  const WelcomeExperience({required this.onFinished, super.key});
  final VoidCallback onFinished;

  @override
  State<WelcomeExperience> createState() => _WelcomeExperienceState();
}

class _WelcomeExperienceState extends State<WelcomeExperience>
    with TickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 15),
  )..forward();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);
  Timer? _timer;
  int _scene = 0;
  bool _finished = false;

  static const _scenes = [
    (
      'Know your land.',
      'Bring land records, maps and documents into one clear workspace.',
    ),
    (
      'Connect the evidence.',
      'Review survey details, compare records and spot inconsistencies.',
    ),
    (
      'Make informed decisions.',
      'Build a clearer picture before your next land-related step.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted || _finished) return;
      if (_scene == 2) {
        timer.cancel();
        _finish();
      } else {
        setState(() => _scene++);
      }
    });
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    await SharedPreferencesAsync().setBool('nilam.welcome.completed.v1', true);
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forestDark,
      body: AnimatedBuilder(
        animation: Listenable.merge([_motion, _pulse]),
        builder: (context, _) {
          final t = _pulse.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _LandMotionPainter(t)),
              Positioned(
                top: 62,
                left: 26,
                child: Row(
                  children: [
                    const Icon(
                      Icons.landscape_rounded,
                      color: AppColors.lime,
                      size: 27,
                    ),
                    const SizedBox(width: 9),
                    const Text(
                      'NILAM',
                      style: TextStyle(
                        color: Colors.white,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 52,
                right: 22,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text(
                    'Skip',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.96 + t * 0.08,
                        child: Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.lime.withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.lime.withValues(
                                  alpha: 0.12 + t * 0.12,
                                ),
                                blurRadius: 40,
                                spreadRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.public_rounded,
                            color: AppColors.lime,
                            size: 68,
                          ),
                        ),
                      ),
                      const SizedBox(height: 46),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: Column(
                          key: ValueKey(_scene),
                          children: [
                            Text(
                              _scenes[_scene].$1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 31,
                                height: 1.12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _scenes[_scene].$2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 15,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 38),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          3,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _scene ? 28 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == _scene
                                  ? AppColors.lime
                                  : Colors.white30,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'LAND RECORDS  •  SPATIAL CONTEXT  •  EVIDENCE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 9,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 28,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _motion.value,
                    minHeight: 3,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(AppColors.lime),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LandMotionPainter extends CustomPainter {
  const _LandMotionPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.045);
    for (var i = 0; i < 9; i++) {
      final rect = Rect.fromCenter(
        center: Offset(
          size.width * (0.5 + 0.05 * math.sin(phase * math.pi * 2 + i)),
          size.height * 0.48,
        ),
        width: size.width * (0.55 + i * 0.12),
        height: size.width * (0.55 + i * 0.12),
      );
      canvas.drawOval(rect, paint);
    }
    final grid = Paint()
      ..color = AppColors.lime.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 42) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _LandMotionPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

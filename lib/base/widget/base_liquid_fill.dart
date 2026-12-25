import 'dart:math' as math;

import 'package:flutter/material.dart';

class BaseLiquidFill extends CustomClipper<Path> {
  BaseLiquidFill(this.level, {this.draining = false}) : super(reclip: level);

  final Animation<double> level;
  final bool draining;

  @override
  Path getClip(Size size) {
    final t = level.value;
    if (t <= 0) return Path();
    if (t >= 1) return Path()..addRect(Offset.zero & size);

    final amplitude = size.shortestSide * 0.06 * math.sin(math.pi * t);
    final height = size.height * (1 - t);
    final wave = Path()..moveTo(0, size.height);
    const segments = 48;
    for (var i = 0; i <= segments; i++) {
      final x = i / segments;
      final y = height + amplitude * _surface(x, t);
      wave.lineTo(x * size.width, y);
    }
    return wave
      ..lineTo(size.width, size.height)
      ..close();
  }

  double _surface(double x, double t) {
    const cycle = 2 * math.pi;
    if (!draining) return math.sin(cycle * (x - t));
    final progress = 1 - t;
    final swell = math.sin(cycle * (x - progress));
    final ripple = math.sin(cycle * (2 * x + progress));
    return 0.75 * swell + 0.25 * ripple;
  }

  @override
  bool shouldReclip(BaseLiquidFill oldClipper) =>
      level != oldClipper.level || draining != oldClipper.draining;
}

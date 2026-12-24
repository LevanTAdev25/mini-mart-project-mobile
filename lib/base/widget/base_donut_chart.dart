import 'dart:math' as math;
import 'package:flutter/material.dart';

typedef BaseDonutPart = ({double ratio, Color color});

/// A ring split into parts, with a label in its hole.
class BaseDonutChart extends StatelessWidget {
  const BaseDonutChart({
    super.key,
    required this.parts,
    required this.child,
    this.size = 120,
  });

  final List<BaseDonutPart> parts;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _DonutPainter(parts),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Center(child: FittedBox(child: child)),
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.parts);
  final List<BaseDonutPart> parts;

  static const _stroke = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(_stroke / 2);
    var start = -math.pi / 2;
    for (final part in parts) {
      final sweep = 2 * math.pi * part.ratio;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = part.color;
      canvas.drawArc(box, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.parts != parts;
}

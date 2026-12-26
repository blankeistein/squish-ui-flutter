import 'package:flutter/widgets.dart';

/// A dashed line around something.
class DashPainter extends CustomPainter {
  /// Creates a line, [inset] pixels from the outside.
  const DashPainter(this.color, this.radius, {this.inset = 10});

  /// The colour of the dashes.
  final Color color;

  /// The roundness of the corners.
  final double radius;

  /// The space around the line.
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(inset),
      Radius.circular(radius < 0 ? 0 : radius),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final line in (Path()..addRRect(box)).computeMetrics()) {
      // Whole dashes, so the end meets the start.
      final step = line.length / (line.length / 13).round();
      for (var at = 0.0; at < line.length - 1; at += step) {
        canvas.drawPath(line.extractPath(at, at + step * 0.45), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashPainter old) =>
      old.color != color || old.radius != radius || old.inset != inset;
}

import 'package:flutter/widgets.dart';

/// Something sunk in, with a shade along its top. The opposite of a surface.
class GroovePainter extends CustomPainter {
  /// Creates a groove.
  const GroovePainter({
    required this.color,
    required this.shade,
    required this.radius,
    this.borderColor,
    this.ringColor,
  });

  /// The bottom of the groove.
  final Color color;

  /// The shade along the top, 3 pixels high.
  final Color shade;

  /// The roundness of the corners.
  final double radius;

  /// An outline of 2 pixels.
  final Color? borderColor;

  /// A ring of 3 pixels around everything.
  final Color? ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).scaleRadii();
    final paint = Paint();
    if (ringColor case final ring?) {
      canvas.drawRRect(
        box.inflate(1.5),
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    var inside = box;
    if (borderColor case final border?) {
      canvas.drawRRect(box, paint..color = border);
      inside = box.deflate(2);
    }
    canvas
      ..drawRRect(inside, paint..color = color)
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(inside),
          Path()..addRRect(inside.shift(const Offset(0, 3))),
        ),
        paint..color = shade,
      );
  }

  @override
  bool shouldRepaint(GroovePainter old) =>
      old.color != color ||
      old.shade != shade ||
      old.radius != radius ||
      old.borderColor != borderColor ||
      old.ringColor != ringColor;
}

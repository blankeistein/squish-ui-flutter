import 'package:flutter/widgets.dart';

/// The few icons that the widgets need, so you do not have to add an icon font.
enum Glyph {
  /// A tick.
  check([Offset(20, 6), Offset(9, 17), Offset(4, 12)]),

  /// A short line.
  minus([Offset(5, 12), Offset(19, 12)]),

  /// An arrow that points down.
  chevron([Offset(6, 9), Offset(12, 15), Offset(18, 9)]);

  const Glyph(this._points);

  /// On a grid of 24 by 24.
  final List<Offset> _points;
}

/// Draws a [Glyph].
class GlyphIcon extends StatelessWidget {
  /// Creates an icon.
  const GlyphIcon(
    this.glyph, {
    super.key,
    required this.size,
    required this.color,
    this.stroke = 2.75,
  });

  /// Which one.
  final Glyph glyph;

  /// The width and height.
  final double size;

  /// The colour of the lines.
  final Color color;

  /// The thickness of the lines, on a grid of 24 by 24.
  final double stroke;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(glyph, color, stroke),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.stroke);

  final Glyph glyph;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24, size.height / 24)
      ..drawPath(
        Path()..addPolygon(glyph._points, false),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.stroke != stroke;
}

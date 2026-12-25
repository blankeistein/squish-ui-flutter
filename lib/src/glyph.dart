import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The few icons that the widgets need, so you do not have to add an icon font.
enum Glyph {
  /// A tick.
  check,

  /// A short line.
  minus,

  /// A cross.
  close,

  /// An arrow that points down.
  chevron,

  /// A page of a calendar.
  calendar,

  /// The letter i, without a circle.
  info,

  /// An exclamation mark.
  alert,

  /// Three quarters of a circle.
  loading;

  /// On a grid of 24 by 24.
  Path get _path {
    final path = Path();
    void line(List<Offset> points) => path.addPolygon(points, false);
    switch (this) {
      case check:
        line(const [Offset(20, 6), Offset(9, 17), Offset(4, 12)]);
      case minus:
        line(const [Offset(5, 12), Offset(19, 12)]);
      case close:
        line(const [Offset(6, 6), Offset(18, 18)]);
        line(const [Offset(18, 6), Offset(6, 18)]);
      case chevron:
        line(const [Offset(6, 9), Offset(12, 15), Offset(18, 9)]);
      case calendar:
        path.addRRect(
          RRect.fromLTRBR(3, 4, 21, 22, const Radius.circular(3.5)),
        );
        line(const [Offset(8, 2), Offset(8, 6)]);
        line(const [Offset(16, 2), Offset(16, 6)]);
        line(const [Offset(3, 10), Offset(21, 10)]);
      case info:
        line(const [Offset(12, 11), Offset(12, 19)]);
        line(const [Offset(12, 5), Offset(12, 5.01)]);
      case alert:
        line(const [Offset(12, 5), Offset(12, 13)]);
        line(const [Offset(12, 19), Offset(12, 19.01)]);
      case loading:
        path.addArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 9),
          0,
          math.pi * 1.5,
        );
    }
    return path;
  }
}

/// Draws a [Glyph].
class GlyphIcon extends StatelessWidget {
  /// Creates an icon.
  const GlyphIcon(
    this.glyph, {
    super.key,
    this.size,
    this.color,
    this.stroke = 2.75,
  });

  /// Which one.
  final Glyph glyph;

  /// The width and height. Like that of an [Icon] by default.
  final double? size;

  /// The colour of the lines. Like that of an [Icon] by default.
  final Color? color;

  /// The thickness of the lines, on a grid of 24 by 24.
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size ?? icon.size!),
      painter: _GlyphPainter(glyph, color ?? icon.color!, stroke),
    );
  }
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
        glyph._path,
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

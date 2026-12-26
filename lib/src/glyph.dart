import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'svg.dart';

/// The few icons that the widgets need, so you do not have to add an icon font.
enum Glyph {
  /// A tick.
  check,

  /// A short line.
  minus,

  /// A cross of a flat and an upright line.
  plus,

  /// A cross.
  close,

  /// An arrow that points down.
  chevron,

  /// An arrow with a tail that points down.
  arrow,

  /// A window with a bar at the start.
  panel,

  /// A page of a calendar.
  calendar,

  /// The letter i, without a circle.
  info,

  /// An exclamation mark.
  alert,

  /// Three quarters of a circle.
  loading,

  /// A snowflake.
  snow,

  /// A cloud with an arrow up.
  upload,

  /// A sheet of paper with a folded corner.
  file,

  /// A star with five points.
  star,

  /// A closed padlock.
  lock,

  /// A crown.
  crown,

  /// The face of a clock.
  clock,

  /// A triangle that points forward.
  play,

  /// Two upright bars.
  pause,

  /// An arrow that goes round to the left.
  rewind,

  /// An arrow that goes round to the right.
  forward,

  /// A magnifying glass.
  search,

  /// Two arrows that follow each other.
  repeat,

  /// Two notes.
  music,

  /// Six dots, for something that you can drag.
  grip;

  /// On a grid of 24 by 24.
  Path get _path {
    final path = Path();
    void line(List<Offset> points) => path.addPolygon(points, false);
    switch (this) {
      case check:
        line(const [Offset(20, 6), Offset(9, 17), Offset(4, 12)]);
      case minus:
        line(const [Offset(5, 12), Offset(19, 12)]);
      case plus:
        line(const [Offset(5, 12), Offset(19, 12)]);
        line(const [Offset(12, 5), Offset(12, 19)]);
      case close:
        line(const [Offset(6, 6), Offset(18, 18)]);
        line(const [Offset(18, 6), Offset(6, 18)]);
      case chevron:
        line(const [Offset(6, 9), Offset(12, 15), Offset(18, 9)]);
      case arrow:
        line(const [Offset(12, 5), Offset(12, 19)]);
        line(const [Offset(5, 12), Offset(12, 19), Offset(19, 12)]);
      case panel:
        path.addRRect(RRect.fromLTRBR(3, 3, 21, 21, const Radius.circular(3)));
        line(const [Offset(9, 3), Offset(9, 21)]);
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
      case snow:
        for (var i = 0; i < 6; i++) {
          final along = Offset.fromDirection(math.pi / 3 * i + math.pi / 2);
          final across = Offset(-along.dy, along.dx);
          const middle = Offset(12, 12);
          line([middle, middle + along * 10]);
          line([
            middle + along * 9 + across * 3,
            middle + along * 6,
            middle + along * 9 - across * 3,
          ]);
        }
      case upload:
        path.addPath(
          svgPath('M4 14.9A7 7 0 1 1 15.7 8h1.8a4.5 4.5 0 0 1 2.5 8.2'),
          Offset.zero,
        );
        line(const [Offset(12, 21), Offset(12, 12)]);
        line(const [Offset(8, 16), Offset(12, 12), Offset(16, 16)]);
      case file:
        path.addPath(
          svgPath('M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z'),
          Offset.zero,
        );
        line(const [Offset(14, 2), Offset(14, 8), Offset(20, 8)]);
      case star:
        return svgPath(
          'M11.525 2.295a.53.53 0 0 1 .95 0l2.31 4.679a2.12 2.12 0 0 0 1.595 '
          '1.16l5.166.756a.53.53 0 0 1 .294.904l-3.736 3.638a2.12 2.12 0 0 '
          '0-.611 1.878l.882 5.14a.53.53 0 0 1-.771.56l-4.618-2.428a2.12 2.12 0 '
          '0 0-1.973 0L6.396 21.01a.53.53 0 0 1-.77-.56l.881-5.139a2.12 2.12 0 0 '
          '0-.611-1.879L2.16 9.795a.53.53 0 0 1 .294-.906l5.165-.755a2.12 2.12 0 '
          '0 0 1.597-1.16z',
        );
      case lock:
        path.addRRect(RRect.fromLTRBR(3, 11, 21, 22, const Radius.circular(2)));
        path.addPath(svgPath('M7 11V7a5 5 0 0 1 10 0v4'), Offset.zero);
      case crown:
        path.addPath(
          svgPath(
            'M11.562 3.266a.5.5 0 0 1 .876 0L15.39 8.87a1 1 0 0 0 1.516.294L21.183 '
            '5.5a.5.5 0 0 1 .798.519l-2.834 10.246a1 1 0 0 1-.956.734H5.81a1 1 0 0 '
            '1-.957-.734L2.02 6.02a.5.5 0 0 1 .798-.519l4.276 3.664a1 1 0 0 0 '
            '1.516-.294z',
          ),
          Offset.zero,
        );
        line(const [Offset(5, 21), Offset(19, 21)]);
      case clock:
        path.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 10));
        line(const [Offset(12, 6), Offset(12, 12), Offset(16, 14)]);
      case play:
        return svgPath(
          'M5 5a2 2 0 0 1 3.008-1.728l11.997 6.998a2 2 0 0 1 .003 3.458l-12 7A2 2 '
          '0 0 1 5 19z',
        );
      case pause:
        for (final left in [5.0, 14.0]) {
          path.addRRect(
            RRect.fromLTRBR(left, 3, left + 5, 21, const Radius.circular(1)),
          );
        }
      case rewind:
        path.addPath(
          svgPath('M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8'),
          Offset.zero,
        );
        line(const [Offset(3, 3), Offset(3, 8), Offset(8, 8)]);
      case forward:
        path.addPath(
          svgPath('M21 12a9 9 0 1 1-9-9c2.52 0 4.93 1 6.74 2.74L21 8'),
          Offset.zero,
        );
        line(const [Offset(21, 3), Offset(21, 8), Offset(16, 8)]);
      case search:
        path.addOval(Rect.fromCircle(center: const Offset(11, 11), radius: 8));
        line(const [Offset(16.7, 16.7), Offset(21, 21)]);
      case repeat:
        line(const [Offset(17, 2), Offset(21, 6), Offset(17, 10)]);
        path.addPath(svgPath('M3 11v-1a4 4 0 0 1 4-4h14'), Offset.zero);
        line(const [Offset(7, 22), Offset(3, 18), Offset(7, 14)]);
        path.addPath(svgPath('M21 13v1a4 4 0 0 1-4 4H3'), Offset.zero);
      case music:
        line(const [
          Offset(9, 18),
          Offset(9, 5),
          Offset(21, 3),
          Offset(21, 16),
        ]);
        path
          ..addOval(Rect.fromCircle(center: const Offset(6, 18), radius: 3))
          ..addOval(Rect.fromCircle(center: const Offset(18, 16), radius: 3));
      case grip:
        for (final x in [9.0, 15.0]) {
          for (final y in [5.0, 12.0, 19.0]) {
            line([Offset(x, y), Offset(x, y + 0.01)]);
          }
        }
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
    this.filled = false,
  });

  /// Which one.
  final Glyph glyph;

  /// The width and height. Like that of an [Icon] by default.
  final double? size;

  /// The colour of the lines. Like that of an [Icon] by default.
  final Color? color;

  /// The thickness of the lines, on a grid of 24 by 24.
  final double stroke;

  /// Whether to fill what the lines go around.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size ?? icon.size!),
      painter: _GlyphPainter(glyph, color ?? icon.color!, stroke, filled),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.stroke, this.filled);

  final Glyph glyph;
  final Color color;
  final double stroke;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final path = glyph._path;
    canvas.scale(size.width / 24, size.height / 24);
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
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
      old.glyph != glyph ||
      old.color != color ||
      old.stroke != stroke ||
      old.filled != filled;
}

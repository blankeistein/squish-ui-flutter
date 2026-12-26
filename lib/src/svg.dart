import 'dart:ui';

final _tokens = RegExp(r'[A-Za-z]|-?(?:\d+\.\d+|\d+|\.\d+)');

/// Reads the path of an SVG, so drawings are the same as on the web. It knows the
/// commands that the drawings here use: M, L, H, V, C, S, A and Z.
Path svgPath(String data) {
  final tokens = [for (final match in _tokens.allMatches(data)) match[0]!];
  final path = Path();
  var at = Offset.zero;
  var start = Offset.zero;
  var control = Offset.zero;
  var command = '';
  var i = 0;

  double number() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (double.tryParse(tokens[i]) == null) command = tokens[i++];
    final base = command == command.toLowerCase() ? at : Offset.zero;
    Offset point() => base + Offset(number(), number());

    switch (command.toUpperCase()) {
      case 'M':
        at = start = control = point();
        path.moveTo(at.dx, at.dy);
        // More points after the first are lines.
        command = command == 'm' ? 'l' : 'L';
      case 'L':
        at = control = point();
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = control = Offset(base.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = control = Offset(at.dx, base.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final first = command.toUpperCase() == 'C' ? point() : at * 2 - control;
        control = point();
        at = point();
        path.cubicTo(first.dx, first.dy, control.dx, control.dy, at.dx, at.dy);
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final rotation = number();
        final large = number() == 1;
        final clockwise = number() == 1;
        at = control = point();
        path.arcToPoint(
          at,
          radius: radius,
          rotation: rotation,
          largeArc: large,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
        at = control = start;
      default:
        throw FormatException('Unknown command', command);
    }
  }
  return path;
}

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Throws confetti in the colours of the theme, for a big moment.
///
/// ```dart
/// SquishButton(
///   onPressed: () => showSquishConfetti(context),
///   child: const Text('I did it!'),
/// )
/// ```
///
/// It comes from the middle of the widget that [context] belongs to, or from a
/// point on the screen when you pass [from]. It never gets in the way of a touch.
///
/// For people who turned animations off it does not fly: it fades in around the
/// same place, and out again. Screen readers do not notice it, so also say the
/// good news in words.
void showSquishConfetti(BuildContext context, {Offset? from, int count = 80}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final area = overlay.context.findRenderObject()! as RenderBox;
  final box = context.findRenderObject();
  final origin = area.globalToLocal(
    from ??
        (box is RenderBox && box.hasSize
            ? box.localToGlobal(box.size.center(Offset.zero))
            : area.localToGlobal(area.size.center(Offset.zero))),
  );
  final colors = SquishTheme.of(context).colors;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Confetti(
      origin: origin,
      count: count,
      // Reaches higher on a big screen, and stays inside a small one.
      power: math.min(1100, 620 + area.size.width * 0.3),
      colors: [
        colors.primary.color,
        colors.pop.color,
        colors.success.color,
        colors.destructive.color,
        colors.chart[2],
      ],
      still: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      onDone: () {
        entry.remove();
        entry.dispose();
      },
    ),
  );
  overlay.insert(entry);
}

class _Piece {
  _Piece(this.position, this.speed, this.color, math.Random random, int index)
    : size = 7 + random.nextDouble() * 7,
      turn = random.nextDouble() * math.pi,
      spin = (random.nextDouble() - 0.5) * 16,
      round = index % 4 == 0;

  Offset position;
  Offset speed;
  final Color color;
  final double size;
  double turn;
  final double spin;
  final bool round;
}

class _Confetti extends StatefulWidget {
  const _Confetti({
    required this.origin,
    required this.count,
    required this.power,
    required this.colors,
    required this.still,
    required this.onDone,
  });

  final Offset origin;
  final int count;
  final double power;
  final List<Color> colors;
  final bool still;
  final VoidCallback onDone;

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  static const _gravity = 1500.0;

  /// How long pieces that do not move are there, in seconds.
  static const _stay = 2.2;

  late final Ticker _ticker = createTicker(_tick);

  /// Seconds since it was thrown.
  final _age = ValueNotifier(0.0);
  late final List<_Piece> _pieces;
  late final bool _still = widget.still;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _pieces = List.generate(widget.count, (index) {
      final angle = -math.pi / 2 + (random.nextDouble() - 0.5) * 1.7;
      final speed = widget.power * (0.35 + random.nextDouble() * 0.75);
      final way = Offset.fromDirection(angle, speed);
      return _Piece(
        // Without motion, each piece starts about where it would have flown to.
        _still ? widget.origin + way * 0.32 : widget.origin,
        way,
        widget.colors[index % widget.colors.length],
        random,
        index,
      );
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _age.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final time = math.min(0.05, now - _age.value);
    if (!_still) {
      for (final piece in _pieces) {
        // Paper is light: the air stops it soon, and it flutters down.
        piece
          ..speed = Offset(
            piece.speed.dx * (1 - 1.6 * time),
            math.min(piece.speed.dy + _gravity * time, 420),
          )
          ..position +=
              piece.speed * time + Offset(math.sin(piece.turn) * 40 * time, 0)
          ..turn += piece.spin * time;
      }
      final height = MediaQuery.sizeOf(context).height;
      _pieces.removeWhere((piece) => piece.position.dy > height + 20);
    }
    _age.value = now;
    if (_pieces.isEmpty || (_still && now > _stay)) {
      _ticker.stop();
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(_pieces, _age, _still ? _stay : null),
      ),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.age, this.stay) : super(repaint: age);

  final List<_Piece> pieces;
  final ValueNotifier<double> age;
  final double? stay;

  @override
  void paint(Canvas canvas, Size size) {
    var alpha = 1.0;
    if (stay case final stay?) {
      alpha = math.min(age.value / 0.25, (stay - age.value) / 0.7).clamp(0, 1);
    }
    for (final piece in pieces) {
      final paint = Paint()..color = piece.color.withValues(alpha: alpha);
      canvas
        ..save()
        ..translate(piece.position.dx, piece.position.dy)
        ..rotate(piece.turn * 0.6);
      if (piece.round) {
        canvas.drawCircle(Offset.zero, piece.size / 2, paint);
      } else {
        // It turns over while it falls.
        final height = piece.size * 0.7 * math.cos(piece.turn).abs();
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: height,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}

import 'dart:async';

import 'package:flutter/widgets.dart';

/// Draws a keycap behind the chosen one of [keys], and slides it along when that
/// changes.
class SlidingKeycap extends StatefulWidget {
  /// Creates a keycap below [child], which has the [keys] in it.
  const SlidingKeycap({
    super.key,
    required this.value,
    required this.chosen,
    required this.keys,
    required this.color,
    required this.edge,
    required this.depth,
    required this.radius,
    required this.child,
  });

  /// What is chosen. The keycap slides when this changes.
  final Object? value;

  /// The index in [keys], or -1 for none.
  final int chosen;

  /// The places it can go to.
  final List<GlobalKey> keys;

  /// The face.
  final Color color;

  /// The side of the keycap, or null for a line.
  final Color? edge;

  /// The height of the edge.
  final double depth;

  /// The roundness of the corners.
  final double radius;

  /// What is above it.
  final Widget child;

  @override
  State<SlidingKeycap> createState() => _SlidingKeycapState();
}

class _SlidingKeycapState extends State<SlidingKeycap>
    with SingleTickerProviderStateMixin {
  static const _curve = Cubic(0.34, 1.15, 0.64, 1);

  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  /// Where the keycap comes from, and where it was drawn last.
  Rect? _from;
  Rect? _shown;

  @override
  void didUpdateWidget(SlidingKeycap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    _from = _shown;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _move.value = 1;
    } else {
      unawaited(_move.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  /// Where the keycap is. Only works while painting, when every size is known.
  Rect? _place() {
    if (widget.chosen < 0) return _shown = null;
    final all = context.findRenderObject()! as RenderBox;
    final one =
        widget.keys[widget.chosen].currentContext!.findRenderObject()!
            as RenderBox;
    final to = one.localToGlobal(Offset.zero, ancestor: all) & one.size;
    return _shown = Rect.lerp(_from ?? to, to, _curve.transform(_move.value));
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _KeycapPainter(
      place: _place,
      move: _move,
      color: widget.color,
      edge: widget.edge,
      depth: widget.depth,
      radius: widget.radius,
    ),
    child: widget.child,
  );
}

class _KeycapPainter extends CustomPainter {
  _KeycapPainter({
    required this.place,
    required Listenable move,
    required this.color,
    required this.edge,
    required this.depth,
    required this.radius,
  }) : super(repaint: move);

  final Rect? Function() place;
  final Color color;

  /// The side of the keycap, or null for a line.
  final Color? edge;
  final double depth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = place();
    if (box == null) return;
    if (edge case final edge?) {
      final face = RRect.fromLTRBR(
        box.left,
        box.top,
        box.right,
        box.bottom - depth,
        Radius.circular(radius),
      );
      canvas
        ..drawRRect(face.shift(Offset(0, depth)), Paint()..color = edge)
        ..drawRRect(face, Paint()..color = color);
    } else {
      canvas.drawRRect(
        RRect.fromLTRBR(
          box.left,
          box.bottom - 6,
          box.right,
          box.bottom,
          const Radius.circular(3),
        ),
        Paint()..color = color,
      );
    }
  }

  // The tabs may have moved.
  @override
  bool shouldRepaint(_KeycapPainter old) => true;
}

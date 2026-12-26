import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'progress_motion.dart';
import 'theme.dart';

/// A round [SquishProgress], with room for an icon or a number in the middle.
///
/// ```dart
/// SquishProgressRing(
///   value: minutes / 20,
///   semanticLabel: 'Goal for today',
///   child: Text('$minutes'),
/// )
/// ```
///
/// Put a smaller ring inside to show several goals.
class SquishProgressRing extends StatefulWidget {
  /// Creates a ring.
  const SquishProgressRing({
    super.key,
    required this.value,
    this.size = 128,
    this.thickness,
    this.fill,
    this.semanticLabel,
    this.child,
  }) : assert(value == null || (value >= 0 && value <= 1)),
       assert(size > 0);

  /// From 0 to 1, or null when you do not know how long it takes.
  final double? value;

  /// How wide and high it is.
  final double size;

  /// How thick the ring is. It goes with the [size] by default.
  final double? thickness;

  /// The colour of the ring. Your theme colour by default.
  final SquishFill? fill;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// In the middle.
  final Widget? child;

  @override
  State<SquishProgressRing> createState() => _SquishProgressRingState();
}

class _SquishProgressRingState extends State<SquishProgressRing>
    with TickerProviderStateMixin, ProgressMotion {
  @override
  double? get progress => widget.value;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final value = widget.value;
    final size = widget.size;
    final thickness = widget.thickness ?? size * 0.13;

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            repaint: motion,
            shown: () => value == null ? null : shownProgress,
            turn: () => isStill ? 0 : slide.value,
            thickness: thickness,
            groove: colors.secondary,
            fill: widget.fill ?? colors.primary,
            direction: Directionality.of(context),
          ),
          child: Padding(
            padding: EdgeInsets.all(thickness),
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: colors.foreground, size: size * 0.3),
                child: DefaultTextStyle.merge(
                  style: theme
                      .text(
                        size: size * 0.24,
                        lineHeight: size * 0.26,
                        weight: FontWeight.w900,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                  textAlign: TextAlign.center,
                  child: widget.child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required Listenable repaint,
    required this.shown,
    required this.turn,
    required this.thickness,
    required this.groove,
    required this.fill,
    required this.direction,
  }) : super(repaint: repaint);

  final double? Function() shown;
  final double Function() turn;
  final double thickness;
  final SquishFill groove;
  final SquishFill fill;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final radius = (size.width - thickness) / 2;
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void ring(
      double at,
      double width,
      Color color, [
      double? from,
      double? by,
    ]) {
      paint
        ..strokeWidth = width
        ..color = color;
      if (by == null || by >= math.pi * 2) {
        canvas.drawCircle(middle, at, paint);
      } else {
        canvas.drawArc(
          Rect.fromCircle(center: middle, radius: at),
          from!,
          by,
          false,
          paint,
        );
      }
    }

    // The shade along the outside makes the groove look sunken.
    ring(radius, thickness, groove.color);
    ring(size.width / 2 - thickness * 0.09, thickness * 0.18, groove.edge);

    final value = shown();
    if (value == 0) return;
    // The round ends stick out, so the line is a bit shorter: 95% is not yet full.
    final cap = thickness / 2 / radius;
    final part = value ?? 0.28;
    final from =
        -math.pi / 2 + cap + (value == null ? turn() * math.pi * 2 : 0);
    final by = part >= 1
        ? math.pi * 2
        : math.max(0.001, part * math.pi * 2 - cap * 2);

    ring(radius, thickness, fill.edge, from, by);
    ring(radius + thickness * 0.13, thickness * 0.74, fill.color, from, by);
    ring(
      radius + thickness * 0.27,
      thickness * 0.15,
      const Color(0x73ffffff),
      from,
      by,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.thickness != thickness ||
      old.groove != groove ||
      old.fill != fill ||
      old.direction != direction;
}

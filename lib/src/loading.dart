import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Three dots that hop in turn. Takes the colour and the size of an [Icon].
///
/// ```dart
/// SquishButton(
///   onPressed: null,
///   leading: const SquishSpinner(),
///   child: const Text('Saving'),
/// )
/// ```
class SquishSpinner extends StatefulWidget {
  /// Creates the dots.
  const SquishSpinner({super.key, this.size, this.color, this.semanticLabel});

  /// The width and height. Like that of an [Icon] by default.
  final double? size;

  /// The dots. Like the colour of an [Icon] by default.
  final Color? color;

  /// What a screen reader says. "Loading" by default.
  final String? semanticLabel;

  @override
  State<SquishSpinner> createState() => _SquishSpinnerState();
}

/// Keeps going round, unless the phone turns off animations.
mixin _Loops<W extends StatefulWidget>
    on State<W>, SingleTickerProviderStateMixin<W> {
  int get milliseconds;

  late final AnimationController loop;

  @override
  void initState() {
    super.initState();
    loop = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: milliseconds),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      loop
        ..stop()
        ..value = 0;
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

class _SquishSpinnerState extends State<SquishSpinner>
    with SingleTickerProviderStateMixin, _Loops {
  @override
  int get milliseconds => 1100;

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return Semantics(
      label: widget.semanticLabel ?? SquishTheme.of(context).words.loading,
      child: CustomPaint(
        size: Size.square(widget.size ?? icon.size ?? 24),
        painter: _DotsPainter(
          loop,
          widget.color ??
              icon.color ??
              SquishTheme.of(context).colors.foreground,
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.loop, this.color) : super(repaint: loop);

  final Animation<double> loop;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      // Each one starts a little later, and rests after its hop.
      final t = (loop.value - i * 0.127) % 1 / 0.6;
      final up = t < 1 ? (1 - math.cos(t * 2 * math.pi)) / 2 : 0;
      canvas.drawCircle(Offset(4 + 8.0 * i, 15 - 5.85 * up), 3.25, paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.loop != loop || old.color != color;
}

/// A soft shape in the place of something that is on its way.
///
/// ```dart
/// const Row(
///   children: [
///     SquishSkeleton.circle(size: 48),
///     SizedBox(width: 12),
///     Expanded(child: SquishSkeleton.text(lines: 2)),
///   ],
/// )
/// ```
class SquishSkeleton extends StatefulWidget {
  /// Creates a rounded box. Without a [width] it is as wide as it can be.
  const SquishSkeleton({
    super.key,
    this.width,
    required this.height,
    this.radius,
  }) : lines = 0;

  /// Creates a circle, for a picture of someone.
  const SquishSkeleton.circle({super.key, required double size})
    : width = size,
      height = size,
      radius = double.infinity,
      lines = 0;

  /// Creates [lines] of text. The last one is shorter.
  const SquishSkeleton.text({super.key, this.lines = 3, this.width})
    : height = 16,
      radius = 8,
      assert(lines > 0);

  /// How wide it is.
  final double? width;

  /// How high it is. For text, that of one line.
  final double height;

  /// The roundness of the corners. Taken from the theme by default.
  final double? radius;

  /// How many lines of text it stands for, or 0 for a shape.
  final int lines;

  @override
  State<SquishSkeleton> createState() => _SquishSkeletonState();
}

class _SquishSkeletonState extends State<SquishSkeleton>
    with SingleTickerProviderStateMixin, _Loops {
  @override
  int get milliseconds => 2000;

  late final _fade = loop.drive(
    TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.5,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 0.5,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final radius = widget.radius ?? theme.radius;
    final box = SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colors.secondary.color,
          borderRadius: BorderRadius.circular(
            radius.isInfinite ? widget.height / 2 : radius,
          ),
        ),
      ),
    );
    final lines = widget.lines;

    return FadeTransition(
      opacity: _fade,
      child: lines == 0
          ? box
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                for (var i = 0; i < lines; i++)
                  if (i > 0 && i == lines - 1)
                    FractionallySizedBox(widthFactor: 0.6, child: box)
                  else
                    box,
              ],
            ),
    );
  }
}

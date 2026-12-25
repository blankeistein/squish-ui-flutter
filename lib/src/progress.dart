import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'curves.dart';
import 'theme.dart';

/// A round bar in a groove that shows how far something is.
///
/// ```dart
/// SquishProgress(value: 0.75, label: const Text('This year'), showValue: true)
/// ```
class SquishProgress extends StatefulWidget {
  /// Creates a progress bar.
  const SquishProgress({
    super.key,
    required this.value,
    this.label,
    this.showValue = false,
    this.semanticLabel,
    this.fill,
  }) : assert(value == null || (value >= 0 && value <= 1));

  /// From 0 to 1, or null when you do not know how long it takes.
  final double? value;

  /// Above the bar, usually a [Text].
  final Widget? label;

  /// Whether to show the percentage above the bar.
  final bool showValue;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// The colour of the bar. Your theme colour by default.
  final SquishFill? fill;

  @override
  State<SquishProgress> createState() => _SquishProgressState();
}

class _SquishProgressState extends State<SquishProgress>
    with TickerProviderStateMixin {
  late final _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late double _from = widget.value ?? 0;
  bool _still = false;

  double get _shown {
    final to = widget.value ?? 0;
    return (_from + (to - _from) * SquishCurves.squish.transform(_grow.value))
        .clamp(0.0, 1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SquishProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.value != oldWidget.value) {
      final old = oldWidget.value ?? 0;
      // Start from where the bar is now, also halfway through a move.
      _from =
          (_from + (old - _from) * SquishCurves.squish.transform(_grow.value))
              .clamp(0.0, 1.0);
      if (_still) {
        _grow.value = 1;
      } else {
        _grow.forward(from: 0);
      }
    }
    _sync();
  }

  void _sync() {
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final slides = widget.value == null && !_still;
    if (slides && !_slide.isAnimating) _slide.repeat();
    if (!slides && _slide.isAnimating) _slide.stop();
  }

  @override
  void dispose() {
    _grow.dispose();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final value = widget.value;
    final percent = value == null ? null : '${(value * 100).round()}%';

    final bar = CustomPaint(
      size: const Size(double.infinity, 20),
      painter: _ProgressPainter(
        repaint: Listenable.merge([_grow, _slide]),
        shown: () => value == null ? null : _shown,
        slide: () => _still ? 0.5 : _slide.value,
        groove: colors.secondary,
        fill: widget.fill ?? colors.primary,
        direction: Directionality.of(context),
      ),
    );
    final texts = widget.label != null || (widget.showValue && percent != null);

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: percent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (texts)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 12,
              children: [
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: theme.text(
                      size: 14,
                      lineHeight: 20,
                      weight: FontWeight.w700,
                    ),
                    child: widget.label ?? const SizedBox.shrink(),
                  ),
                ),
                if (widget.showValue && percent != null)
                  // The semantics above already say it.
                  ExcludeSemantics(
                    child: Text(
                      percent,
                      style: theme
                          .text(
                            size: 14,
                            lineHeight: 20,
                            color: colors.mutedForeground,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
              ],
            ),
          bar,
        ],
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({
    required Listenable repaint,
    required this.shown,
    required this.slide,
    required this.groove,
    required this.fill,
    required this.direction,
  }) : super(repaint: repaint);

  final double? Function() shown;
  final double Function() slide;
  final SquishFill groove;
  final SquishFill fill;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final height = size.height;
    final round = Radius.circular(height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, round);
    final paint = Paint();

    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..clipRRect(track)
      ..drawRRect(track, paint..color = groove.edge)
      ..drawRRect(track.shift(const Offset(0, 3)), paint..color = groove.color);

    final value = shown();
    final Rect bar;
    if (value == null) {
      final width = size.width / 3;
      final t = Curves.easeInOut.transform(slide());
      bar = Rect.fromLTWH(-width + (size.width + width) * t, 0, width, height);
    } else {
      if (value == 0) return;
      // Small values stay a round blob.
      bar = Rect.fromLTWH(0, 0, math.max(height, size.width * value), height);
    }

    final shape = RRect.fromRectAndRadius(bar, round);
    canvas
      ..clipRRect(shape)
      ..drawRRect(shape, paint..color = fill.edge)
      ..drawRRect(shape.shift(const Offset(0, -5)), paint..color = fill.color);
    // The highlight along the top.
    canvas.drawRRect(
      RRect.fromLTRBR(
        bar.left + 8,
        4,
        math.max(bar.left + 12, bar.right - 8),
        8,
        const Radius.circular(2),
      ),
      paint..color = const Color(0x66ffffff),
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.groove != groove || old.fill != fill || old.direction != direction;
}

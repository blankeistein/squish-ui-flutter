import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'glyph.dart';
import 'pop_in.dart';
import 'pressable.dart';
import 'theme.dart';

/// One step of a [SquishStepper].
@immutable
class SquishStep {
  /// Creates a step.
  const SquishStep({required this.title, this.description});

  /// What it is about, in a word or two.
  final String title;

  /// Small text below the [title].
  final String? description;
}

/// The steps of something longer, such as an order or a sign-up.
///
/// ```dart
/// SquishStepper(
///   value: step,
///   onChanged: (value) => setState(() => step = value),
///   steps: const [
///     SquishStep(title: 'Bag'),
///     SquishStep(title: 'Address'),
///     SquishStep(title: 'Pay'),
///   ],
/// )
/// ```
class SquishStepper extends StatelessWidget {
  /// Creates the steps.
  const SquishStepper({
    super.key,
    required this.value,
    required this.steps,
    this.onChanged,
    this.direction = Axis.horizontal,
  }) : assert(value >= 1);

  /// The step you are on, counting from 1. One past the last step means that all
  /// is done.
  final int value;

  /// From first to last.
  final List<SquishStep> steps;

  /// Makes a key of the steps that are done, to go back to them.
  final ValueChanged<int>? onChanged;

  /// Upright has more room for a [SquishStep.description].
  final Axis direction;

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final (i, step) in steps.indexed)
        _Step(
          step: step,
          number: i + 1,
          value: value,
          last: i == steps.length - 1,
          upright: direction == Axis.vertical,
          onPressed: onChanged == null ? null : () => onChanged!(i + 1),
        ),
    ];
    return direction == Axis.vertical
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: items,
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final item in items) Expanded(child: item)],
          );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.step,
    required this.number,
    required this.value,
    required this.last,
    required this.upright,
    required this.onPressed,
  });

  static const _size = 44.0;

  final SquishStep step;
  final int number;
  final int value;
  final bool last;
  final bool upright;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final done = number < value;
    final current = number == value;
    final pressable = done && onPressed != null;

    final face = PopIn(
      trigger: done,
      child: SizedBox.square(
        dimension: _size,
        child: Center(
          child: done
              ? GlyphIcon(
                  Glyph.check,
                  size: 24,
                  stroke: 4,
                  color: colors.primary.foreground,
                )
              : ExcludeSemantics(
                  child: Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: theme.text(
                      size: 18,
                      lineHeight: 22,
                      weight: FontWeight.w900,
                      color: current
                          ? colors.primaryText
                          : colors.secondary.foreground,
                    ),
                  ),
                ),
        ),
      ),
    );

    final indicator = pressable
        ? SquishPressable(
            onPressed: onPressed,
            color: colors.primary.color,
            edgeColor: colors.primary.edge,
            radius: double.infinity,
            touchPadding: const EdgeInsets.symmetric(horizontal: 2),
            semanticLabel: '${step.title}, ${theme.words.done}',
            child: face,
          )
        : Padding(
            // As much room as for a key.
            padding: EdgeInsets.fromLTRB(2, 0, 2, theme.depth),
            child: Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? colors.primary.color
                    : current
                    ? colors.card
                    : colors.secondary.color,
                border: current
                    ? Border.all(width: 4, color: colors.primary.color)
                    : null,
              ),
              child: OverflowBox(
                maxWidth: _size,
                maxHeight: _size,
                child: face,
              ),
            ),
          );

    final small = !upright && MediaQuery.sizeOf(context).width < 600;
    final texts = Column(
      crossAxisAlignment: upright
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: 4,
      children: [
        ExcludeSemantics(
          excluding: pressable,
          child: Text(
            step.title,
            textAlign: upright ? null : TextAlign.center,
            style: theme.text(
              size: small ? 14 : 16,
              lineHeight: small ? 18 : 20,
              weight: FontWeight.w800,
              color: current
                  ? colors.primaryText
                  : done
                  ? null
                  : colors.mutedForeground,
            ),
          ),
        ),
        if (step.description case final description?)
          Text(
            description,
            textAlign: upright ? null : TextAlign.center,
            style: theme.text(
              size: 14,
              lineHeight: 20,
              color: colors.mutedForeground,
            ),
          ),
      ],
    );

    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Widget item = TweenAnimationBuilder<double>(
      tween: Tween(end: done ? 1 : 0),
      duration: Duration(milliseconds: still ? 0 : 500),
      curve: Curves.easeOut,
      builder: (context, filled, child) => CustomPaint(
        painter: last
            ? null
            : _LinePainter(
                filled: filled,
                upright: upright,
                depth: theme.depth,
                groove: colors.secondary.color,
                fill: colors.primary,
                direction: Directionality.of(context),
              ),
        child: child,
      ),
      child: upright
          ? Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  indicator,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: texts,
                    ),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(spacing: 8, children: [indicator, texts]),
            ),
    );

    // The key says that the step is done, or else the text does.
    if (!pressable) {
      item = MergeSemantics(
        child: Semantics(
          label: done ? theme.words.done : null,
          selected: current ? true : null,
          child: item,
        ),
      );
    }
    return item;
  }
}

/// The line to the next step.
class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.filled,
    required this.upright,
    required this.depth,
    required this.groove,
    required this.fill,
    required this.direction,
  });

  final double filled;
  final bool upright;
  final double depth;
  final Color groove;
  final SquishFill fill;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final line = upright
        // Below the circle, which has 2 pixels beside it.
        ? Rect.fromLTRB(21, 44 + depth + 6, 27, size.height - 6)
        : Rect.fromLTWH(size.width / 2 + 28, 18, size.width - 56, 8);
    if (line.width <= 0 || line.height <= 0) return;
    final shape = RRect.fromRectAndRadius(line, const Radius.circular(4));
    canvas.drawRRect(shape, Paint()..color = groove);
    if (filled <= 0) return;
    canvas
      ..clipRRect(shape)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            line.left,
            line.top,
            upright ? line.width : line.width * filled,
            upright ? line.height * filled : line.height,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = fill.color,
      );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.filled != filled ||
      old.depth != depth ||
      old.groove != groove ||
      old.fill != fill ||
      old.direction != direction;
}

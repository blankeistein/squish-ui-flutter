import 'dart:async';

import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'pop_in.dart';
import 'pressable.dart';
import 'progress_ring.dart';
import 'surface.dart';
import 'theme.dart';

/// Levels along a winding path.
///
/// ```dart
/// SquishLessonPath(
///   children: [
///     SquishLessonNode(
///       label: 'Greetings',
///       state: SquishLessonState.done,
///       onPressed: repeat,
///     ),
///     SquishLessonNode(
///       label: 'Food',
///       state: SquishLessonState.current,
///       progress: 0.4,
///       hint: 'Start',
///       onPressed: start,
///     ),
///     const SquishLessonNode(label: 'Family'),
///   ],
/// )
/// ```
///
/// A child can also be something else, such as a [SquishRewardChest].
class SquishLessonPath extends StatelessWidget {
  /// Creates a path.
  const SquishLessonPath({
    super.key,
    this.swing,
    this.spacing = 26,
    this.semanticLabel,
    required this.children,
  });

  /// How far the path swings to a side. More on a wide screen by default.
  final double? swing;

  /// The room between two stops.
  final double spacing;

  /// What a screen reader calls it, such as "Unit 1".
  final String? semanticLabel;

  /// The stops, from the top.
  final List<Widget> children;

  /// How far each stop is to the side, over and over again.
  static const _turns = [0.0, -0.7, -1.0, -0.7, 0.0, 0.7, 1.0, 0.7];

  @override
  Widget build(BuildContext context) {
    final swing =
        this.swing ?? (MediaQuery.sizeOf(context).width < 600 ? 52.0 : 68.0);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: [
            for (final (i, child) in children.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: _shift(i, swing, 1),
                  end: _shift(i, swing, -1),
                ),
                child: Center(heightFactor: 1, child: child),
              ),
          ],
        ),
      ),
    );
  }

  static double _shift(int index, double swing, int side) =>
      (_turns[index % _turns.length] * swing * 2 * side).clamp(
        0.0,
        double.infinity,
      );
}

/// How far someone is with a [SquishLessonNode].
enum SquishLessonState {
  /// Finished.
  done,

  /// The one to do now.
  current,

  /// Not open yet.
  locked,
}

/// The key of a level on a [SquishLessonPath].
class SquishLessonNode extends StatelessWidget {
  /// Creates a level. It is disabled when [onPressed] is null.
  const SquishLessonNode({
    super.key,
    required this.label,
    this.state = SquishLessonState.locked,
    this.progress = 0,
    this.hint,
    this.icon,
    this.showLabel = false,
    this.latched = false,
    this.onPressed,
  }) : assert(progress >= 0 && progress <= 1);

  /// The name of the level, for screen readers.
  final String label;

  /// Whether it is done, up next or locked.
  final SquishLessonState state;

  /// How far you are in the current level, from 0 to 1.
  final double progress;

  /// The bubble that hops above the current level, such as "Start".
  final String? hint;

  /// Instead of the tick, the star or the padlock.
  final Widget? icon;

  /// Whether to write the [label] below it as well.
  final bool showLabel;

  /// Whether it stays halfway down, for example while its dialog is open.
  final bool latched;

  /// Called when it is tapped, or pressed with the keyboard.
  final VoidCallback? onPressed;

  static const _face = Size(76, 68);
  static const _ring = 112.0;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final locked = state == SquishLessonState.locked;
    final current = state == SquishLessonState.current;
    final fill = locked ? colors.secondary : colors.primary;
    final color = locked ? colors.off : colors.primary.foreground;
    final depth = theme.depth * 1.7;
    final text =
        '$label, ${switch (state) {
          SquishLessonState.done => theme.words.done,
          SquishLessonState.current => theme.words.upNext,
          SquishLessonState.locked => theme.words.locked,
        }}';

    final face = SizedBox.fromSize(
      size: _face,
      child: CustomPaint(
        painter: locked ? null : const _ShinePainter(),
        child: Center(
          child: PopIn(
            trigger: state,
            from: 0.5,
            child: IconTheme.merge(
              data: IconThemeData(color: color, size: 36),
              child:
                  icon ??
                  switch (state) {
                    SquishLessonState.done => const GlyphIcon(
                      Glyph.check,
                      stroke: 3.5,
                    ),
                    SquishLessonState.current => const GlyphIcon(
                      Glyph.star,
                      filled: true,
                    ),
                    SquishLessonState.locked => const GlyphIcon(
                      Glyph.lock,
                      stroke: 3,
                    ),
                  },
            ),
          ),
        ),
      ),
    );

    // A locked one looks the same whether you can press it or not.
    final key = onPressed == null
        ? Semantics(
            container: true,
            button: true,
            enabled: false,
            label: text,
            child: SquishSurface(
              color: fill.color,
              edgeColor: fill.edge,
              radius: double.infinity,
              depth: depth,
              child: face,
            ),
          )
        : SquishPressable(
            onPressed: onPressed,
            color: fill.color,
            edgeColor: fill.edge,
            radius: double.infinity,
            depth: depth,
            latched: latched,
            semanticLabel: text,
            child: face,
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (current && hint != null)
          _Bubble(hint!, room: (_ring - _face.height) / 2),
        if (current)
          SizedBox.square(
            dimension: _ring,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: SquishProgressRing(
                    value: progress,
                    size: _ring,
                    thickness: 8,
                  ),
                ),
                key,
              ],
            ),
          )
        else
          key,
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 136),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.text(
                    size: 14,
                    lineHeight: 18,
                    weight: FontWeight.w700,
                    color: colors.mutedForeground,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Light that falls across the key.
class _ShinePainter extends CustomPainter {
  const _ShinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipPath(Path()..addOval((Offset.zero & size).deflate(6)));
    final paint = Paint()..color = const Color(0x33ffffff);
    for (final (left, width) in [(22.0, 16.0), (43.0, 8.0)]) {
      canvas
        ..save()
        ..translate(left + width / 2, size.height / 2)
        ..rotate(0.61)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: width,
            height: size.height * 1.4,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ShinePainter old) => false;
}

/// Hops above the current level.
class _Bubble extends StatefulWidget {
  const _Bubble(this.text, {required this.room});

  final String text;

  /// How far the key is below it.
  final double room;

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> with SingleTickerProviderStateMixin {
  late final _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _height = _hop.drive(
    Tween(
      begin: 0.0,
      end: -9.0,
    ).chain(CurveTween(curve: const Cubic(0, 0, 0.2, 1))),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _hop.value = 0;
    } else if (!_hop.isAnimating) {
      unawaited(_hop.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return Padding(
      // Up to where it hops, and the tail below it.
      padding: const EdgeInsets.only(top: 9, bottom: 10),
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _height,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, _height.value),
            child: child,
          ),
          child: CustomPaint(
            painter: _BubblePainter(
              color: colors.card,
              border: colors.border,
              radius: theme.radius * 0.7,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              child: Text(
                widget.text.toUpperCase(),
                style: theme.text(
                  lineHeight: 20,
                  weight: FontWeight.w900,
                  color: colors.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.color,
    required this.border,
    required this.radius,
  });

  final Color color;
  final Color border;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final bottom = size.height;
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          Radius.circular(radius),
        ),
      ),
      Path()
        ..moveTo(middle - 9, bottom - 2)
        ..lineTo(middle - 1.5, bottom + 6)
        ..quadraticBezierTo(middle, bottom + 7.5, middle + 1.5, bottom + 6)
        ..lineTo(middle + 9, bottom - 2)
        ..close(),
    );
    canvas
      ..drawPath(shape, Paint()..color = color)
      ..drawPath(
        shape,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.color != color || old.border != border || old.radius != radius;
}

/// The banner above a part of a [SquishLessonPath].
class SquishLessonHeader extends StatelessWidget {
  /// Creates a banner.
  const SquishLessonHeader({
    super.key,
    required this.title,
    this.description,
    this.action,
  });

  /// Such as "Unit 1".
  final String title;

  /// What it is about.
  final String? description;

  /// At the end, such as a button.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final fill = theme.colors.primary;
    return SquishSurface(
      color: fill.color,
      edgeColor: fill.edge,
      radius: theme.radius,
      depth: theme.depth,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.text(
                        size: 20,
                        lineHeight: 26,
                        weight: FontWeight.w900,
                        color: fill.foreground,
                      ),
                    ),
                  ),
                  if (description case final description?)
                    Text(
                      description,
                      style: theme.text(
                        weight: FontWeight.w700,
                        color: fill.foreground,
                      ),
                    ),
                ],
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'glyph.dart';
import 'pop_in.dart';
import 'svg.dart';
import 'theme.dart';

/// What happened on a day of a [SquishStreak].
enum SquishStreakState {
  /// A tick.
  done,

  /// A snowflake, for a day that was skipped without losing the streak.
  frozen,

  /// A cross.
  missed,

  /// Still to come.
  upcoming,
}

/// One day of a [SquishStreak].
@immutable
class SquishStreakDay {
  /// Creates a day.
  const SquishStreakDay({
    required this.label,
    required this.semanticLabel,
    this.state = SquishStreakState.upcoming,
    this.today = false,
  });

  /// A letter or two, such as "M".
  final String label;

  /// What a screen reader says, such as "Monday, done".
  final String semanticLabel;

  /// What happened that day.
  final SquishStreakState state;

  /// Whether to put a ring around it.
  final bool today;
}

/// Days in a row, with a flame that burns while the streak is alive.
///
/// ```dart
/// SquishStreak(
///   days: 12,
///   label: 'day streak',
///   lit: doneToday,
///   week: const [
///     SquishStreakDay(
///       label: 'M',
///       semanticLabel: 'Monday, done',
///       state: SquishStreakState.done,
///     ),
///     SquishStreakDay(label: 'T', semanticLabel: 'Tuesday', today: true),
///   ],
/// )
/// ```
class SquishStreak extends StatelessWidget {
  /// Creates a streak.
  const SquishStreak({
    super.key,
    required this.days,
    this.label,
    this.lit = true,
    this.week = const [],
  });

  /// How many days in a row.
  final int days;

  /// Below the number, such as "day streak".
  final String? label;

  /// Whether the flame burns. Turn it off while there is still something to do
  /// today.
  final bool lit;

  /// The days below it, usually seven.
  final List<SquishStreakDay> week;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Column(
            children: [
              SquishFlame(lit: lit, size: 96),
              const SizedBox(height: 8),
              PopIn(
                trigger: days,
                from: 0.5,
                child: Text(
                  '$days',
                  style: theme
                      .text(size: 60, lineHeight: 62, weight: FontWeight.w900)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              if (label case final label?)
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.text(
                    size: 18,
                    lineHeight: 28,
                    weight: FontWeight.w700,
                    color: theme.colors.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        if (week.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 384),
              child: Row(
                children: [for (final day in week) Expanded(child: _Day(day))],
              ),
            ),
          ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final SquishStreakDay day;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final state = day.state;
    final (fill, glyph, stroke) = switch (state) {
      SquishStreakState.done => (colors.primary, Glyph.check, 3.5),
      SquishStreakState.frozen => (colors.pop, Glyph.snow, 2.25),
      SquishStreakState.missed => (null, Glyph.close, 3.5),
      SquishStreakState.upcoming => (null, null, 0.0),
    };

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: day.semanticLabel,
      child: Column(
        spacing: 6,
        children: [
          Text(
            day.label,
            maxLines: 1,
            style: theme.text(
              size: 14,
              lineHeight: 20,
              weight: FontWeight.w700,
              color: day.today ? colors.primaryText : colors.mutedForeground,
            ),
          ),
          // The ring around today, with some room inside it.
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                width: 3,
                color: day.today
                    ? colors.primary.color
                    : colors.primary.color.withValues(alpha: 0),
              ),
            ),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.secondary.color,
              ),
              child: PopIn(
                trigger: state,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill?.color,
                  ),
                  child: glyph == null
                      ? null
                      : GlyphIcon(
                          glyph,
                          size: 20,
                          stroke: stroke,
                          color: fill?.foreground ?? colors.mutedForeground,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The flame of a [SquishStreak], also for a small count in a header. It is only
/// a picture, so say the same in words.
class SquishFlame extends StatefulWidget {
  /// Creates a flame.
  const SquishFlame({super.key, this.lit = true, this.size = 36});

  /// Whether it burns. Otherwise it is grey.
  final bool lit;

  /// The height.
  final double size;

  @override
  State<SquishFlame> createState() => _SquishFlameState();
}

class _SquishFlameState extends State<SquishFlame>
    with TickerProviderStateMixin {
  late final _flicker = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: widget.lit ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SquishFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final target = widget.lit ? 1.0 : 0.0;
    if (still) {
      _light.value = target;
    } else if (_light.value != target) {
      unawaited(widget.lit ? _light.forward() : _light.reverse());
    }
    if (widget.lit && !still) {
      if (!_flicker.isAnimating) unawaited(_flicker.repeat());
    } else {
      _flicker.value = 0;
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SquishTheme.of(context).colors;
    return CustomPaint(
      size: Size(widget.size * 64 / 72, widget.size),
      painter: _FlamePainter(
        flicker: _flicker,
        light: _light,
        fill: colors.primary,
        off: colors.off,
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter({
    required this.flicker,
    required this.light,
    required this.fill,
    required this.off,
  }) : super(repaint: Listenable.merge([flicker, light]));

  final Animation<double> flicker;
  final Animation<double> light;
  final SquishFill fill;
  final Color off;

  static final _outside = svgPath(
    'M33 5c1 12 19 19 20 37 1 15-8 25-21 25S10 57 11 42c1-9 7-13 8-22 4 2 7 6 '
    '8 10 5-7 7-15 6-25z',
  );
  static final _inside = svgPath(
    'M33 37c0 7 9 10 9 19 0 7-4 11-10 11s-10-4-10-11c0-5 3-7 4-11 2 1 3 2 4 4 '
    '2-4 3-7 3-12z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    final lit = light.value;
    // It sways from one side to the other, and stretches in between.
    final wave = math.sin(flicker.value * 2 * math.pi);
    final sway = -math.cos(flicker.value * 2 * math.pi);
    canvas
      ..scale(size.height / 72)
      ..translate(32, 70);
    if (flicker.value > 0) canvas.rotate(sway * 0.026 * lit);
    canvas
      ..scale(
        (1 - wave * 0.04 * lit) * (0.9 + 0.1 * lit),
        (1 + wave * 0.055 * lit) * (0.9 + 0.1 * lit),
      )
      ..translate(-32, -70);

    void draw(Path path, Color color, double width) => canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = width > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round,
    );
    final color = Color.lerp(off, fill.color, lit)!;
    if (lit > 0) {
      final below = _outside.shift(Offset(0, 4 * lit));
      final edge = Color.lerp(off, fill.edge, lit)!;
      draw(below, edge, 0);
      draw(below, edge, 6);
    }
    draw(_outside, color, 0);
    draw(_outside, color, 6);
    // The fill and the stroke overlap, so they are mixed instead of see-through.
    final core = Color.lerp(color, const Color(0xffffffff), 0.4 + 0.45 * lit)!;
    draw(_inside, core, 0);
    draw(_inside, core, 3);
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.fill != fill || old.off != off;
}

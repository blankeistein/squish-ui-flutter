import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';

/// One thing that a [SquishBarChart] or [SquishLineChart] shows, with a value for
/// every label.
@immutable
class SquishSeries {
  /// Creates a series.
  const SquishSeries(this.label, this.values, {this.color});

  /// Its name.
  final String label;

  /// From the first label to the last.
  final List<double> values;

  /// Its colour. The next one of [SquishColors.chart] by default.
  final Color? color;
}

/// Writes a value, such as `'$value min'`.
typedef SquishChartFormat = String Function(double value);

/// Bars to compare amounts. Tap one, or point at it, to read its value.
///
/// ```dart
/// const SquishBarChart(
///   labels: ['Mon', 'Tue', 'Wed'],
///   series: [SquishSeries('Minutes', [20, 35, 15])],
/// )
/// ```
class SquishBarChart extends StatelessWidget {
  /// Creates bars, as wide as they can be.
  const SquishBarChart({
    super.key,
    required this.labels,
    required this.series,
    this.stacked = false,
    this.height = 240,
    this.format,
    this.semanticLabel,
  });

  /// Below the bars.
  final List<String> labels;

  /// What the bars stand for. With more than one there is a legend.
  final List<SquishSeries> series;

  /// Whether the series are on top of each other, instead of side by side. Only
  /// for values above 0.
  final bool stacked;

  /// The height of the chart, without the legend.
  final double height;

  /// Writes the values.
  final SquishChartFormat? format;

  /// What a screen reader calls it, before the values.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _Chart(
    kind: stacked ? _Kind.stacked : _Kind.bars,
    labels: labels,
    series: series,
    height: height,
    format: format ?? _plain,
    semanticLabel: semanticLabel,
  );
}

/// Lines to see how something changes. Slide over it to read the values.
///
/// ```dart
/// const SquishLineChart(
///   labels: ['Mon', 'Tue', 'Wed'],
///   series: [SquishSeries('Visitors', [40, 180, 310])],
/// )
/// ```
class SquishLineChart extends StatelessWidget {
  /// Creates lines, as wide as they can be.
  const SquishLineChart({
    super.key,
    required this.labels,
    required this.series,
    this.height = 240,
    this.format,
    this.semanticLabel,
  });

  /// Below the lines.
  final List<String> labels;

  /// What the lines stand for. One line has a tint below it, and more of them have
  /// a legend.
  final List<SquishSeries> series;

  /// The height of the chart, without the legend.
  final double height;

  /// Writes the values.
  final SquishChartFormat? format;

  /// What a screen reader calls it, before the values.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _Chart(
    kind: _Kind.lines,
    labels: labels,
    series: series,
    height: height,
    format: format ?? _plain,
    semanticLabel: semanticLabel,
  );
}

enum _Kind { bars, stacked, lines }

/// Without `.0`, and without a tail of nines.
String _plain(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : '${double.parse(value.toStringAsFixed(2))}';

/// A round step, so that about four of them fit in [range].
double _step(double range) {
  if (range <= 0) return 1;
  final rough = range / 4;
  final power = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final part = rough / power;
  return power *
      (part <= 1
          ? 1
          : part <= 2
          ? 2
          : part <= 2.5
          ? 2.5
          : part <= 5
          ? 5
          : 10);
}

class _Chart extends StatefulWidget {
  const _Chart({
    required this.kind,
    required this.labels,
    required this.series,
    required this.height,
    required this.format,
    required this.semanticLabel,
  });

  final _Kind kind;
  final List<String> labels;
  final List<SquishSeries> series;
  final double height;
  final SquishChartFormat format;
  final String? semanticLabel;

  @override
  State<_Chart> createState() => _ChartState();
}

class _ChartState extends State<_Chart> with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  late final CurvedAnimation _ease;

  /// The values before the last change, or null for the first time.
  List<List<double>>? _from;
  int? _at;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _ease = CurvedAnimation(parent: _motion, curve: Curves.easeOutCubic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motion.value == 0) _start();
  }

  void _start() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _motion.value = 1;
    } else {
      unawaited(_motion.forward(from: 0));
    }
  }

  static List<List<double>> _values(_Chart chart) => [
    for (final one in chart.series) one.values,
  ];

  @override
  void didUpdateWidget(_Chart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_at case final at? when at >= widget.labels.length) _at = null;
    final old = _values(oldWidget);
    final now = _values(widget);
    var same = old.length == now.length;
    for (var i = 0; same && i < now.length; i++) {
      if (old[i].length != now[i].length) {
        same = false;
      } else {
        for (var j = 0; j < now[i].length; j++) {
          if (old[i][j] != now[i][j]) same = false;
        }
      }
    }
    if (same) return;
    _from = old;
    _start();
  }

  @override
  void dispose() {
    _ease.dispose();
    _motion.dispose();
    super.dispose();
  }

  void _select(int? at) {
    if (at != _at) setState(() => _at = at);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || widget.labels.isEmpty) {
      return KeyEventResult.ignored;
    }
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => ltr ? -1 : 1,
      LogicalKeyboardKey.arrowRight => ltr ? 1 : -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _select(((_at ?? -step) + step).clamp(0, widget.labels.length - 1));
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final series = widget.series;
    final labels = widget.labels;
    assert(
      series.every((one) => one.values.length == labels.length),
      'Every series needs a value for each label.',
    );
    final fills = [
      for (final (i, one) in series.indexed)
        one.color ?? colors.chart[i % colors.chart.length],
    ];

    final all = <double>[
      0,
      if (widget.kind == _Kind.stacked)
        for (var i = 0; i < labels.length; i++)
          series.fold(0, (sum, one) => sum + one.values[i])
      else
        for (final one in series) ...one.values,
    ];
    final top = all.reduce(math.max);
    final bottom = all.reduce(math.min);
    final step = _step(top - bottom);
    final high = math.max((top / step).ceil() * step, bottom < 0 ? 0.0 : step);
    final low = (bottom / step).floor() * step;

    final small = theme.text(
      size: 13,
      lineHeight: 18,
      weight: FontWeight.w600,
      color: colors.mutedForeground,
    );
    final scaler = MediaQuery.textScalerOf(context);
    TextPainter write(String text) => TextPainter(
      text: TextSpan(text: text, style: small),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final marks = [
      for (var i = 0; low + i * step <= high + step / 2; i++)
        (low + i * step, write(widget.format(low + i * step))),
    ];
    final names = [for (final label in labels) write(label)];

    final chart = SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final frame = _Frame(
            size: box.biggest,
            count: labels.length,
            low: low,
            high: high,
            axis: marks.fold(
              0,
              (width, mark) => math.max(width, mark.$2.width),
            ),
            line: small.fontSize! * 1.4,
            ltr: Directionality.of(context) == TextDirection.ltr,
          );
          return MouseRegion(
            onHover: (event) => _select(frame.at(event.localPosition)),
            onExit: (_) => _select(null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapDown: (details) => _select(frame.at(details.localPosition)),
              onHorizontalDragUpdate: (details) =>
                  _select(frame.at(details.localPosition)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        motion: _ease,
                        kind: widget.kind,
                        frame: frame,
                        from: _from,
                        to: _values(widget),
                        fills: fills,
                        marks: marks,
                        names: names,
                        at: _at,
                        grid: colors.border,
                        lit: colors.muted,
                        card: colors.card,
                        ring: _focused ? colors.ring : null,
                      ),
                    ),
                  ),
                  if (_at case final at?)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomSingleChildLayout(
                          delegate: _TipLayout(frame.x(at), frame.slot / 2),
                          child: _tip(theme, at, fills),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );

    return Semantics(
      container: true,
      image: true,
      label: [
        ?widget.semanticLabel,
        for (final (i, label) in labels.indexed)
          '$label: ${[for (final one in series) '${one.label} ${widget.format(one.values[i])}'].join(', ')}',
      ].join('. '),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Focus(
              onKeyEvent: _onKey,
              onFocusChange: (focused) => setState(() {
                _focused =
                    focused &&
                    FocusManager.instance.highlightMode ==
                        FocusHighlightMode.traditional;
                if (!focused) _at = null;
              }),
              child: chart,
            ),
            if (series.length > 1)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 18,
                runSpacing: 6,
                children: [
                  for (final (i, one) in series.indexed)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        _Dot(fills[i]),
                        Flexible(
                          child: Text(
                            one.label,
                            style: theme.text(
                              size: 14,
                              lineHeight: 20,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _tip(SquishThemeData theme, int at, List<Color> fills) {
    final colors = theme.colors;
    return SquishSurface(
      color: colors.card,
      borderColor: colors.border,
      edgeColor: colors.border,
      radius: theme.radius * 0.8,
      depth: theme.smallDepth,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                widget.labels[at],
                style: theme.text(
                  size: 14,
                  lineHeight: 20,
                  weight: FontWeight.w800,
                ),
              ),
              for (final (i, one) in widget.series.indexed)
                _ValueRow(
                  color: fills[i],
                  label: one.label,
                  value: widget.format(one.values[at]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 12,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}

/// A colour, what it stands for, and how much that is.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Row(
      spacing: 8,
      children: [
        _Dot(color),
        Expanded(
          child: Text(
            label,
            style: theme.text(
              size: 14,
              lineHeight: 20,
              color: theme.colors.mutedForeground,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 8),
          child: Text(
            value,
            style: theme
                .text(size: 14, lineHeight: 20, weight: FontWeight.w800)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}

/// Next to the point, at whichever side has room.
class _TipLayout extends SingleChildLayoutDelegate {
  const _TipLayout(this.x, this.half);

  final double x;
  final double half;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: math.min(240, constraints.maxWidth));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final gap = math.min(half, 24.0) + 8;
    final right = x + gap;
    final left = right + childSize.width <= size.width
        ? right
        : x - gap - childSize.width;
    return Offset(left.clamp(0, math.max(0, size.width - childSize.width)), 0);
  }

  @override
  bool shouldRelayout(_TipLayout old) => old.x != x || old.half != half;
}

/// Where everything goes.
class _Frame {
  _Frame({
    required Size size,
    required this.count,
    required this.low,
    required this.high,
    required double axis,
    required double line,
    required this.ltr,
  }) : plot = Rect.fromLTRB(
         ltr ? axis + 10 : 0,
         line / 2,
         size.width - (ltr ? 0 : axis + 10),
         math.max(line, size.height - line - 10),
       );

  final Rect plot;
  final int count;
  final double low;
  final double high;
  final bool ltr;

  double get slot => count == 0 ? plot.width : plot.width / count;

  double x(int index) => ltr
      ? plot.left + slot * (index + 0.5)
      : plot.right - slot * (index + 0.5);

  double y(double value) =>
      plot.bottom - (value - low) / (high - low) * plot.height;

  int? at(Offset point) {
    if (count == 0) return null;
    final along = ltr ? point.dx - plot.left : plot.right - point.dx;
    return (along / slot).floor().clamp(0, count - 1);
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.motion,
    required this.kind,
    required this.frame,
    required this.from,
    required this.to,
    required this.fills,
    required this.marks,
    required this.names,
    required this.at,
    required this.grid,
    required this.lit,
    required this.card,
    required this.ring,
  }) : super(repaint: motion);

  final Animation<double> motion;
  final _Kind kind;
  final _Frame frame;
  final List<List<double>>? from;
  final List<List<double>> to;
  final List<Color> fills;
  final List<(double, TextPainter)> marks;
  final List<TextPainter> names;
  final int? at;
  final Color grid;
  final Color lit;
  final Color card;
  final Color? ring;

  double _value(int series, int index) {
    final old = from;
    final start =
        old != null && series < old.length && index < old[series].length
        ? old[series][index]
        : 0.0;
    final end = to[series][index];
    return start + (end - start) * motion.value;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = frame.plot;
    final paint = Paint();

    if (ring case final ring?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(6),
          const Radius.circular(10),
        ),
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    if (at case final at? when kind != _Kind.lines) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(frame.x(at), plot.center.dy),
            width: math.max(0, frame.slot - 4),
            height: plot.height,
          ),
          const Radius.circular(10),
        ),
        paint..color = lit,
      );
    }

    for (final (value, text) in marks) {
      final y = frame.y(value);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()
          ..color = grid
          ..strokeWidth = value == 0 ? 2 : 1,
      );
      text.paint(
        canvas,
        Offset(
          frame.ltr ? plot.left - 10 - text.width : plot.right + 10,
          y - text.height / 2,
        ),
      );
    }

    // Leaves out names when they would touch each other.
    final widest = names.fold(
      0.0,
      (width, name) => math.max(width, name.width),
    );
    final every = math.max(1, ((widest + 8) / frame.slot).ceil());
    for (var i = 0; i < names.length; i += every) {
      final name = names[i];
      final room = math.max(0.0, size.width - name.width);
      final left = (frame.x(i) - name.width / 2).clamp(0.0, room).toDouble();
      name.paint(canvas, Offset(left, plot.bottom + 10));
    }

    switch (kind) {
      case _Kind.bars:
        _bars(canvas);
      case _Kind.stacked:
        _stacks(canvas);
      case _Kind.lines:
        _lines(canvas);
    }
  }

  void _bar(
    Canvas canvas,
    double left,
    double width,
    double start,
    double end,
    Color color, {
    required bool round,
  }) {
    if (start == end) return;
    final up = end <= start;
    final radius = Radius.circular(
      round ? math.min(8.0, math.min(width / 2, (end - start).abs())) : 0.0,
    );
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        left,
        math.min(start, end),
        left + width,
        math.max(start, end),
        topLeft: up ? radius : Radius.zero,
        topRight: up ? radius : Radius.zero,
        bottomLeft: up ? Radius.zero : radius,
        bottomRight: up ? Radius.zero : radius,
      ),
      Paint()..color = color,
    );
  }

  void _bars(Canvas canvas) {
    final series = to.length;
    if (series == 0) return;
    const gap = 3.0;
    final room = (frame.slot * 0.72 - gap * (series - 1)) / series;
    final width = room.clamp(2.0, 32.0).toDouble();
    final all = width * series + gap * (series - 1);
    for (var i = 0; i < frame.count; i++) {
      for (var one = 0; one < series; one++) {
        final place = frame.ltr ? one : series - 1 - one;
        _bar(
          canvas,
          frame.x(i) - all / 2 + place * (width + gap),
          width,
          frame.y(0),
          frame.y(_value(one, i)),
          fills[one],
          round: true,
        );
      }
    }
  }

  void _stacks(Canvas canvas) {
    final width = math.min(36, frame.slot * 0.72).toDouble();
    for (var i = 0; i < frame.count; i++) {
      final top = [
        for (var one = 0; one < to.length; one++)
          if (to[one][i] > 0) one,
      ].lastOrNull;
      var sum = 0.0;
      for (var one = 0; one < to.length; one++) {
        final value = _value(one, i);
        final start = frame.y(sum);
        final end = frame.y(sum += value);
        // A thin line of the card between two parts.
        final gap = one > 0 && start - end > 4 ? 2.0 : 0.0;
        _bar(
          canvas,
          frame.x(i) - width / 2,
          width,
          start - gap,
          end,
          fills[one],
          round: one == top,
        );
      }
    }
  }

  void _lines(Canvas canvas) {
    if (frame.count == 0) return;
    if (at case final at?) {
      final x = frame.x(at);
      canvas.drawLine(
        Offset(x, frame.plot.top),
        Offset(x, frame.plot.bottom),
        Paint()
          ..color = grid
          ..strokeWidth = 2,
      );
    }
    for (var one = 0; one < to.length; one++) {
      final points = [
        for (var i = 0; i < frame.count; i++)
          Offset(frame.x(i), frame.y(_value(one, i))),
      ];
      final line = _smooth(points);
      if (to.length == 1) {
        canvas.drawPath(
          Path.from(line)
            ..lineTo(points.last.dx, frame.y(0))
            ..lineTo(points.first.dx, frame.y(0))
            ..close(),
          Paint()..color = fills[one].withValues(alpha: 0.18),
        );
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = fills[one]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      for (final (i, point) in points.indexed) {
        if (i != at && points.length > 1) continue;
        canvas
          ..drawCircle(point, 9, Paint()..color = card)
          ..drawCircle(point, 6, Paint()..color = fills[one]);
      }
    }
  }

  /// A curve through all points that never goes higher or lower than they do.
  static Path _smooth(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    final last = points.length - 1;
    double slope(int i) =>
        (points[i + 1].dy - points[i].dy) / (points[i + 1].dx - points[i].dx);
    double tangent(int i) {
      if (i == 0) return slope(0);
      if (i == last) return slope(last - 1);
      final before = slope(i - 1);
      final after = slope(i);
      if (before * after <= 0) return 0;
      return 2 * before * after / (before + after);
    }

    for (var i = 0; i < last; i++) {
      final a = points[i];
      final b = points[i + 1];
      final third = (b.dx - a.dx) / 3;
      path.cubicTo(
        a.dx + third,
        a.dy + tangent(i) * third,
        b.dx - third,
        b.dy - tangent(i + 1) * third,
        b.dx,
        b.dy,
      );
    }
    return path;
  }

  // The texts are new every time.
  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// A part of a [SquishDonutChart].
@immutable
class SquishPart {
  /// Creates a part.
  const SquishPart(this.label, this.value, {this.color}) : assert(value >= 0);

  /// Its name.
  final String label;

  /// How much it is. All parts together make the whole ring.
  final double value;

  /// Its colour. The next one of [SquishColors.chart] by default.
  final Color? color;
}

/// A ring that shows the parts of a whole. Best with up to five parts.
///
/// ```dart
/// const SquishDonutChart(
///   parts: [SquishPart('Sleep', 8), SquishPart('Work', 7)],
///   child: Text('24 h'),
/// )
/// ```
class SquishDonutChart extends StatefulWidget {
  /// Creates a ring, with a list of the parts next to it.
  const SquishDonutChart({
    super.key,
    required this.parts,
    this.size = 180,
    this.format,
    this.semanticLabel,
    this.child,
  });

  /// Clockwise from the top.
  final List<SquishPart> parts;

  /// The width and height of the ring.
  final double size;

  /// Writes the values.
  final SquishChartFormat? format;

  /// What a screen reader calls it, before the parts.
  final String? semanticLabel;

  /// In the middle, usually a [Text].
  final Widget? child;

  @override
  State<SquishDonutChart> createState() => _SquishDonutChartState();
}

class _SquishDonutChartState extends State<SquishDonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  int? _at;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motion.value != 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _motion.value = 1;
    } else {
      unawaited(_motion.forward());
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  double get _total => widget.parts.fold(0, (sum, part) => sum + part.value);

  int? _find(Offset point) {
    final from = point - Offset(widget.size / 2, widget.size / 2);
    final radius = widget.size / 2;
    if (from.distance > radius || from.distance < radius * 0.5) return null;
    final turn = (from.direction / (2 * math.pi) + 0.25) % 1;
    var end = 0.0;
    for (final (i, part) in widget.parts.indexed) {
      end += part.value / _total;
      if (turn < end) return i;
    }
    return null;
  }

  void _select(int? at) {
    if (at != _at) setState(() => _at = at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final format = widget.format ?? _plain;
    final parts = widget.parts;
    final fills = [
      for (final (i, part) in parts.indexed)
        part.color ?? colors.chart[i % colors.chart.length],
    ];

    final ring = SizedBox.square(
      dimension: widget.size,
      child: MouseRegion(
        onHover: (event) => _select(_find(event.localPosition)),
        onExit: (_) => _select(null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: (details) {
            final at = _find(details.localPosition);
            _select(at == _at ? null : at);
          },
          child: CustomPaint(
            painter: _RingPainter(
              motion: _motion,
              values: [for (final part in parts) part.value],
              total: _total,
              fills: fills,
              at: _at,
              empty: colors.muted,
            ),
            child: Center(
              child: SizedBox(
                width: widget.size * 0.5,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DefaultTextStyle.merge(
                    style: theme.text(
                      size: widget.size * 0.16,
                      lineHeight: widget.size * 0.2,
                      weight: FontWeight.w800,
                    ),
                    child: widget.child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      image: true,
      label: [
        ?widget.semanticLabel,
        for (final part in parts) '${part.label} ${format(part.value)}',
      ].join('. '),
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 28,
          runSpacing: 20,
          children: [
            ring,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260, minWidth: 140),
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    for (final (i, part) in parts.indexed)
                      Opacity(
                        opacity: _at == null || _at == i ? 1 : 0.4,
                        child: _ValueRow(
                          color: fills[i],
                          label: part.label,
                          value: format(part.value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.motion,
    required this.values,
    required this.total,
    required this.fills,
    required this.at,
    required this.empty,
  }) : super(repaint: motion);

  final Animation<double> motion;
  final List<double> values;
  final double total;
  final List<Color> fills;
  final int? at;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    final thickness = size.width * 0.18;
    final circle = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.width - thickness) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    if (total <= 0) {
      canvas.drawOval(circle, paint..color = empty);
      return;
    }
    final shown = Curves.easeOutCubic.transform(motion.value) * 2 * math.pi;
    final many = values.where((value) => value > 0).length > 1;
    final gap = many ? 4 / circle.width * 2 : 0.0;
    var start = -math.pi / 2;
    for (final (i, value) in values.indexed) {
      final sweep = value / total * shown;
      canvas.drawArc(
        circle,
        start + gap / 2,
        math.max(0, sweep - gap),
        false,
        paint
          ..color = at == null || at == i
              ? fills[i]
              : fills[i].withValues(alpha: 0.35),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}

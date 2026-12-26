import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'confetti.dart';
import 'curves.dart';
import 'pop_in.dart';
import 'press.dart';
import 'surface.dart';
import 'svg.dart';
import 'theme.dart';

/// What a [SquishRewardChest] looks like.
enum SquishRewardLook {
  /// A treasure chest.
  chest,

  /// A present with a bow.
  gift,
}

/// A chest that wiggles until someone presses it. Then its lid springs open, and
/// out comes [child], with confetti.
///
/// ```dart
/// SquishRewardChest(
///   open: open,
///   onOpen: () => setState(() => open = true),
///   child: const Column(
///     children: [
///       SquishRewardIcon(Icon(Icons.diamond)),
///       Text('+50 gems'),
///     ],
///   ),
/// )
/// ```
class SquishRewardChest extends StatefulWidget {
  /// Creates a chest. It is locked when [onOpen] is null.
  const SquishRewardChest({
    super.key,
    required this.open,
    required this.onOpen,
    this.look = SquishRewardLook.chest,
    this.width = 160,
    this.celebrate = true,
    this.semanticLabel,
    this.child,
  });

  /// Whether it is open.
  final bool open;

  /// Called when someone presses the closed chest.
  final VoidCallback? onOpen;

  /// A chest or a gift.
  final SquishRewardLook look;

  /// The width of the chest.
  final double width;

  /// Whether it throws confetti when it is pressed.
  final bool celebrate;

  /// What a screen reader calls it. "Open your reward" by default.
  final String? semanticLabel;

  /// What is inside. It keeps its place above the chest while that is closed, and
  /// screen readers read it out when it opens.
  final Widget? child;

  @override
  State<SquishRewardChest> createState() => _SquishRewardChestState();
}

class _SquishRewardChestState extends State<SquishRewardChest>
    with TickerProviderStateMixin {
  final _picture = GlobalKey();
  late final _lid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: widget.open ? 1 : 0,
  );
  late final _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  bool get _locked => !widget.open && widget.onOpen == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SquishRewardChest oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) {
      if (_still) {
        _lid.value = widget.open ? 1 : 0;
      } else if (widget.open) {
        unawaited(_lid.forward(from: 0));
      } else {
        unawaited(
          _lid.animateBack(0, duration: const Duration(milliseconds: 250)),
        );
      }
    }
    _sync();
  }

  void _sync() {
    if (!widget.open && !_locked && !_still) {
      if (!_wiggle.isAnimating) unawaited(_wiggle.repeat());
    } else {
      _wiggle.value = 0;
    }
  }

  @override
  void dispose() {
    _lid.dispose();
    _wiggle.dispose();
    super.dispose();
  }

  void _open() {
    if (widget.celebrate) showSquishConfetti(_picture.currentContext!);
    widget.onOpen!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final open = widget.open;

    Widget chest = PressDetector(
      // An open chest is only a picture, but not a grey one.
      onPressed: open ? () {} : (widget.onOpen == null ? null : _open),
      button: true,
      semanticLabel: widget.semanticLabel ?? theme.words.openReward,
      builder: (context, state) => CustomPaint(
        key: _picture,
        size: Size(widget.width, widget.width * 100 / 128),
        painter: _ChestPainter(
          look: widget.look,
          lid: _lid,
          wiggle: _wiggle,
          press: state.press,
          squashes: !_still,
          colors: colors,
          focusColor: state.focused ? colors.ring : null,
        ),
      ),
    );
    chest = ExcludeFocus(
      excluding: open,
      child: ExcludeSemantics(
        excluding: open,
        child: IgnorePointer(ignoring: open, child: chest),
      ),
    );
    if (_locked) {
      chest = ColorFiltered(colorFilter: _grey, child: chest);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.child case final child?)
          Semantics(
            container: true,
            liveRegion: true,
            child: Visibility(
              visible: open,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: PopIn(
                trigger: open,
                lift: 80,
                delay: 0.12,
                duration: const Duration(milliseconds: 800),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DefaultTextStyle.merge(
                    style: theme.text(
                      size: 20,
                      lineHeight: 26,
                      weight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        chest,
      ],
    );
  }

  static const _grey = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

/// An icon on a coin, for what is inside a [SquishRewardChest].
class SquishRewardIcon extends StatelessWidget {
  /// Creates a coin. It is blue, or whatever goes with your colour.
  const SquishRewardIcon(this.icon, {super.key, this.fill, this.size = 56});

  /// Usually an [Icon].
  final Widget icon;

  /// The colours of the coin. The contrasting second colour by default.
  final SquishFill? fill;

  /// The width of the coin.
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final fill = this.fill ?? theme.colors.pop;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SquishSurface(
        color: fill.color,
        edgeColor: fill.edge,
        radius: size / 2,
        depth: theme.depth,
        child: SizedBox.square(
          dimension: size,
          child: IconTheme.merge(
            data: IconThemeData(color: fill.foreground, size: size * 0.58),
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// Draws on a grid of 128 by 100, like the one on the web.
class _ChestPainter extends CustomPainter {
  _ChestPainter({
    required this.look,
    required this.lid,
    required this.wiggle,
    required this.press,
    required this.squashes,
    required this.colors,
    required this.focusColor,
  }) : super(repaint: Listenable.merge([lid, wiggle, press]));

  final SquishRewardLook look;
  final Animation<double> lid;
  final Animation<double> wiggle;
  final Animation<double> press;
  final bool squashes;
  final SquishColors colors;
  final Color? focusColor;

  static const _white = Color(0xffffffff);
  static const _black = Color(0xff000000);

  static final _paths = <String, Path>{};

  void _fill(Canvas canvas, String data, Color color) =>
      canvas.drawPath(_paths[data] ??= svgPath(data), Paint()..color = color);

  void _box(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    double radius,
    Color color,
  ) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, width, height),
      Radius.circular(radius),
    ),
    Paint()..color = color,
  );

  /// The place of a wiggle, from -1 to 1. It rests most of the time.
  double get _tilt {
    final t = wiggle.value;
    if (t < 0.72) return 0;
    final part = (t - 0.72) / 0.28;
    // Softer at both ends.
    return math.sin(part * 6 * math.pi) * math.sin(part * math.pi);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 128);
    if (focusColor case final color?) {
      canvas.drawRRect(
        RRect.fromLTRBR(-4, -4, 132, 104, const Radius.circular(16)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    final down = press.value;
    canvas.translate(64, 100);
    if (squashes) {
      canvas.scale(1 + 0.05 * down, 1 - 0.12 * down);
    } else {
      canvas.translate(0, 4 * down);
    }
    canvas
      ..rotate(_tilt * 0.07)
      ..translate(-64, -100);

    final spring = SquishCurves.squish.transform(lid.value);
    // The treasure is a little later than the lid.
    final late = SquishCurves.squish.transform(
      ((lid.value - 0.12) / 0.88).clamp(0, 1),
    );
    switch (look) {
      case SquishRewardLook.chest:
        _chest(canvas, spring, late);
      case SquishRewardLook.gift:
        _gift(canvas, late);
    }
  }

  void _chest(Canvas canvas, double t, double late) {
    final main = colors.primary;
    final pop = colors.pop;

    // The inside of the lid, which you only see when it is up.
    canvas
      ..save()
      ..translate(0, 60)
      ..scale(1, 0.5 + 0.5 * t)
      ..translate(0, -60);
    _fill(
      canvas,
      'M10 60V26A24 24 0 0 1 34 2h60a24 24 0 0 1 24 24v34z',
      main.edge,
    );
    _fill(
      canvas,
      'M18 60V28A18 18 0 0 1 36 10h56a18 18 0 0 1 18 18v32z',
      Color.lerp(main.edge, _black, 0.6)!,
    );
    canvas.restore();
    _treasure(canvas, late);

    _fill(
      canvas,
      'M10 54h108v26a18 18 0 0 1-18 18H28a18 18 0 0 1-18-18z',
      main.edge,
    );
    _fill(
      canvas,
      'M10 54h108v18a18 18 0 0 1-18 18H28a18 18 0 0 1-18-18z',
      main.color,
    );
    _fill(
      canvas,
      'M10 70a20 20 0 0 1 20 20h-2a18 18 0 0 1-18-18z'
      'M118 70a20 20 0 0 0-20 20h2a18 18 0 0 0 18-18z',
      pop.color,
    );

    // The lid folds back, until only its front rim is left.
    canvas
      ..save()
      ..translate(0, 10 - 10 * t)
      ..scale(1, 1 - 0.75 * t)
      ..translate(0, -10);
    _fill(
      canvas,
      'M8 56V38A28 28 0 0 1 36 10h56a28 28 0 0 1 28 28v18z',
      main.color,
    );
    _fill(
      canvas,
      'M37 16h54a22 22 0 0 1 17 8 5 5 0 0 1-5 3H25a5 5 0 0 1-5-3 22 22 0 0 1 '
      '17-8z',
      _white.withValues(alpha: 0.4),
    );
    canvas.restore();

    _box(canvas, 4, 52, 120, 14, 7, pop.edge);
    _box(canvas, 4, 49, 120, 13, 6.5, pop.color);
    canvas
      ..save()
      ..translate(0, 5 * t);
    _box(canvas, 49, 45, 30, 33, 11, pop.edge);
    _box(canvas, 49, 41, 30, 33, 11, _white);
    _fill(
      canvas,
      'M64 49.5a5 5 0 0 1 2.5 9.3V64a2.5 2.5 0 0 1-5 0v-5.2a5 5 0 0 1 2.5-9.3z',
      pop.edge,
    );
    canvas.restore();
  }

  void _gift(Canvas canvas, double late) {
    final main = colors.primary;
    final pop = colors.pop;
    _treasure(canvas, late);
    _fill(
      canvas,
      'M14 54h100v30a14 14 0 0 1-14 14H28a14 14 0 0 1-14-14z',
      main.edge,
    );
    _fill(
      canvas,
      'M14 54h100v22a14 14 0 0 1-14 14H28a14 14 0 0 1-14-14z',
      main.color,
    );
    _fill(canvas, 'M54 54h20v36H54z', pop.color);
    _fill(canvas, 'M54 90h20v8H54z', pop.edge);

    // The lid flies off.
    final t = Curves.easeOut.transform(lid.value);
    if (t == 1) return;
    canvas
      ..saveLayer(
        t == 0 ? null : const Rect.fromLTRB(-90, -130, 200, 120),
        Paint()..color = _black.withValues(alpha: 1 - t),
      )
      ..translate(64 - 34 * t, 34 - 70 * t)
      ..rotate(-50 * math.pi / 180 * t)
      ..translate(-64, -34)
      ..drawPath(
        _paths['bow'] ??= svgPath(
          'M64 32C50 4 24 6 27 21c2 11 22 13 37 11z'
          'M64 32C78 4 104 6 101 21c-2 11-22 13-37 11z',
        ),
        Paint()
          ..color = pop.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeJoin = StrokeJoin.round,
      );
    _box(canvas, 6, 36, 116, 26, 9, main.edge);
    _box(canvas, 6, 32, 116, 24, 9, main.color);
    _box(canvas, 14, 36, 100, 5, 2.5, _white.withValues(alpha: 0.4));
    _fill(canvas, 'M54 32h20v24H54z', pop.color);
    _fill(canvas, 'M54 56h20v6H54z', pop.edge);
    _box(canvas, 53, 22, 22, 17, 8, pop.edge);
    _box(canvas, 53, 20, 22, 16, 8, pop.color);
    canvas.restore();
  }

  /// Coins and gems. They hide in the box until it opens.
  void _treasure(Canvas canvas, double t) {
    if (t == 0) return;
    final gold = colors.warning;
    canvas
      ..save()
      ..clipRect(const Rect.fromLTRB(-20, -60, 148, 62))
      ..translate(0, 26 * (1 - t));
    _fill(canvas, 'M22 60c2-16 18-24 42-24s40 8 42 24z', gold.color);
    final coin = Color.lerp(gold.color, const Color(0xffffd84d), 0.55)!;
    for (final (x, y) in const [
      (36.0, 46.0),
      (92.0, 46.0),
      (50.0, 38.0),
      (79.0, 37.0),
      (64.0, 45.0),
    ]) {
      canvas
        ..drawCircle(Offset(x, y + 2), 10, Paint()..color = gold.edge)
        ..drawCircle(Offset(x, y), 10, Paint()..color = coin)
        ..drawCircle(
          Offset(x, y),
          5.5,
          Paint()
            ..color = _white.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
    _gem(canvas, 'M58 24h13l6 8-12.5 14L52 32z', colors.success.color);
    _fill(canvas, 'M58 24h13l6 8H52z', _white.withValues(alpha: 0.4));
    _gem(canvas, 'M26 45l8-6 8 6-3 9H29z', colors.destructive.color);
    _fill(canvas, 'M29 44l5-3.5 3 2.5-4 3z', _white.withValues(alpha: 0.5));
    canvas.restore();
  }

  void _gem(Canvas canvas, String data, Color color) {
    _fill(canvas, data, color);
    canvas.drawPath(
      _paths[data]!,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChestPainter old) =>
      old.look != look ||
      old.squashes != squashes ||
      old.colors != colors ||
      old.focusColor != focusColor ||
      old.press != press;
}

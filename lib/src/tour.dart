import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'popup.dart';
import 'theme.dart';

/// Where the card of a [SquishTourStep] is.
enum SquishTourSide {
  /// Above what it is about, if there is room.
  above,

  /// Below what it is about, if there is room.
  below,
}

/// One thing to show with [showSquishTour].
@immutable
class SquishTourStep {
  /// Creates a step.
  const SquishTourStep({
    this.target,
    required this.title,
    this.description,
    this.side = SquishTourSide.below,
    this.radius,
  });

  /// The key of the widget that it is about. Without one the card is in the
  /// middle, such as to say hello.
  final GlobalKey? target;

  /// What it is.
  final String title;

  /// What you can do with it.
  final String? description;

  /// Where the card is.
  final SquishTourSide side;

  /// The roundness of the [target]. That of the theme by default.
  final double? radius;
}

/// Shows people around, one thing at a time. The rest of the screen goes dark.
///
/// Gives true when someone went through all [steps], and false when they skipped
/// some.
///
/// ```dart
/// final streak = GlobalKey();
///
/// await showSquishTour(
///   context,
///   steps: [
///     const SquishTourStep(title: 'Welcome!'),
///     SquishTourStep(target: streak, title: 'Your streak'),
///   ],
/// );
/// ```
///
/// A step whose target is not on the screen scrolls there. In a long `ListView`
/// that only works when it is close, because the rest does not exist yet.
Future<bool> showSquishTour(
  BuildContext context, {
  required List<SquishTourStep> steps,
  double padding = 8,
}) async {
  assert(steps.isNotEmpty);
  final navigator = Navigator.of(context, rootNavigator: true);
  final finished = await navigator.push(
    _TourRoute(
      context: context,
      navigator: navigator,
      steps: steps,
      padding: padding,
    ),
  );
  return finished ?? false;
}

class _TourRoute extends PopupRoute<bool> {
  _TourRoute({
    required BuildContext context,
    required NavigatorState navigator,
    required this.steps,
    required this.padding,
  }) : _themes = InheritedTheme.capture(from: context, to: navigator.context),
       _direction = Directionality.of(context),
       _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  final List<SquishTourStep> steps;
  final double padding;
  final CapturedThemes _themes;
  final TextDirection _direction;
  final bool _still;

  @override
  Color? get barrierColor => null;

  // Only the keys end it, so a stray tap does not.
  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration(milliseconds: _still ? 0 : 340);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: _still ? 0 : 140);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _themes.wrap(
    Directionality(
      textDirection: _direction,
      child: _Tour(steps: steps, padding: padding, animation: animation),
    ),
  );
}

class _Tour extends StatefulWidget {
  const _Tour({
    required this.steps,
    required this.padding,
    required this.animation,
  });

  final List<SquishTourStep> steps;
  final double padding;
  final Animation<double> animation;

  @override
  State<_Tour> createState() => _TourState();
}

class _TourState extends State<_Tour> with SingleTickerProviderStateMixin {
  int _index = 0;

  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _move,
    curve: Curves.easeOutCubic,
  );

  /// Where the target is, or null when there is none.
  Rect? _spot;

  /// Where the light and the card came from, and where they were drawn last.
  final _light = _Trail<RRect>();
  final _card = _Trail<Offset>();

  SquishTourStep get _step => widget.steps[_index];
  bool get _isLast => _index == widget.steps.length - 1;

  @override
  void initState() {
    super.initState();
    _spot = _find();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show();
    });
    _watch();
  }

  @override
  void dispose() {
    _progress.dispose();
    _move.dispose();
    super.dispose();
  }

  Rect? _find() {
    final target = _step.target?.currentContext;
    final box = target?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final screen = Navigator.of(context).context.findRenderObject();
    return MatrixUtils.transformRect(
      box.getTransformTo(screen),
      Offset.zero & box.size,
    );
  }

  /// Looks after every frame whether the target moved. It asks for no frames
  /// itself, so nothing runs while the screen is still.
  void _watch() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final spot = _find();
    if (spot != _spot) setState(() => _spot = spot);
    _watch();
  });

  void _show() {
    final target = _step.target?.currentContext;
    if (target == null) return;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: Duration(milliseconds: still ? 0 : 300),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _go(int index) {
    _light.leave();
    _card.leave();
    setState(() => _index = index);
    _spot = _find();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _move.value = 1;
    } else {
      unawaited(_move.forward(from: 0));
    }
    _show();
  }

  void _next() => _isLast ? Navigator.pop(context, true) : _go(_index + 1);

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final words = theme.words;
    final screen = MediaQuery.of(context);
    final step = _step;
    final spot = _spot?.inflate(widget.padding);
    final count = widget.steps.length;

    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 336),
      child: PopupPanel(
        radius: theme.radius * 1.2,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Read out again for every step.
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 40),
                          child: Text(
                            step.title,
                            style: theme.text(
                              size: 20,
                              lineHeight: 27,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (step.description case final description?)
                          Text(
                            description,
                            style: theme.text(color: colors.mutedForeground),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 14,
                    children: [
                      _Dots(index: _index, count: count),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [
                          if (_index > 0)
                            SquishButton(
                              variant: SquishButtonVariant.outline,
                              size: SquishButtonSize.small,
                              onPressed: () => _go(_index - 1),
                              child: Text(words.previous),
                            ),
                          SquishButton(
                            key: const ValueKey('next'),
                            size: SquishButtonSize.small,
                            autofocus: true,
                            onPressed: _next,
                            child: Text(_isLast ? words.gotIt : words.next),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: SquishTheme(
                data: theme.copyWith(depth: 0),
                child: SquishButton.icon(
                  variant: SquishButtonVariant.ghost,
                  size: SquishButtonSize.small,
                  onPressed: () => Navigator.pop(context, false),
                  icon: GlyphIcon(Glyph.close, color: colors.mutedForeground),
                  semanticLabel: words.skipTour,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.pop(context, false),
      },
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        role: SemanticsRole.dialog,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () {},
                child: FadeTransition(
                  opacity: widget.animation,
                  child: CustomPaint(
                    painter: _LightPainter(
                      trail: _light,
                      move: _progress,
                      spot: spot == null
                          ? null
                          : RRect.fromRectAndRadius(
                              spot,
                              Radius.circular(
                                (step.radius ?? theme.radius) + widget.padding,
                              ),
                            ),
                      ring: colors.primary.color,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: _CardLayout(
                  trail: _card,
                  move: _progress,
                  spot: spot,
                  safe:
                      (screen.padding +
                              screen.viewInsets +
                              const EdgeInsets.all(16))
                          .deflateRect(Offset.zero & screen.size),
                  above: step.side == SquishTourSide.above,
                ),
                child: PopupSpring(animation: widget.animation, child: card),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Remembers where something was, to move on from there.
class _Trail<T> {
  T? _from;
  T? _last;

  void leave() => _from = _last;

  T follow(T to, T Function(T from, T to) between) =>
      _last = _from == null ? to : between(_from as T, to);
}

/// The dark, with a hole in it.
class _LightPainter extends CustomPainter {
  _LightPainter({
    required this.trail,
    required this.move,
    required this.spot,
    required this.ring,
  }) : super(repaint: move);

  final _Trail<RRect> trail;
  final Animation<double> move;
  final RRect? spot;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final middle = RRect.fromRectAndRadius(
      Rect.fromCenter(center: all.center, width: 0, height: 0),
      Radius.zero,
    );
    final hole = trail.follow(
      spot ?? middle,
      (from, to) => RRect.lerp(from, to, move.value)!,
    );
    final dark = Paint()..color = const Color(0x99000000);
    if (hole.width < 1 || hole.height < 1) {
      canvas.drawRect(all, dark);
      return;
    }
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(all)
          ..addRRect(hole),
        dark,
      )
      ..drawRRect(
        hole.inflate(2),
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
  }

  @override
  bool shouldRepaint(_LightPainter old) => old.spot != spot || old.ring != ring;
}

class _CardLayout extends SingleChildLayoutDelegate {
  _CardLayout({
    required this.trail,
    required this.move,
    required this.spot,
    required this.safe,
    required this.above,
  }) : super(relayout: move);

  /// Between the light and the card.
  static const _gap = 14.0;

  final _Trail<Offset> trail;
  final Animation<double> move;
  final Rect? spot;
  final Rect safe;
  final bool above;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: safe.width, maxHeight: safe.height);

  Offset _place(Size card) {
    final spot = this.spot;
    if (spot == null) {
      return safe.center - Offset(card.width / 2, card.height / 2);
    }
    final over = spot.top - _gap - card.height;
    final under = spot.bottom + _gap;
    final fitsOver = over >= safe.top;
    final fitsUnder = under + card.height <= safe.bottom;
    final up = above ? fitsOver || !fitsUnder : !fitsUnder && fitsOver;
    return Offset(
      (spot.center.dx - card.width / 2).clamp(
        safe.left,
        math.max(safe.left, safe.right - card.width),
      ),
      // It may cover a part of something very high.
      (up ? over : under).clamp(
        safe.top,
        math.max(safe.top, safe.bottom - card.height),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) => trail.follow(
    _place(childSize),
    (from, to) => Offset.lerp(from, to, move.value)!,
  );

  @override
  bool shouldRelayout(_CardLayout old) =>
      old.spot != spot || old.safe != safe || old.above != above;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final text = '${index + 1} / $count';
    // So many dots say less than a number.
    if (count > 7) {
      return Text(
        text,
        style: theme.text(
          weight: FontWeight.w800,
          color: colors.mutedForeground,
        ),
      );
    }
    return Semantics(
      container: true,
      label: text,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Duration(milliseconds: still ? 0 : 300),
              width: i == index ? 24 : 10,
              height: 10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: i == index
                    ? colors.primary.color
                    : colors.secondary.color,
              ),
            ),
        ],
      ),
    );
  }
}

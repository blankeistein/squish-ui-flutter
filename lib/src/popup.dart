import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'curves.dart';
import 'glyph.dart';
import 'surface.dart';
import 'theme.dart';

/// Whether the screen is as narrow as a phone. Then lists and calendars come up
/// from the bottom.
bool isNarrow(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

/// Where a [PopupPanelRoute] shows its panel.
enum PopupPlace {
  /// In the middle.
  center,

  /// Just off the bottom. You can drag it away.
  bottom,

  /// Just off the side where lines start, as high as the screen. You can drag it
  /// away.
  start,

  /// Next to the control that opened it.
  anchor,
}

/// Shows a panel above everything else.
class PopupPanelRoute<T> extends PopupRoute<T> {
  /// Creates a route, with the themes that apply to [context].
  PopupPanelRoute({
    required BuildContext context,
    required NavigatorState navigator,
    required this.place,
    required this.builder,
    this.dismissible = true,
    this.alert = false,
    this.label,
    this.anchor,
    this.height = 0,
    this.fill = true,
  }) : _themes = InheritedTheme.capture(from: context, to: navigator.context),
       _direction = Directionality.of(context),
       _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false,
       _close = SquishTheme.of(context).words.close;

  /// Where the panel goes.
  final PopupPlace place;

  /// Builds what is on the panel.
  final WidgetBuilder builder;

  /// Whether a tap next to the panel closes it.
  final bool dismissible;

  /// Whether it needs an answer.
  final bool alert;

  /// What a screen reader calls it.
  final String? label;

  /// Where the control is, for [PopupPlace.anchor].
  final Rect Function()? anchor;

  /// About how high the panel is, for [PopupPlace.anchor].
  final double height;

  /// Whether it is at least as wide as the control, for [PopupPlace.anchor].
  final bool fill;

  final CapturedThemes _themes;
  final TextDirection _direction;
  final bool _still;
  final String _close;

  @override
  Color? get barrierColor =>
      place == PopupPlace.anchor ? null : const Color(0x80000000);

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => _close;

  Duration _time(int center, int bottom, int anchor) => Duration(
    milliseconds: _still
        ? 0
        : switch (place) {
            PopupPlace.center => center,
            PopupPlace.bottom || PopupPlace.start => bottom,
            PopupPlace.anchor => anchor,
          },
  );

  @override
  Duration get transitionDuration => _time(340, 420, 260);

  @override
  Duration get reverseTransitionDuration => _time(120, 240, 100);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final child = Builder(builder: builder);
    return _themes.wrap(
      Directionality(
        textDirection: _direction,
        child: Semantics(
          scopesRoute: true,
          namesRoute: label != null,
          explicitChildNodes: true,
          label: label,
          role: alert ? SemanticsRole.alertDialog : SemanticsRole.dialog,
          child: switch (place) {
            PopupPlace.center => _Center(animation: animation, child: child),
            PopupPlace.bottom => _Bottom(
              animation: animation,
              draggable: dismissible,
              child: child,
            ),
            PopupPlace.start => _Start(animation: animation, child: child),
            PopupPlace.anchor => _Anchored(
              animation: animation,
              anchor: anchor!(),
              height: height,
              fill: fill,
              child: child,
            ),
          },
        ),
      ),
    );
  }
}

/// The surface below everything that pops up.
class PopupPanel extends StatelessWidget {
  /// Creates it.
  const PopupPanel({super.key, required this.radius, required this.child});

  /// The roundness of the corners.
  final double radius;

  /// What is on it.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return SquishSurface(
      color: colors.card,
      borderColor: colors.border,
      edgeColor: colors.border,
      radius: radius,
      depth: theme.depth,
      child: Padding(
        // The outline.
        padding: const EdgeInsets.all(2),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(0, radius - 2)),
          child: DefaultTextStyle(style: theme.text(), child: child),
        ),
      ),
    );
  }
}

/// Springs open, but does not bounce on its way out.
class PopupSpring extends StatelessWidget {
  /// Creates it.
  const PopupSpring({
    super.key,
    required this.animation,
    this.alignment = Alignment.center,
    required this.child,
  });

  /// That of the route.
  final Animation<double> animation;

  /// The point that stays in place.
  final Alignment alignment;

  /// What springs.
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    // Clear long before it has settled.
    opacity: animation.drive(CurveTween(curve: const Interval(0, 0.4))),
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.scale(
        alignment: alignment,
        scale: animation.status == AnimationStatus.reverse
            ? 0.95 + 0.05 * animation.value
            : 0.85 + 0.15 * SquishCurves.release.transform(animation.value),
        child: child,
      ),
      child: child,
    ),
  );
}

class _Center extends StatelessWidget {
  const _Center({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    return Padding(
      // Stays above the keyboard.
      padding:
          screen.padding +
          screen.viewInsets +
          const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Center(
        child: PopupSpring(
          animation: animation,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: PopupPanel(
              radius: SquishTheme.of(context).radius * 1.5,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Bottom extends StatefulWidget {
  const _Bottom({
    required this.animation,
    required this.draggable,
    required this.child,
  });

  final Animation<double> animation;
  final bool draggable;
  final Widget child;

  @override
  State<_Bottom> createState() => _BottomState();
}

class _BottomState extends State<_Bottom> with SingleTickerProviderStateMixin {
  static const _bounce = Cubic(0.34, 1.2, 0.64, 1);

  /// How far it is dragged down.
  late final _drag = AnimationController.unbounded(vsync: this);
  late final _slide = CurvedAnimation(
    parent: widget.animation,
    curve: _bounce,
    reverseCurve: Curves.easeIn,
  );

  @override
  void dispose() {
    _slide.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _onEnd(double speed) {
    if (_drag.value == 0) return;
    if (speed > 600 || (_drag.value > 100 && speed > -100)) {
      Navigator.pop(context);
    } else {
      unawaited(
        _drag.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: _bounce,
        ),
      );
    }
  }

  /// Something that is scrolled to its top drags the sheet along.
  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical ||
        !widget.draggable) {
      return false;
    }
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll < 0) {
      _drag.value -= notification.overscroll;
    } else if (notification is ScrollEndNotification) {
      _onEnd(notification.dragDetails?.primaryVelocity ?? 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final screen = MediaQuery.of(context);
    final bottom =
        math.max(12.0, screen.padding.bottom) + screen.viewInsets.bottom;

    final panel = PopupPanel(
      radius: theme.radius * 1.5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.draggable)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 48,
                  height: 6,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: theme.colors.border,
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 16),
          Flexible(
            child: NotificationListener(
              onNotification: _onScroll,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  overscroll: false,
                  physics: const ClampingScrollPhysics(),
                ),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SlideTransition(
        position: _slide.drive(
          Tween(begin: const Offset(0, 1.1), end: Offset.zero),
        ),
        child: AnimatedBuilder(
          animation: _drag,
          builder: (context, child) => Transform.translate(
            // Pulls back when you drag it up.
            offset: Offset(
              0,
              _drag.value > 0 ? _drag.value : -math.sqrt(-_drag.value),
            ),
            child: child,
          ),
          child: GestureDetector(
            excludeFromSemantics: true,
            onVerticalDragUpdate: widget.draggable
                ? (details) => _drag.value += details.primaryDelta!
                : null,
            onVerticalDragEnd: (details) =>
                _onEnd(details.primaryVelocity ?? 0),
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 512,
                  maxHeight: math.max(
                    200,
                    screen.size.height - screen.padding.top - bottom - 40,
                  ),
                ),
                child: panel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Start extends StatefulWidget {
  const _Start({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> with SingleTickerProviderStateMixin {
  /// How far it is dragged to the side.
  late final AnimationController _drag;
  late final CurvedAnimation _slide;

  @override
  void initState() {
    super.initState();
    _drag = AnimationController.unbounded(vsync: this);
    _slide = CurvedAnimation(
      parent: widget.animation,
      curve: _BottomState._bounce,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _slide.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _onEnd(double speed) {
    if (speed > 500 || (_drag.value > 90 && speed > -100)) {
      Navigator.pop(context);
    } else {
      unawaited(
        _drag.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: _BottomState._bounce,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final direction = Directionality.of(context);
    // Towards the side is always more than 0.
    final away = direction == TextDirection.ltr ? -1.0 : 1.0;
    final padding = EdgeInsets.only(
      left: math.max(12, screen.padding.left),
      right: math.max(12, screen.padding.right),
      top: math.max(12, screen.padding.top),
      bottom: math.max(12, screen.padding.bottom) + screen.viewInsets.bottom,
    );

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SlideTransition(
        position: _slide.drive(
          Tween(begin: const Offset(-1.1, 0), end: Offset.zero),
        ),
        textDirection: direction,
        child: AnimatedBuilder(
          animation: _drag,
          builder: (context, child) => Transform.translate(
            offset: Offset(away * math.max(0, _drag.value), 0),
            child: child,
          ),
          child: GestureDetector(
            excludeFromSemantics: true,
            onHorizontalDragUpdate: (details) =>
                _drag.value += details.primaryDelta! * away,
            onHorizontalDragEnd: (details) =>
                _onEnd((details.primaryVelocity ?? 0) * away),
            child: Padding(
              padding: padding,
              child: PopupPanel(
                radius: SquishTheme.of(context).radius * 1.5,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens below the control, or above it when there is more room there.
class _Anchored extends StatelessWidget {
  const _Anchored({
    required this.animation,
    required this.anchor,
    required this.height,
    required this.fill,
    required this.child,
  });

  final Animation<double> animation;
  final Rect anchor;
  final double height;
  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final safe = (screen.padding + screen.viewInsets + const EdgeInsets.all(8))
        .deflateRect(Offset.zero & screen.size);
    final below = safe.bottom - anchor.bottom;
    final above = anchor.top - safe.top;
    final down = below >= height + 24 || below >= above;

    return CustomSingleChildLayout(
      delegate: _AnchorLayout(
        anchor,
        safe,
        down: down,
        ltr: Directionality.of(context) == TextDirection.ltr,
      ),
      child: PopupSpring(
        animation: animation,
        alignment: down ? Alignment.topCenter : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: fill ? math.min(anchor.width, safe.width) : 0,
          ),
          child: IntrinsicWidth(
            child: PopupPanel(
              radius: SquishTheme.of(context).radius * 0.8 + 6,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnchorLayout extends SingleChildLayoutDelegate {
  const _AnchorLayout(
    this.anchor,
    this.safe, {
    required this.down,
    required this.ltr,
  });

  static const _gap = 8.0;

  final Rect anchor;
  final Rect safe;
  final bool down;
  final bool ltr;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: safe.width,
        maxHeight: math.max(
          100,
          (down ? safe.bottom - anchor.bottom : anchor.top - safe.top) - _gap,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final width = childSize.width;
    final left = anchor.left;
    final right = anchor.right - width;
    // Lines up with the start of the control, or with its end when there is no
    // room for that.
    final x = ltr
        ? (left + width <= safe.right ? left : right)
        : (right >= safe.left ? right : left);
    return Offset(
      x.clamp(safe.left, math.max(safe.left, safe.right - width)),
      down ? anchor.bottom + _gap : anchor.top - _gap - childSize.height,
    );
  }

  @override
  bool shouldRelayout(_AnchorLayout old) =>
      old.anchor != anchor ||
      old.safe != safe ||
      old.down != down ||
      old.ltr != ltr;
}

/// What is on a dialog or a sheet. Only [actions] stay in place when the rest
/// has to scroll.
class PopupContents extends StatelessWidget {
  /// Creates the contents. Every part is optional.
  const PopupContents({
    super.key,
    this.icon,
    this.title,
    this.description,
    this.child,
    this.actions = const [],
    this.closeButton = false,
    this.padding = const EdgeInsets.all(24),
  });

  /// In a circle above the title.
  final Widget? icon;

  /// What it is about.
  final String? title;

  /// More about it, below the [title].
  final String? description;

  /// Below the texts.
  final Widget? child;

  /// Buttons, with the most important one last.
  final List<Widget> actions;

  /// Whether there is a cross in the corner.
  final bool closeButton;

  /// Around everything.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;

    final header = icon == null && title == null && description == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (icon case final icon?)
                Container(
                  width: 64,
                  height: 64,
                  margin: const EdgeInsets.only(bottom: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.secondary.color,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: colors.secondary.foreground,
                      size: 32,
                    ),
                    child: icon,
                  ),
                ),
              if (title case final title?)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: closeButton && icon == null ? 36 : 0,
                  ),
                  child: Semantics(
                    header: true,
                    namesRoute: true,
                    child: Text(
                      title,
                      style: theme.text(
                        size: 24,
                        lineHeight: 30,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              if (description case final description?)
                Text(
                  description,
                  style: theme.text(color: colors.mutedForeground),
                ),
            ],
          );

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: actions.isEmpty ? padding : padding.copyWith(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: [?header, ?child],
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: padding.copyWith(top: 0, bottom: 20),
            child: isNarrow(context)
                // The most important one on top, where you see it first.
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: actions.reversed.toList(),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 12,
                    children: [
                      for (final action in actions) Flexible(child: action),
                    ],
                  ),
          ),
      ],
    );
    if (!closeButton) return body;

    return Stack(
      children: [
        body,
        PositionedDirectional(
          top: 12,
          end: 12,
          child: SquishTheme(
            data: theme.copyWith(depth: 0),
            child: SquishButton.icon(
              variant: SquishButtonVariant.ghost,
              size: SquishButtonSize.small,
              onPressed: () => Navigator.maybePop(context),
              icon: GlyphIcon(Glyph.close, color: colors.mutedForeground),
              semanticLabel: theme.words.close,
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'theme.dart';

/// Names something when a mouse rests on it, when it has the keyboard focus, or
/// when a finger holds it. Useful for a button with only an icon.
///
/// ```dart
/// SquishTooltip(
///   message: 'Save for later',
///   child: SquishButton.icon(
///     onPressed: save,
///     icon: const Icon(Icons.bookmark_rounded),
///     semanticLabel: 'Save for later',
///   ),
/// )
/// ```
class SquishTooltip extends StatefulWidget {
  /// Creates a tooltip on [child].
  const SquishTooltip({
    super.key,
    required this.message,
    this.delay = const Duration(milliseconds: 200),
    this.beside = false,
    this.enabled = true,
    required this.child,
  });

  /// A few words.
  final String message;

  /// How long a mouse rests on it before the tooltip appears.
  final Duration delay;

  /// Whether it goes next to [child] instead of above it, for icons in a column.
  final bool beside;

  /// Whether it appears at all.
  final bool enabled;

  /// What it is about.
  final Widget child;

  @override
  State<SquishTooltip> createState() => _SquishTooltipState();
}

class _SquishTooltipState extends State<SquishTooltip>
    with SingleTickerProviderStateMixin {
  final _overlay = OverlayPortalController();
  late final AnimationController _motion;
  Timer? _timer;

  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _motion =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
          reverseDuration: const Duration(milliseconds: 100),
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed) _overlay.hide();
        });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  void _show() {
    _timer?.cancel();
    if (!mounted || !widget.enabled) return;
    _overlay.show();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _motion.value = 1;
    } else {
      unawaited(_motion.forward());
    }
  }

  void _hide() {
    _timer?.cancel();
    if (!_overlay.isShowing) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _motion.value = 0;
      _overlay.hide();
    } else {
      unawaited(_motion.reverse());
    }
  }

  void _after(Duration time, VoidCallback then) {
    _timer?.cancel();
    _timer = Timer(time, then);
  }

  void _onFocus(bool focused) {
    final keyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (focused && keyboard && !_hovered) {
      _show();
    } else if (!focused && !_hovered) {
      _hide();
    }
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _overlay,
    overlayChildBuilder: _bubble,
    child: Semantics(
      tooltip: widget.enabled ? widget.message : null,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: _onFocus,
        child: MouseRegion(
          onEnter: (event) {
            if (event.kind == PointerDeviceKind.touch) return;
            _hovered = true;
            _after(widget.delay, _show);
          },
          onExit: (_) {
            _hovered = false;
            _hide();
          },
          child: Listener(
            // It would be in the way of what the button does.
            onPointerDown: (_) => _hide(),
            child: GestureDetector(
              excludeFromSemantics: true,
              onLongPress: () {
                if (SquishTheme.of(context).haptics) {
                  unawaited(HapticFeedback.selectionClick());
                }
                _show();
              },
              onLongPressEnd: (_) =>
                  _after(const Duration(milliseconds: 1500), _hide),
              child: widget.child,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _bubble(BuildContext overlay) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final box = context.findRenderObject()! as RenderBox;
    final screen = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final target = box.localToGlobal(Offset.zero, ancestor: screen) & box.size;
    final safe = (MediaQuery.paddingOf(context) + const EdgeInsets.all(8))
        .deflateRect(Offset.zero & screen.size);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final side = widget.beside
        ? ltr
              ? AxisDirection.right
              : AxisDirection.left
        : target.top - safe.top > 72
        ? AxisDirection.up
        : AxisDirection.down;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomSingleChildLayout(
          delegate: _NextTo(target, safe, side),
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, child) => Opacity(
              opacity: math.min(1, _motion.value * 3),
              child: Transform.scale(
                scale: _motion.status == AnimationStatus.reverse
                    ? 0.9 + 0.1 * _motion.value
                    : 0.75 +
                          0.25 * SquishCurves.release.transform(_motion.value),
                alignment: switch (side) {
                  AxisDirection.up => Alignment.bottomCenter,
                  AxisDirection.down => Alignment.topCenter,
                  AxisDirection.right => Alignment.centerLeft,
                  AxisDirection.left => Alignment.centerRight,
                },
                child: child,
              ),
            ),
            child: CustomPaint(
              painter: _BubblePainter(
                target: target,
                safe: safe,
                side: side,
                color: colors.foreground,
                radius: theme.radius * 0.65,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: theme.text(
                    size: 14,
                    lineHeight: 20,
                    weight: FontWeight.w700,
                    color: colors.background,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NextTo extends SingleChildLayoutDelegate {
  const _NextTo(this.target, this.safe, this.side);

  final Rect target;
  final Rect safe;
  final AxisDirection side;

  static const _gap = 10.0;

  static double _left(Rect target, Rect safe, double width) =>
      (target.center.dx - width / 2).clamp(
        safe.left,
        math.max(safe.left, safe.right - width),
      );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: math.min(320, safe.width));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = _left(target, safe, childSize.width);
    final y = target.center.dy - childSize.height / 2;
    return switch (side) {
      AxisDirection.up => Offset(x, target.top - _gap - childSize.height),
      AxisDirection.down => Offset(x, target.bottom + _gap),
      AxisDirection.right => Offset(target.right + _gap, y),
      AxisDirection.left => Offset(target.left - _gap - childSize.width, y),
    };
  }

  @override
  bool shouldRelayout(_NextTo old) =>
      old.target != target || old.safe != safe || old.side != side;
}

/// A dark label with a small arrow that points at its target.
class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.target,
    required this.safe,
    required this.side,
    required this.color,
    required this.radius,
  });

  final Rect target;
  final Rect safe;
  final AxisDirection side;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      paint,
    );
    final x = (target.center.dx - _NextTo._left(target, safe, size.width))
        .clamp(16.0, math.max(16.0, size.width - 16))
        .toDouble();
    final arrow = switch (side) {
      AxisDirection.up => Offset(x, size.height - 2),
      AxisDirection.down => Offset(x, 2),
      AxisDirection.right => Offset(2, size.height / 2),
      AxisDirection.left => Offset(size.width - 2, size.height / 2),
    };
    canvas
      ..translate(arrow.dx, arrow.dy)
      ..rotate(math.pi / 4)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: Offset.zero, radius: 6),
          const Radius.circular(3),
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.target != target ||
      old.safe != safe ||
      old.side != side ||
      old.color != color ||
      old.radius != radius;
}

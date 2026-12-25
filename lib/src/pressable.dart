import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'surface.dart';
import 'theme.dart';

/// A raised surface that drops the moment a finger lands on it, and springs back.
///
/// [SquishButton] and [SquishCard] are made of it. Use it for controls of your
/// own:
///
/// ```dart
/// SquishPressable(
///   onPressed: play,
///   color: Colors.teal,
///   edgeColor: Colors.teal.shade800,
///   semanticLabel: 'Play',
///   child: const Padding(padding: EdgeInsets.all(24), child: Text('▶')),
/// )
/// ```
class SquishPressable extends StatefulWidget {
  /// Creates a surface that can be pressed. It is disabled without [onPressed].
  const SquishPressable({
    super.key,
    required this.onPressed,
    required this.color,
    required this.edgeColor,
    this.hoverColor,
    this.pressedColor,
    this.borderColor,
    this.radius,
    this.depth,
    this.touchPadding = EdgeInsets.zero,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// Called when it is tapped, or pressed with the keyboard.
  final VoidCallback? onPressed;

  /// The face.
  final Color color;

  /// The side below the face.
  final Color edgeColor;

  /// The face while a mouse is over it.
  final Color? hoverColor;

  /// The face while it is pressed. Useful when [depth] is 0.
  final Color? pressedColor;

  /// An outline on the face.
  final Color? borderColor;

  /// The roundness of the corners. Taken from the theme by default.
  final double? radius;

  /// The height of the edge. Taken from the theme by default.
  final double? depth;

  /// Space around it that also reacts to touch, for small controls.
  final EdgeInsets touchPadding;

  /// What a screen reader says, when the text inside is not enough.
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// What is on the face.
  final Widget child;

  @override
  State<SquishPressable> createState() => _SquishPressableState();
}

class _SquishPressableState extends State<SquishPressable>
    with SingleTickerProviderStateMixin {
  /// A quick tap still shows the full press for this long.
  static const _shortest = Duration(milliseconds: 90);

  /// Fingers that are already on a pressable. Without this, pressing a button
  /// inside a pressable card would press the card as well.
  static final _taken = <int>{};

  // Runs from fully down (0) to at rest (1).
  late final _release = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    value: 1,
  );
  late final _press = _release.drive(
    Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: SquishCurves.release)),
  );

  int? _pointer;
  Offset _start = Offset.zero;
  bool _down = false;
  bool _hovered = false;
  bool _focused = false;
  bool _held = false;

  /// Runs while the press is still too short to let go.
  Timer? _timer;

  bool get _enabled => widget.onPressed != null;

  @override
  void didUpdateWidget(SquishPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _down) {
      _letGo();
      _timer?.cancel();
      _spring();
    }
  }

  @override
  void dispose() {
    _letGo();
    _timer?.cancel();
    _release.dispose();
    super.dispose();
  }

  void _drop() {
    _held = true;
    _timer?.cancel();
    _timer = Timer(_shortest, () {
      if (!_held) _up();
    });
    _release.value = 0;
    setState(() => _down = true);
  }

  void _lift() {
    _held = false;
    if (!_timer!.isActive) _up();
  }

  void _up() => setState(_spring);

  void _spring() {
    _down = false;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _release.value = 1;
    } else {
      unawaited(_release.forward(from: 0));
    }
  }

  void _letGo() {
    _taken.remove(_pointer);
    _pointer = null;
  }

  // Raw pointer events, because gestures wait to see if you want to scroll. That
  // wait is what makes other buttons feel slow.
  void _onDown(PointerDownEvent event) {
    if (!_enabled || _pointer != null) return;
    if (event.buttons & kPrimaryButton == 0 || !_taken.add(event.pointer)) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
    _drop();
  }

  void _onMove(PointerMoveEvent event) {
    // From here on it is a scroll, or a change of mind. The tap ends as well.
    if (event.pointer == _pointer &&
        (event.position - _start).distance > kTouchSlop) {
      _onEnd(event);
    }
  }

  void _onEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _letGo();
    _lift();
  }

  void _tap() {
    if (SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.lightImpact());
    }
    widget.onPressed?.call();
  }

  void _activate() {
    if (!_enabled) return;
    _drop();
    _lift();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final depth = widget.depth ?? theme.depth;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final color = _down && widget.pressedColor != null
        ? widget.pressedColor!
        : _hovered && _enabled
        ? widget.hoverColor ?? widget.color
        : widget.color;

    Widget result = SquishSurface(
      color: color,
      edgeColor: widget.edgeColor,
      borderColor: widget.borderColor,
      radius: widget.radius ?? theme.radius,
      depth: depth,
      press: _press,
      squash: depth > 0 && !still,
      focusColor: _focused ? theme.colors.ring : null,
      child: widget.child,
    );
    if (!_enabled) result = Opacity(opacity: 0.5, child: result);

    return Semantics(
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _enabled ? _activate : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: Listener(
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onEnd,
          onPointerCancel: _onEnd,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _enabled ? _tap : null,
            child: Padding(padding: widget.touchPadding, child: result),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(FlagProperty('down', value: _down, ifTrue: 'pressed'));
  }
}

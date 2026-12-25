import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'theme.dart';

/// The movement of something that drops at once and springs back.
class PressMotion {
  /// Starts at [rest], which is how far down it is when nobody touches it.
  PressMotion(TickerProvider vsync, {double rest = 0})
    : _release = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 340),
        value: 1,
      ),
      _press = Tween(begin: rest, end: rest);

  // Runs from the last sudden change (0) to at rest (1).
  final AnimationController _release;
  final Tween<double> _press;
  final Tween<double> _squash = Tween(begin: 0, end: 0);

  /// How far down it is: 0 is up and 1 is fully down.
  late final Animation<double> press = _spring(_press);

  /// How much it is squashed. Only while it is held, not while it is latched.
  late final Animation<double> squash = _spring(_squash);

  Animation<double> _spring(Tween<double> tween) =>
      _release.drive(tween.chain(CurveTween(curve: SquishCurves.release)));

  /// Goes down right now.
  void drop() {
    _press.begin = 1;
    _squash.begin = 1;
    _release.value = 0;
  }

  /// Springs from where it is to [rest], or jumps there when [still].
  void settle(double rest, {required bool still}) {
    _press
      ..begin = press.value
      ..end = rest;
    _squash.begin = squash.value;
    if (still) {
      _release.value = 1;
    } else {
      unawaited(_release.forward(from: 0));
    }
  }

  /// Stops it for good.
  void dispose() => _release.dispose();
}

/// What a [PressDetector] tells its builder.
typedef PressState = ({
  Animation<double> press,
  Animation<double> squash,
  bool down,
  bool hovered,
  bool focused,
});

/// Finds presses by touch, mouse, keyboard and screen reader. How they look is
/// up to [builder].
class PressDetector extends StatefulWidget {
  /// Creates a detector. It is disabled without [onPressed].
  const PressDetector({
    super.key,
    required this.onPressed,
    this.latched = false,
    this.padding = EdgeInsets.zero,
    this.motion,
    this.focusNode,
    this.autofocus = false,
    this.button = false,
    this.semanticLabel,
    this.semanticValue,
    this.checked,
    this.mixed,
    this.toggled,
    this.selected,
    this.expanded,
    this.exclusive,
    this.role,
    required this.builder,
  });

  /// Called when it is tapped, or pressed with the keyboard.
  final VoidCallback? onPressed;

  /// Whether it stays halfway down, like a key that is locked in.
  final bool latched;

  /// Space around it that also reacts to touch.
  final EdgeInsetsGeometry padding;

  /// Moves something larger than the part that you can press. Whoever made it
  /// also has to dispose of it.
  final PressMotion? motion;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// Whether a screen reader calls it a button.
  final bool button;

  /// What a screen reader says, together with the text inside.
  final String? semanticLabel;

  /// The value that a screen reader says.
  final String? semanticValue;

  /// The state of a checkbox or radio button.
  final bool? checked;

  /// Whether a checkbox is partly checked.
  final bool? mixed;

  /// The state of a switch.
  final bool? toggled;

  /// Whether it is the chosen one of a list.
  final bool? selected;

  /// Whether what it opens is open.
  final bool? expanded;

  /// Whether only one of its group can be chosen.
  final bool? exclusive;

  /// What it is, when none of the above says so.
  final SemanticsRole? role;

  /// Builds what you see.
  final Widget Function(BuildContext context, PressState state) builder;

  @override
  State<PressDetector> createState() => _PressDetectorState();
}

class _PressDetectorState extends State<PressDetector>
    with SingleTickerProviderStateMixin {
  /// A quick tap still shows the full press for this long.
  static const _shortest = Duration(milliseconds: 90);

  /// Fingers that are already on something. Without this, pressing a button
  /// inside a pressable card would press the card as well.
  static final _taken = <int>{};

  late final _motion = widget.motion ?? PressMotion(this, rest: _rest);

  int? _pointer;
  Offset _start = Offset.zero;
  bool _down = false;
  bool _hovered = false;
  bool _focused = false;
  bool _held = false;

  /// Runs while the press is still too short to let go.
  Timer? _timer;

  bool get _enabled => widget.onPressed != null;
  double get _rest => widget.latched ? 0.5 : 0;

  @override
  void didUpdateWidget(PressDetector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _down) {
      _letGo();
      _timer?.cancel();
      _settle();
    } else if (widget.latched != oldWidget.latched && !_down) {
      _settle();
    }
  }

  @override
  void dispose() {
    _letGo();
    _timer?.cancel();
    if (widget.motion == null) _motion.dispose();
    super.dispose();
  }

  void _drop() {
    _held = true;
    _timer?.cancel();
    _timer = Timer(_shortest, () {
      if (!_held) _up();
    });
    _motion.drop();
    setState(() => _down = true);
  }

  void _lift() {
    _held = false;
    if (!_timer!.isActive) _up();
  }

  void _up() => setState(_settle);

  void _settle() {
    _down = false;
    _motion.settle(
      _rest,
      still: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
    );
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
    Widget child = widget.builder(context, (
      press: _motion.press,
      squash: _motion.squash,
      down: _down,
      hovered: _hovered && _enabled,
      focused: _focused,
    ));
    if (!_enabled) child = Opacity(opacity: 0.5, child: child);

    return Semantics(
      container: true,
      enabled: _enabled,
      button: widget.button ? true : null,
      label: widget.semanticLabel,
      value: widget.semanticValue,
      checked: widget.checked,
      mixed: widget.mixed,
      toggled: widget.toggled,
      selected: widget.selected,
      expanded: widget.expanded,
      inMutuallyExclusiveGroup: widget.exclusive,
      role: widget.role,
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
            child: Padding(padding: widget.padding, child: child),
          ),
        ),
      ),
    );
  }
}

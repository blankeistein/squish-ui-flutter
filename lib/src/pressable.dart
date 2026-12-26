import 'package:flutter/widgets.dart';

import 'joined.dart';
import 'press.dart';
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
class SquishPressable extends StatelessWidget {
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
    this.latched = false,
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

  /// The roundness of the corners. Taken from the theme by default. An oval with
  /// [double.infinity].
  final double? radius;

  /// The height of the edge. Taken from the theme by default.
  final double? depth;

  /// Whether it stays halfway down, for something that is on or chosen.
  final bool latched;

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
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final depth = this.depth ?? theme.depth;
    final corners = Joined.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return PressDetector(
      onPressed: onPressed,
      latched: latched,
      padding: touchPadding,
      semanticLabel: semanticLabel,
      button: true,
      focusNode: focusNode,
      autofocus: autofocus,
      builder: (context, state) => SquishSurface(
        color: state.down
            ? pressedColor ?? (state.hovered ? hoverColor : null) ?? color
            : (state.hovered ? hoverColor : null) ?? color,
        edgeColor: edgeColor,
        borderColor: borderColor,
        radius: radius ?? theme.radius,
        corners: corners,
        depth: depth,
        press: state.press,
        squash: depth > 0 && !still && corners == null ? state.squash : null,
        focusColor: state.focused ? theme.colors.ring : null,
        child: child,
      ),
    );
  }
}

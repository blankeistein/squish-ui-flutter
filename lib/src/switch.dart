import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'groove.dart';
import 'press.dart';
import 'theme.dart';

/// Turns something on or off right away. Tap it or slide it.
///
/// ```dart
/// SquishSwitch(
///   value: reminders,
///   onChanged: (value) => setState(() => reminders = value),
///   label: 'Reminders',
///   description: 'Every evening at 19:00',
/// )
/// ```
class SquishSwitch extends StatefulWidget {
  /// Creates a switch. It is disabled when [onChanged] is null.
  const SquishSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether it is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool>? onChanged;

  /// Before the switch, which then goes to the end of the row. A tap on it works
  /// too.
  final String? label;

  /// Small text below the [label].
  final String? description;

  /// What a screen reader says, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  State<SquishSwitch> createState() => _SquishSwitchState();
}

class _SquishSwitchState extends State<SquishSwitch> {
  double _slid = 0;

  void _slide(DragUpdateDetails details) {
    final ltr = Directionality.of(context) == TextDirection.ltr;
    _slid += ltr ? details.delta.dx : -details.delta.dx;
    if (_slid.abs() < 8) return;
    final on = _slid > 0;
    _slid = 0;
    if (on != widget.value) widget.onChanged!(on);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final time = Duration(milliseconds: still ? 0 : 300);
    final on = widget.value;
    final label = widget.label;

    return PressDetector(
      onPressed: widget.onChanged == null ? null : () => widget.onChanged!(!on),
      toggled: on,
      semanticLabel: widget.semanticLabel,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      padding: EdgeInsets.symmetric(vertical: touchFirst ? 8 : 0),
      builder: (context, state) {
        final track = TweenAnimationBuilder(
          tween: Tween<double>(end: on ? 1 : 0),
          duration: Duration(milliseconds: still ? 0 : 150),
          builder: (context, t, child) => CustomPaint(
            painter: GroovePainter(
              color: Color.lerp(colors.off, colors.primary.color, t)!,
              shade: Color.lerp(
                Color.alphaBlend(const Color(0x29000000), colors.off),
                colors.primary.edge,
                t,
              )!,
              borderColor: Color.lerp(colors.off, colors.primary.color, t),
              radius: 16,
              ringColor: state.focused ? colors.ring : null,
            ),
            child: child,
          ),
          child: SizedBox(
            width: 56,
            height: 32,
            child: Stack(
              children: [
                // The thumb is a small keycap. It stretches towards the middle
                // while it is held.
                AnimatedPositionedDirectional(
                  duration: time,
                  curve: SquishCurves.squish,
                  start: on ? (state.down ? 20 : 28) : 4,
                  width: state.down ? 32 : 24,
                  top: 4,
                  height: 24,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: StadiumBorder(),
                      color: Color(0xffb9bfc9),
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 3),
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: StadiumBorder(),
                          color: Color(0xffffffff),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return GestureDetector(
          excludeFromSemantics: true,
          onHorizontalDragStart: widget.onChanged == null
              ? null
              : (_) => _slid = 0,
          onHorizontalDragUpdate: widget.onChanged == null ? null : _slide,
          child: label == null
              ? track
              : Row(
                  crossAxisAlignment: widget.description == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(
                      child: ControlText(
                        label,
                        description: widget.description,
                      ),
                    ),
                    track,
                  ],
                ),
        );
      },
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'glyph.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// A small keycap with a tick. It stays halfway down while it is on.
///
/// ```dart
/// SquishCheckbox(
///   value: agreed,
///   onChanged: (value) => setState(() => agreed = value),
///   label: 'I agree to the terms',
/// )
/// ```
class SquishCheckbox extends StatelessWidget {
  /// Creates a checkbox. It is disabled when [onChanged] is null.
  const SquishCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.error,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether it is on, or null for partly, such as when only some things in a
  /// list are on.
  final bool? value;

  /// Called with the new value.
  final ValueChanged<bool>? onChanged;

  /// Next to the box. A tap on it works too.
  final String? label;

  /// Small text below the [label].
  final String? description;

  /// What is wrong. Makes the box red.
  final String? error;

  /// What a screen reader says, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  static const _box = 28.0;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final on = value != false;
    final depth = theme.smallDepth;
    final invalid = error != null;
    double extra(double size) => touchFirst ? math.max(0, (48 - size) / 2) : 0;

    return FieldFrame(
      error: error,
      child: PressDetector(
        onPressed: onChanged == null
            ? null
            : () => onChanged!(!(value ?? false)),
        latched: on,
        checked: value ?? false,
        mixed: value == null ? true : null,
        semanticLabel: semanticLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        padding: EdgeInsets.symmetric(
          vertical: extra(_box + depth),
          horizontal: label == null ? extra(_box) : 0,
        ),
        builder: (context, state) {
          final box = SquishSurface(
            color: on ? colors.primary.color : colors.card,
            borderColor: invalid
                ? colors.destructive.color
                : on
                ? colors.primary.color
                : colors.input,
            edgeColor: invalid
                ? colors.destructive.edge
                : on
                ? colors.primary.edge
                : colors.input,
            radius: math.min(theme.radius * 0.5, 10),
            depth: depth,
            press: state.press,
            squash: still ? null : state.squash,
            focusColor: state.focused ? colors.ring : null,
            child: SizedBox.square(
              dimension: _box,
              child: Center(
                child: AnimatedScale(
                  scale: on ? 1 : 0,
                  curve: SquishCurves.release,
                  duration: Duration(
                    milliseconds: still
                        ? 0
                        : on
                        ? 300
                        : 75,
                  ),
                  child: GlyphIcon(
                    value == null ? Glyph.minus : Glyph.check,
                    size: 18,
                    stroke: 3.75,
                    color: colors.primary.foreground,
                  ),
                ),
              ),
            ),
          );
          if (label == null) return box;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              box,
              Flexible(child: ControlText(label!, description: description)),
            ],
          );
        },
      ),
    );
  }
}

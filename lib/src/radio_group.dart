import 'package:flutter/widgets.dart';

import 'choice_list.dart';
import 'curves.dart';
import 'field.dart';
import 'option.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// Round keys to choose one of. [SquishRadioCards] does the same with big cards.
///
/// ```dart
/// SquishRadioGroup(
///   label: 'How often?',
///   value: often,
///   onChanged: (value) => setState(() => often = value),
///   options: const [
///     SquishOption(value: 1, label: 'Every day'),
///     SquishOption(value: 7, label: 'Every week'),
///   ],
/// )
/// ```
class SquishRadioGroup<T> extends StatelessWidget {
  /// Creates the keys. They are disabled when [onChanged] is null.
  const SquishRadioGroup({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    this.label,
    this.helper,
    this.error,
    this.semanticLabel,
  });

  /// The chosen one, or null for none.
  final T? value;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// What there is to choose from. The [SquishOption.leading] is not shown.
  final List<SquishOption<T>> options;

  /// Above the keys.
  final String? label;

  /// Below the keys.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the keys red.
  final String? error;

  /// What a screen reader calls the group, when there is no [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ChoiceList(
    value: value,
    onChanged: onChanged,
    options: options,
    label: label,
    helper: helper,
    error: error,
    semanticLabel: semanticLabel,
    spacing: touchFirst ? 0 : 6,
    builder: _row,
  );

  Widget _row(
    BuildContext context,
    SquishOption<T> option,
    PressState state,
    bool chosen,
  ) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final line = error != null
        ? colors.destructive.color
        : chosen
        ? colors.primary.color
        : colors.input;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: touchFirst ? 8 : 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SquishSurface(
            color: chosen
                ? colors.primary.color
                : state.hovered
                ? colors.muted
                : colors.card,
            borderColor: line,
            edgeColor: error != null
                ? colors.destructive.edge
                : chosen
                ? colors.primary.edge
                : line,
            radius: double.infinity,
            depth: theme.smallDepth,
            press: state.press,
            squash: still ? null : state.squash,
            focusColor: state.focused ? colors.ring : null,
            child: SizedBox.square(
              dimension: 28,
              child: Center(
                child: AnimatedScale(
                  scale: chosen ? 1 : 0,
                  curve: chosen ? SquishCurves.release : Curves.easeOut,
                  duration: Duration(
                    milliseconds: still
                        ? 0
                        : chosen
                        ? 300
                        : 75,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.primary.foreground,
                    ),
                    child: const SizedBox.square(dimension: 12),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ControlText(option.label, description: option.description),
          ),
        ],
      ),
    );
  }
}

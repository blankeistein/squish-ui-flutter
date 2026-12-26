import 'package:flutter/widgets.dart';

import 'choice_list.dart';
import 'option.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// Big cards to choose one of. The chosen card stays halfway down.
///
/// ```dart
/// SquishRadioCards(
///   value: plan,
///   onChanged: (value) => setState(() => plan = value),
///   options: const [
///     SquishOption(value: 'solo', label: 'Solo', description: 'Just you'),
///     SquishOption(value: 'team', label: 'Team', description: 'Up to ten'),
///   ],
/// )
/// ```
class SquishRadioCards<T> extends StatelessWidget {
  /// Creates the cards. They are disabled when [onChanged] is null.
  const SquishRadioCards({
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

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// Above the cards.
  final String? label;

  /// Below the cards.
  final String? helper;

  /// What is wrong. Shown instead of [helper].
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
    spacing: 12,
    builder: _card,
  );

  Widget _card(
    BuildContext context,
    SquishOption<T> option,
    PressState state,
    bool chosen,
  ) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final line = chosen ? colors.primary.color : colors.input;

    return SquishSurface(
      color: state.hovered ? colors.muted : colors.card,
      borderColor: line,
      edgeColor: chosen ? colors.primary.edge : line,
      radius: theme.radius,
      depth: theme.depth,
      press: state.press,
      squash: still ? null : state.squash,
      focusColor: state.focused ? colors.ring : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            spacing: 12,
            children: [
              if (option.leading case final leading?)
                IconTheme.merge(
                  data: IconThemeData(color: colors.primary.color, size: 26),
                  child: leading,
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      option.label,
                      style: theme.text(
                        lineHeight: 22,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (option.description case final description?)
                      Text(
                        description,
                        style: theme.text(
                          size: 14,
                          lineHeight: 20,
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: chosen ? colors.primary.color : colors.background,
                  border: Border.all(
                    width: 2,
                    color: chosen ? colors.primary.color : colors.input,
                  ),
                ),
                child: chosen
                    ? SizedBox.square(
                        dimension: 10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.primary.foreground,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

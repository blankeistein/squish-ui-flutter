import 'package:flutter/widgets.dart';

import 'choice_card.dart';
import 'choice_list.dart';
import 'option.dart';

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
    builder: (context, option, state, chosen) => ChoiceCard(
      option,
      state: state,
      chosen: chosen,
      invalid: error != null && (chosen || value == null),
    ),
  );
}

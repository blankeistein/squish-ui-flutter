import 'package:flutter/widgets.dart';

import 'option.dart';
import 'option_list.dart';
import 'option_row.dart';
import 'picker.dart';
import 'press.dart';

/// Chooses one of a list. The list comes up from the bottom on a phone, and
/// opens below the button on a larger screen.
///
/// ```dart
/// SquishSelect(
///   label: 'Language',
///   placeholder: 'Choose a language',
///   value: language,
///   onChanged: (value) => setState(() => language = value),
///   options: const [
///     SquishOption(value: 'id', label: 'Bahasa Indonesia'),
///     SquishOption(value: 'en', label: 'English'),
///   ],
/// )
/// ```
class SquishSelect<T> extends StatelessWidget {
  /// Creates a select. It is disabled when [onChanged] is null, and as wide as it
  /// can be.
  const SquishSelect({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// The chosen one, or null for none.
  final T? value;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// Above the button. Also the title of the list on a phone.
  final String? label;

  /// On the button while nothing is chosen.
  final String? placeholder;

  /// Below the button.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the button red.
  final String? error;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((option) => option.value == value);
    final chosen = index < 0 ? null : options[index];

    // The choice goes in a record, because the choice itself can be null.
    return PickerField<(T,)>(
      label: label,
      helper: helper,
      error: error,
      semanticLabel: semanticLabel,
      enabled: onChanged != null,
      focusNode: focusNode,
      autofocus: autofocus,
      leading: chosen?.leading,
      text: chosen?.label,
      placeholder: placeholder ?? '',
      chevron: true,
      height: options.length * 44 + 16,
      onPicked: (picked) {
        if (picked.$1 != value) onChanged?.call(picked.$1);
      },
      builder: (context, {required sheet}) => PanelList(
        sheet: sheet,
        title: label,
        child: OptionList(
          options: options,
          chosen: index,
          builder: (nodes) => [
            for (final (i, option) in options.indexed)
              PressDetector(
                onPressed: option.enabled
                    ? () => Navigator.pop(context, (option.value,))
                    : null,
                focusNode: nodes[i],
                button: true,
                selected: i == index,
                exclusive: true,
                builder: (context, state) => OptionRow(
                  option,
                  chosen: i == index,
                  lit: state.down || state.hovered || state.focused,
                  large: sheet,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

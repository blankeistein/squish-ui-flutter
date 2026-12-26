import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'option.dart';
import 'picker.dart';
import 'popup.dart';
import 'search_list.dart';
import 'theme.dart';

/// Chooses one of a long list, with a field to search in it. [SquishSelect] is
/// quicker for a short list.
///
/// ```dart
/// SquishCombobox(
///   label: 'City',
///   placeholder: 'Choose your city',
///   value: city,
///   onChanged: (value) => setState(() => city = value),
///   options: [
///     for (final city in cities) SquishOption(value: city.id, label: city.name),
///   ],
/// )
/// ```
class SquishCombobox<T> extends StatelessWidget {
  /// Creates a combobox. It is disabled when [onChanged] is null, and as wide as
  /// it can be.
  const SquishCombobox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    this.label,
    this.placeholder,
    this.searchPlaceholder,
    this.nothingFound,
    this.helper,
    this.error,
    this.semanticLabel,
    this.focusNode,
  });

  /// The chosen one, or null for none.
  final T? value;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// What there is to choose from. The search also looks in the
  /// [SquishOption.description].
  final List<SquishOption<T>> options;

  /// Above the button.
  final String? label;

  /// On the button while nothing is chosen.
  final String? placeholder;

  /// In the search field while it is empty. "Search" by default.
  final String? searchPlaceholder;

  /// Shown when nothing matches. "Nothing found" by default.
  final String? nothingFound;

  /// Below the button.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the button red.
  final String? error;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((option) => option.value == value);
    final chosen = index < 0 ? null : options[index];
    final height = _listHeight(options, 44);

    return PickerField<(T,)>(
      label: label,
      helper: helper,
      error: error,
      semanticLabel: semanticLabel,
      enabled: onChanged != null,
      focusNode: focusNode,
      leading: chosen?.leading,
      text: chosen?.label,
      placeholder: placeholder ?? '',
      chevron: true,
      height: height + 80,
      onPicked: (picked) {
        if (picked.$1 != value) onChanged?.call(picked.$1);
      },
      builder: (context, {required sheet}) => SearchList<T>(
        options: options,
        chosen: index,
        placeholder: searchPlaceholder,
        nothing: nothingFound,
        large: sheet,
        height: sheet ? 420 : height,
      ),
    );
  }
}

/// Room for a few options, or for all of them when there are not many.
double _listHeight(List<SquishOption<Object?>> options, double row) =>
    math.min(options.length, 6.5) * row + 8;

/// Asks what to do or where to go, with a field to search in. Gives the choice,
/// or null when someone closes it.
///
/// It comes up from the bottom on a phone, and in the middle of a larger screen.
/// There it is a good match for a shortcut such as Ctrl + K.
///
/// ```dart
/// final page = await showSquishSearch(
///   context: context,
///   placeholder: 'Where do you want to go?',
///   options: const [
///     SquishOption(value: '/profile', label: 'Profile'),
///     SquishOption(value: '/settings', label: 'Settings'),
///   ],
/// );
/// ```
Future<T?> showSquishSearch<T>({
  required BuildContext context,
  required List<SquishOption<T>> options,
  String? placeholder,
  String? nothingFound,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final sheet = isNarrow(context);
  final picked = await navigator.push(
    PopupPanelRoute<(T,)>(
      context: context,
      navigator: navigator,
      place: sheet ? PopupPlace.bottom : PopupPlace.center,
      label: placeholder ?? SquishTheme.of(context).words.search,
      builder: (context) => SearchList<T>(
        options: options,
        placeholder: placeholder,
        nothing: nothingFound,
        large: true,
        height: sheet ? 420 : _listHeight(options, 52),
      ),
    ),
  );
  return picked?.$1;
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'option.dart';
import 'picker.dart';
import 'press.dart';
import 'search_list.dart';
import 'theme.dart';

/// Chooses a few of a list, with a field to search in it. What is chosen is on the
/// button, with a cross to take it off again.
///
/// ```dart
/// SquishMultiSelect(
///   label: 'Allergies',
///   placeholder: 'Choose what you leave out',
///   values: allergies,
///   onChanged: (values) => setState(() => allergies = values),
///   options: const [
///     SquishOption(value: 'nuts', label: 'Nuts'),
///     SquishOption(value: 'milk', label: 'Milk'),
///   ],
/// )
/// ```
class SquishMultiSelect<T> extends StatelessWidget {
  /// Creates a button. It is disabled when [onChanged] is null, and as wide as it
  /// can be.
  const SquishMultiSelect({
    super.key,
    required this.values,
    required this.onChanged,
    required this.options,
    this.max,
    this.label,
    this.placeholder,
    this.searchPlaceholder,
    this.nothingFound,
    this.helper,
    this.error,
    this.semanticLabel,
    this.focusNode,
  }) : assert(max == null || max > 0);

  /// The chosen ones, in the order in which they were chosen.
  final List<T> values;

  /// Called with all of them, for every change.
  final ValueChanged<List<T>>? onChanged;

  /// What there is to choose from. The search also looks in the
  /// [SquishOption.description].
  final List<SquishOption<T>> options;

  /// How many can be chosen. As many as there are by default.
  final int? max;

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
    final places = [
      for (final value in values)
        options.indexWhere((option) => option.value == value),
    ].where((i) => i >= 0).toList();
    final height = math.min<double>(options.length.toDouble(), 6.5) * 44 + 8;

    return PickerField<Object?>(
      label: label,
      helper: helper,
      error: error,
      semanticLabel: semanticLabel,
      enabled: onChanged != null,
      focusNode: focusNode,
      text: places.isEmpty
          ? null
          : places.map((i) => options[i].label).join(', '),
      content: places.isEmpty
          ? null
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final i in places)
                  _Chip(
                    key: ValueKey(options[i].value),
                    options[i].label,
                    onRemove: onChanged == null
                        ? null
                        : () => onChanged!([
                            for (final value in values)
                              if (value != options[i].value) value,
                          ]),
                  ),
              ],
            ),
      placeholder: placeholder ?? '',
      chevron: true,
      height: height + 80,
      builder: (context, {required sheet}) => SearchList<T>(
        options: options,
        picked: places.toSet(),
        max: max,
        // A set remembers the order.
        onPicked: (picked) =>
            onChanged?.call([for (final i in picked) options[i].value]),
        placeholder: searchPlaceholder,
        nothing: nothingFound,
        large: sheet,
        height: sheet ? 360 : height,
      ),
    );
  }
}

/// One of the chosen, with a cross.
class _Chip extends StatelessWidget {
  const _Chip(this.label, {super.key, required this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final fill = theme.colors.secondary;
    final radius = BorderRadius.circular(theme.radius * 0.65);
    return DecoratedBox(
      decoration: BoxDecoration(color: fill.color, borderRadius: radius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.text(
                      size: 15,
                      lineHeight: 20,
                      weight: FontWeight.w700,
                      color: fill.foreground,
                    ),
                  ),
                ),
              ),
            ),
            if (onRemove == null)
              const SizedBox(width: 12)
            else
              PressDetector(
                onPressed: onRemove,
                button: true,
                semanticLabel: '${theme.words.remove} $label',
                builder: (context, state) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: state.down || state.hovered ? fill.edge : null,
                    border: state.focused
                        ? Border.all(color: theme.colors.foreground, width: 3)
                        : null,
                  ),
                  child: SizedBox.square(
                    dimension: 34,
                    child: Center(
                      child: GlyphIcon(
                        Glyph.close,
                        size: 18,
                        stroke: 3,
                        color: fill.foreground,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

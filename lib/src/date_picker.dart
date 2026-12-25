import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'button.dart';
import 'calendar.dart';
import 'glyph.dart';
import 'picker.dart';
import 'popup.dart';
import 'theme.dart';

/// A field that opens a [SquishCalendar]. On a phone that comes up from the
/// bottom, with big days. On a larger screen it opens next to the field.
///
/// Dates and words follow the [SquishThemeData.words] of the theme.
///
/// ```dart
/// SquishDatePicker(
///   label: 'Birthday',
///   value: birthday,
///   lastDay: DateTime.now(),
///   onChanged: (day) => setState(() => birthday = day),
/// )
/// ```
class SquishDatePicker extends StatelessWidget {
  /// Creates a field for one day.
  const SquishDatePicker({
    super.key,
    this.value,
    required this.onChanged,
    this.label,
    this.helper,
    this.error,
    this.placeholder,
    this.semanticLabel,
    this.firstDay,
    this.lastDay,
    this.isEnabled,
    this.focusNode,
    this.autofocus = false,
  }) : _range = false,
       range = null,
       onRangeChanged = null;

  /// Creates a field for a first and a last day.
  const SquishDatePicker.range({
    super.key,
    SquishDateRange? value,
    required ValueChanged<SquishDateRange>? onChanged,
    this.label,
    this.helper,
    this.error,
    this.placeholder,
    this.semanticLabel,
    this.firstDay,
    this.lastDay,
    this.isEnabled,
    this.focusNode,
    this.autofocus = false,
  }) : _range = true,
       range = value,
       onRangeChanged = onChanged,
       value = null,
       onChanged = null;

  final bool _range;

  /// The chosen day.
  final DateTime? value;

  /// Called with the day that someone chooses, at midnight. Without it the field
  /// is disabled.
  final ValueChanged<DateTime>? onChanged;

  /// The chosen days of [SquishDatePicker.range].
  final SquishDateRange? range;

  /// Called once both the first and the last day are chosen.
  final ValueChanged<SquishDateRange>? onRangeChanged;

  /// Above the field.
  final String? label;

  /// Below the field.
  final String? helper;

  /// What is wrong. Shown instead of [helper].
  final String? error;

  /// Shown while nothing is chosen.
  final String? placeholder;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// The first day that can be chosen.
  final DateTime? firstDay;

  /// The last day that can be chosen.
  final DateTime? lastDay;

  /// Whether a day can be chosen, for days off and such.
  final bool Function(DateTime day)? isEnabled;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final words = SquishTheme.of(context).words;
    final placeholder =
        this.placeholder ?? (_range ? words.pickDays : words.pickDay);
    final text = switch ((value, range)) {
      (final day?, _) => words.date(day),
      (_, SquishDateRange(:final start, end: final end?)) => words.range(
        start,
        end,
      ),
      (_, SquishDateRange(:final start)) => '${words.range(start, start)} –',
      _ => null,
    };

    return PickerField<void>(
      label: label,
      helper: helper,
      error: error,
      semanticLabel: semanticLabel,
      enabled: _range ? onRangeChanged != null : onChanged != null,
      focusNode: focusNode,
      autofocus: autofocus,
      leading: GlyphIcon(
        Glyph.calendar,
        color: SquishTheme.of(context).colors.mutedForeground,
      ),
      text: text,
      placeholder: placeholder,
      fill: false,
      height: 400,
      builder: (context, {required sheet}) =>
          _Choice(this, title: label ?? placeholder, sheet: sheet),
    );
  }
}

/// The calendar that opens. It remembers the choice, because the route does not
/// follow the page below it.
class _Choice extends StatefulWidget {
  const _Choice(this.picker, {required this.title, required this.sheet});

  final SquishDatePicker picker;
  final String title;
  final bool sheet;

  @override
  State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<_Choice> {
  late DateTime? _day = widget.picker.value;
  late SquishDateRange? _range = widget.picker.range;

  // A phone has a button for this, so you can see what you chose first.
  void _finish() {
    if (!widget.sheet) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final cell = widget.sheet
        ? math.min(56.0, (MediaQuery.sizeOf(context).width - 60) / 7)
        : null;

    final calendar = picker._range
        ? SquishCalendar.range(
            value: _range,
            onChanged: (range) {
              setState(() => _range = range);
              if (range.end == null) return;
              picker.onRangeChanged?.call(range);
              _finish();
            },
            firstDay: picker.firstDay,
            lastDay: picker.lastDay,
            isEnabled: picker.isEnabled,
            cellSize: cell,
            autofocus: !widget.sheet,
          )
        : SquishCalendar(
            value: _day,
            onChanged: (day) {
              setState(() => _day = day);
              picker.onChanged?.call(day);
              _finish();
            },
            firstDay: picker.firstDay,
            lastDay: picker.lastDay,
            isEnabled: picker.isEnabled,
            cellSize: cell,
            autofocus: !widget.sheet,
          );

    if (!widget.sheet) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: calendar,
      );
    }
    final half = picker._range && _range != null && _range!.end == null;
    return PopupContents(
      title: widget.title,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      actions: [
        SquishButton(
          size: SquishButtonSize.large,
          onPressed: half ? null : () => Navigator.pop(context),
          child: Text(SquishTheme.of(context).words.done),
        ),
      ],
      child: calendar,
    );
  }
}

import 'package:flutter/widgets.dart';

import 'joined.dart';
import 'option.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// A key that is on or off, such as the one for bold text.
///
/// ```dart
/// SquishToggle(
///   value: bold,
///   onChanged: (value) => setState(() => bold = value),
///   icon: const Icon(Icons.format_bold_rounded),
///   semanticLabel: 'Bold',
/// )
/// ```
class SquishToggle extends StatelessWidget {
  /// Creates a key. It is disabled when [onChanged] is null.
  const SquishToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.icon,
    this.label,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(icon != null || label != null, 'Give an icon or a label.');

  /// Whether it is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool>? onChanged;

  /// On the key, usually an [Icon].
  final Widget? icon;

  /// After the [icon].
  final String? label;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final corners = Joined.of(context);
    // Switched on, only the colour changes: a lower key looks smaller in a row.
    final fill = value ? colors.primary : colors.secondary;

    return PressDetector(
      onPressed: onChanged == null ? null : () => onChanged!(!value),
      toggled: value,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      autofocus: autofocus,
      builder: (context, state) => SquishSurface(
        color: state.hovered
            ? Color.lerp(fill.color, const Color(0xffffffff), 0.12)!
            : fill.color,
        edgeColor: fill.edge,
        radius: theme.radius,
        corners: corners,
        depth: theme.depth,
        press: state.press,
        squash: still || corners != null ? null : state.squash,
        focusColor: state.focused ? colors.ring : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: 48,
            minWidth: 48 + theme.depth,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                if (icon case final icon?)
                  IconTheme.merge(
                    data: IconThemeData(color: fill.foreground, size: 24),
                    child: icon,
                  ),
                if (label case final label?)
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.text(
                        lineHeight: 22,
                        weight: FontWeight.w700,
                        color: fill.foreground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keys that belong together, of which one or a few are on.
///
/// ```dart
/// SquishToggleGroup(
///   values: days,
///   multiple: true,
///   onChanged: (values) => setState(() => days = values),
///   options: const [
///     SquishOption(value: 1, label: 'Mon'),
///     SquishOption(value: 2, label: 'Tue'),
///   ],
/// )
/// ```
class SquishToggleGroup<T> extends StatefulWidget {
  /// Creates the keys. They are disabled when [onChanged] is null.
  const SquishToggleGroup({
    super.key,
    required this.values,
    required this.onChanged,
    required this.options,
    this.multiple = false,
    this.required = false,
    this.joined = false,
    this.onlyIcons = false,
    this.semanticLabel,
  });

  /// The ones that are on.
  final Set<T> values;

  /// Called with all that are on now.
  final ValueChanged<Set<T>>? onChanged;

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// Whether more than one can be on.
  final bool multiple;

  /// Whether the last one that is on stays on.
  final bool required;

  /// Whether the keys touch each other, as one bar. Otherwise they go to the next
  /// line when they do not fit.
  final bool joined;

  /// Whether to show only the pictures. A screen reader still says the names.
  final bool onlyIcons;

  /// What a screen reader calls the group.
  final String? semanticLabel;

  @override
  State<SquishToggleGroup<T>> createState() => _SquishToggleGroupState<T>();
}

class _SquishToggleGroupState<T> extends State<SquishToggleGroup<T>> {
  final _focus = OptionFocus();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _toggle(T value) {
    final on = widget.values;
    if (!on.contains(value)) {
      widget.onChanged!({if (widget.multiple) ...on, value});
    } else if (!widget.required || on.length > 1) {
      widget.onChanged!({...on}..remove(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final radius = SquishTheme.of(context).radius;
    final direction = Directionality.of(context);
    _focus.update(
      options,
      options.indexWhere((option) => widget.values.contains(option.value)),
    );

    final keys = [
      for (final (i, option) in options.indexed)
        SquishToggle(
          value: widget.values.contains(option.value),
          onChanged: option.enabled && widget.onChanged != null
              ? (_) => _toggle(option.value)
              : null,
          icon: option.leading,
          label: widget.onlyIcons ? null : option.label,
          semanticLabel: widget.onlyIcons ? option.label : null,
          focusNode: _focus.nodes[i],
        ),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, event) =>
            _focus.onKey(event, options, direction: direction),
        child: widget.joined
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  for (final (i, key) in keys.indexed)
                    Flexible(
                      child: Joined(
                        corners: Joined.at(
                          i,
                          keys.length,
                          radius: radius,
                          axis: Axis.horizontal,
                          direction: direction,
                        ),
                        child: key,
                      ),
                    ),
                ],
              )
            : Wrap(spacing: 8, runSpacing: 10, children: keys),
      ),
    );
  }
}

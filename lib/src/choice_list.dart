import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'field.dart';
import 'option.dart';
import 'press.dart';

/// Options below each other, of which one is chosen. Says so to screen readers,
/// and arrow keys go from one to the next.
class ChoiceList<T> extends StatefulWidget {
  /// Creates a list.
  const ChoiceList({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    required this.label,
    required this.helper,
    required this.error,
    required this.semanticLabel,
    required this.spacing,
    required this.builder,
  });

  /// The chosen one, or null for none.
  final T? value;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// Above the options.
  final String? label;

  /// Below the options.
  final String? helper;

  /// What is wrong.
  final String? error;

  /// What a screen reader calls the group.
  final String? semanticLabel;

  /// The space between the options.
  final double spacing;

  /// Builds one of the options.
  final Widget Function(
    BuildContext context,
    SquishOption<T> option,
    PressState state,
    bool chosen,
  )
  builder;

  @override
  State<ChoiceList<T>> createState() => _ChoiceListState<T>();
}

class _ChoiceListState<T> extends State<ChoiceList<T>> {
  final _focus = OptionFocus();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _choose(int index) {
    final value = widget.options[index].value;
    if (value != widget.value) widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final chosen = options.indexWhere((option) => option.value == widget.value);
    _focus.update(options, chosen);

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      enabled: widget.onChanged != null,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        role: SemanticsRole.radioGroup,
        label: widget.semanticLabel ?? widget.label,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (_, event) => _focus.onKey(
            event,
            options,
            direction: Directionality.of(context),
            onMove: _choose,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: widget.spacing,
            children: [
              for (final (i, option) in options.indexed)
                PressDetector(
                  key: ValueKey(i),
                  onPressed: option.enabled && widget.onChanged != null
                      ? () => _choose(i)
                      : null,
                  latched: i == chosen,
                  checked: i == chosen,
                  exclusive: true,
                  focusNode: _focus.nodes[i],
                  builder: (context, state) =>
                      widget.builder(context, option, state, i == chosen),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

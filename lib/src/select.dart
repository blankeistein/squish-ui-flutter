import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'option.dart';
import 'picker.dart';
import 'press.dart';
import 'theme.dart';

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
      builder: (context, {required sheet}) {
        final list = _Options<T>(
          options: options,
          value: value,
          large: sheet,
          onPicked: (value) => Navigator.pop(context, (value,)),
        );
        if (!sheet) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(4),
            child: list,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (label case final label?)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    label,
                    style: SquishTheme.of(
                      context,
                    ).text(size: 20, lineHeight: 26, weight: FontWeight.w800),
                  ),
                ),
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                child: list,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The list itself.
class _Options<T> extends StatefulWidget {
  const _Options({
    required this.options,
    required this.value,
    required this.large,
    required this.onPicked,
  });

  final List<SquishOption<T>> options;
  final T? value;
  final bool large;
  final ValueChanged<T> onPicked;

  @override
  State<_Options<T>> createState() => _OptionsState<T>();
}

class _OptionsState<T> extends State<_Options<T>> {
  final _focus = OptionFocus();

  @override
  void initState() {
    super.initState();
    final chosen = widget.options.indexWhere((o) => o.value == widget.value);
    _focus.update(widget.options, chosen);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final home = _focus.nodes.where((node) => !node.skipTraversal);
      if (!mounted || home.isEmpty) return;
      home.first.requestFocus();
      if (chosen >= 0) _reveal(home.first, alignment: 0.5);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _reveal(FocusNode node, {required double alignment}) {
    if (node.context case final context?) {
      unawaited(Scrollable.ensureVisible(context, alignment: alignment));
    }
  }

  void _step(int index) {
    final node = _focus.nodes[index];
    if (node.context case final context?) {
      // Only scrolls when it is out of view.
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(Scrollable.ensureVisible(context, alignmentPolicy: policy));
      }
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final options = widget.options;
    final result = _focus.onKey(
      event,
      options,
      direction: Directionality.of(context),
      onMove: _step,
    );
    // Typing a letter goes to the next option that starts with it.
    final letter = event.character?.toLowerCase().trim() ?? '';
    if (result == KeyEventResult.handled ||
        event is! KeyDownEvent ||
        letter.isEmpty) {
      return result;
    }
    final from = _focus.nodes.indexWhere((node) => node.hasFocus);
    for (var i = 1; i <= options.length; i++) {
      final to = (from + i) % options.length;
      if (options[to].enabled &&
          options[to].label.toLowerCase().startsWith(letter)) {
        _focus.nodes[to].requestFocus();
        _step(to);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: _onKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, option) in widget.options.indexed)
          PressDetector(
            onPressed: option.enabled
                ? () => widget.onPicked(option.value)
                : null,
            focusNode: _focus.nodes[i],
            button: true,
            selected: option.value == widget.value,
            exclusive: true,
            builder: (context, state) => _row(option, state),
          ),
      ],
    ),
  );

  Widget _row(SquishOption<T> option, PressState state) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final chosen = option.value == widget.value;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius * 0.8),
        color: state.down || state.hovered || state.focused
            ? colors.secondary.color
            : null,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.large ? 52 : 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              if (option.leading case final leading?)
                IconTheme.merge(
                  data: IconThemeData(color: colors.foreground, size: 22),
                  child: leading,
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: theme.text(
                        weight: chosen ? FontWeight.w700 : FontWeight.w500,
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
              SizedBox.square(
                dimension: 24,
                child: chosen
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.primary.color,
                        ),
                        child: Center(
                          child: GlyphIcon(
                            Glyph.check,
                            size: 16,
                            stroke: 3.5,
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

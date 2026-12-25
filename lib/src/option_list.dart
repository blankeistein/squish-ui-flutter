import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'option.dart';
import 'theme.dart';

/// The keyboard of a list that pops up: arrow keys go up and down, and a letter
/// goes to the next option that starts with it.
class OptionList<T> extends StatefulWidget {
  /// Creates a list. The chosen option gets the focus right away.
  const OptionList({
    super.key,
    required this.options,
    this.chosen = -1,
    required this.builder,
  });

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// The index of the chosen one, or -1 for none.
  final int chosen;

  /// Builds the rows. Give each one its own focus.
  final List<Widget> Function(List<FocusNode> nodes) builder;

  @override
  State<OptionList<T>> createState() => _OptionListState<T>();
}

class _OptionListState<T> extends State<OptionList<T>> {
  final _focus = OptionFocus();

  @override
  void initState() {
    super.initState();
    final chosen = widget.chosen;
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
  Widget build(BuildContext context) {
    _focus.update(widget.options, widget.chosen);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.builder(_focus.nodes),
      ),
    );
  }
}

/// A list on a panel that pops up, with a title when that is a [sheet].
class PanelList extends StatelessWidget {
  /// Creates the contents of a panel.
  const PanelList({
    super.key,
    required this.sheet,
    required this.title,
    required this.child,
  });

  /// Whether it comes up from the bottom.
  final bool sheet;

  /// Only shown on a [sheet], because a control is still in sight otherwise.
  final String? title;

  /// The list.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!sheet) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(4),
        child: child,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: SquishTheme.of(
                  context,
                ).text(size: 20, lineHeight: 26, weight: FontWeight.w800),
              ),
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
            child: child,
          ),
        ),
      ],
    );
  }
}

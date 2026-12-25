import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// One of the things to choose from in [SquishTabs], [SquishRadioCards] or
/// [SquishSelect].
@immutable
class SquishOption<T> {
  /// Creates an option.
  const SquishOption({
    required this.value,
    required this.label,
    this.description,
    this.leading,
    this.enabled = true,
  });

  /// What you get when it is chosen.
  final T value;

  /// What it is called.
  final String label;

  /// Small text below the [label]. Tabs do not show it.
  final String? description;

  /// Before the [label], usually an [Icon].
  final Widget? leading;

  /// Whether it can be chosen.
  final bool enabled;
}

/// Makes a group of options one stop for the Tab key. Arrow keys go from one
/// option to the next.
class OptionFocus {
  final _nodes = <FocusNode>[];

  /// The focus of every option.
  List<FocusNode> get nodes => _nodes;

  /// Call this in build. Tab goes to [selected], or else to the first option
  /// that is enabled.
  void update<T>(List<SquishOption<T>> options, int selected) {
    while (_nodes.length < options.length) {
      _nodes.add(FocusNode());
    }
    while (_nodes.length > options.length) {
      _nodes.removeLast().dispose();
    }
    final home = selected >= 0 && options[selected].enabled
        ? selected
        : options.indexWhere((option) => option.enabled);
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].skipTraversal = i != home;
    }
  }

  /// Handles a key, and calls [onMove] with the option that has the focus now.
  KeyEventResult onKey<T>(
    KeyEvent event,
    List<SquishOption<T>> options, {
    required TextDirection direction,
    ValueChanged<int>? onMove,
  }) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final from = _nodes.indexWhere((node) => node.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final ltr = direction == TextDirection.ltr;
    final key = event.logicalKey;

    final (start, step) = switch (key) {
      LogicalKeyboardKey.arrowDown => (from + 1, 1),
      LogicalKeyboardKey.arrowUp => (from - 1, -1),
      LogicalKeyboardKey.arrowRight => ltr ? (from + 1, 1) : (from - 1, -1),
      LogicalKeyboardKey.arrowLeft => ltr ? (from - 1, -1) : (from + 1, 1),
      LogicalKeyboardKey.home => (0, 1),
      LogicalKeyboardKey.end => (options.length - 1, -1),
      _ => (0, 0),
    };
    if (step == 0) return KeyEventResult.ignored;
    for (var i = 0; i < options.length; i++) {
      final to = (start + i * step) % options.length;
      if (!options[to].enabled) continue;
      if (to != from) {
        _nodes[to].requestFocus();
        onMove?.call(to);
      }
      break;
    }
    return KeyEventResult.handled;
  }

  /// Lets go of every node.
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
  }
}

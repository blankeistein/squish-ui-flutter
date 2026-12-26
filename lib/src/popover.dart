import 'package:flutter/widgets.dart';

import 'opener.dart';
import 'popup.dart';

/// Builds what opens a [SquishPopover]. Call [show] when it is pressed. [open]
/// tells whether it is open.
typedef SquishPopoverBuilder =
    Widget Function(BuildContext context, VoidCallback show, bool open);

/// A small card that opens next to a button, for a few details or settings. It
/// comes up from the bottom on a phone.
///
/// Close it from the inside with `Navigator.pop(context)`.
///
/// ```dart
/// SquishPopover(
///   title: 'Daily goal',
///   description: 'How much do you want to read?',
///   content: (context) => GoalSlider(),
///   builder: (context, show, open) => SquishButton(
///     latched: open,
///     onPressed: show,
///     child: const Text('Goal'),
///   ),
/// )
/// ```
class SquishPopover extends StatefulWidget {
  /// Creates a popover.
  const SquishPopover({
    super.key,
    this.title,
    this.description,
    this.content,
    this.actions = const [],
    this.width = 320,
    this.height = 240,
    required this.builder,
  });

  /// What it is about.
  final String? title;

  /// More about it, below the [title].
  final String? description;

  /// Builds what is below the texts. It is not below this widget, so keep what it
  /// changes in a widget of its own.
  final WidgetBuilder? content;

  /// Buttons at the bottom, with the most important one last.
  final List<Widget> actions;

  /// How wide it is next to a button.
  final double width;

  /// About how high it is, to know whether there is room below the button.
  final double height;

  /// Builds the button.
  final SquishPopoverBuilder builder;

  @override
  State<SquishPopover> createState() => _SquishPopoverState();
}

class _SquishPopoverState extends State<SquishPopover> with OpensPanel {
  Future<void> _show() => openPanel<void>(
    label: widget.title,
    height: widget.height,
    fill: false,
    builder: (context, {required sheet}) {
      final contents = PopupContents(
        title: widget.title,
        description: widget.description,
        actions: widget.actions,
        padding: sheet
            ? const EdgeInsets.fromLTRB(24, 4, 24, 24)
            : const EdgeInsets.all(20),
        child: widget.content == null
            ? null
            : Builder(builder: widget.content!),
      );
      return sheet ? contents : SizedBox(width: widget.width, child: contents);
    },
  );

  @override
  Widget build(BuildContext context) => widget.builder(context, _show, isOpen);
}

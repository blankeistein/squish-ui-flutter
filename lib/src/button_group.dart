import 'package:flutter/widgets.dart';

import 'joined.dart';
import 'theme.dart';

/// Joins buttons that belong together into one bar.
///
/// ```dart
/// SquishButtonGroup(
///   children: [
///     SquishButton(onPressed: save, child: const Text('Save')),
///     SquishButton.icon(
///       onPressed: showMore,
///       icon: const Icon(Icons.expand_more_rounded),
///       semanticLabel: 'More ways to save',
///     ),
///   ],
/// )
/// ```
class SquishButtonGroup extends StatelessWidget {
  /// Creates a bar. Give the buttons the same size.
  const SquishButtonGroup({
    super.key,
    this.axis = Axis.horizontal,
    this.semanticLabel,
    required this.children,
  });

  /// Whether the buttons are side by side or on top of each other.
  final Axis axis;

  /// What a screen reader calls the group.
  final String? semanticLabel;

  /// Usually a few of [SquishButton].
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final radius = SquishTheme.of(context).radius;
    final direction = Directionality.of(context);
    final keys = [
      for (final (i, child) in children.indexed)
        Joined(
          corners: Joined.at(
            i,
            children.length,
            radius: radius,
            axis: axis,
            direction: direction,
          ),
          child: child,
        ),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: axis == Axis.horizontal
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [for (final key in keys) Flexible(child: key)],
            )
          : IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: keys,
              ),
            ),
    );
  }
}

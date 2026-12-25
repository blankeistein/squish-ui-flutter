import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'surface.dart';
import 'theme.dart';

/// A raised surface with a solid edge.
///
/// ```dart
/// SquishCard(
///   title: const Text('Reading goal'),
///   description: const Text('9 of 12 books'),
///   child: const SquishProgress(value: 0.75),
/// )
/// ```
class SquishCard extends StatelessWidget {
  /// Creates a card. Every part is optional.
  const SquishCard({
    super.key,
    this.title,
    this.description,
    this.action,
    this.footer,
    this.padding = const EdgeInsets.all(24),
    this.onPressed,
    this.semanticLabel,
    this.child,
  });

  /// The name of the card, usually a [Text].
  final Widget? title;

  /// Small text below the [title].
  final Widget? description;

  /// Something small at the end of the title, such as a button.
  final Widget? action;

  /// Below the [child], usually buttons.
  final Widget? footer;

  /// The space between the outline and the contents.
  final EdgeInsetsGeometry padding;

  /// Makes the whole card a button.
  final VoidCallback? onPressed;

  /// What a screen reader says for a card with [onPressed], when the text inside
  /// is not enough.
  final String? semanticLabel;

  /// The contents.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final radius = theme.radius * 1.35;

    Widget styled(Widget child, TextStyle style) =>
        DefaultTextStyle.merge(style: style, child: child);

    final header = title == null && description == null && action == null
        ? null
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    if (title case final title?)
                      styled(
                        title,
                        theme.text(
                          size: 20,
                          lineHeight: 25,
                          weight: FontWeight.w800,
                        ),
                      ),
                    if (description case final description?)
                      styled(
                        description,
                        theme.text(
                          size: 14,
                          lineHeight: 20,
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              ?action,
            ],
          );

    final contents = styled(
      Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [?header, ?child, ?footer],
        ),
      ),
      theme.text(),
    );

    if (onPressed == null) {
      return SquishSurface(
        color: colors.card,
        edgeColor: colors.border,
        borderColor: colors.border,
        radius: radius,
        depth: theme.depth,
        child: contents,
      );
    }
    return SquishPressable(
      onPressed: onPressed,
      color: colors.card,
      hoverColor: colors.muted,
      edgeColor: colors.border,
      borderColor: colors.border,
      radius: radius,
      semanticLabel: semanticLabel,
      child: contents,
    );
  }
}

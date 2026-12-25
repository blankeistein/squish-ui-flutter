import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'theme.dart';

/// The look of a [SquishBadge].
enum SquishBadgeVariant {
  /// Your colour.
  primary,

  /// The contrasting second colour.
  pop,

  /// A quiet colour.
  secondary,

  /// Something went well.
  success,

  /// Something needs attention.
  warning,

  /// Something is wrong.
  destructive,

  /// An outline.
  outline,
}

/// A small label, such as a status or a number. It is flat, because you cannot
/// press it.
///
/// ```dart
/// const SquishBadge('New', variant: SquishBadgeVariant.success)
/// ```
class SquishBadge extends StatelessWidget {
  /// Creates a badge with [label] on it.
  const SquishBadge(
    this.label, {
    super.key,
    this.variant = SquishBadgeVariant.primary,
    this.leading,
    this.semanticLabel,
  });

  /// The text.
  final String label;

  /// The look.
  final SquishBadgeVariant variant;

  /// Before the [label], usually an [Icon].
  final Widget? leading;

  /// What a screen reader says instead of the [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final SquishFill(:color, :foreground) = switch (variant) {
      SquishBadgeVariant.primary => colors.primary,
      SquishBadgeVariant.pop => colors.pop,
      SquishBadgeVariant.secondary => colors.secondary,
      SquishBadgeVariant.success => colors.success,
      SquishBadgeVariant.warning => colors.warning,
      SquishBadgeVariant.destructive => colors.destructive,
      SquishBadgeVariant.outline => SquishFill(
        color: colors.card,
        foreground: colors.foreground,
        edge: colors.border,
      ),
    };

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: StadiumBorder(
          side: variant == SquishBadgeVariant.outline
              ? BorderSide(color: colors.border, width: 2)
              : BorderSide.none,
        ),
      ),
      child: ConstrainedBox(
        // Never narrower than a circle, for a single number.
        constraints: const BoxConstraints(minHeight: 28, minWidth: 28),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: label.length < 2 && leading == null ? 6 : 12,
            vertical: 3,
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: foreground, size: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                ?leading,
                Flexible(
                  child: Text(
                    label,
                    semanticsLabel: semanticLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.text(
                      size: 14,
                      lineHeight: 20,
                      weight: FontWeight.w700,
                      color: foreground,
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

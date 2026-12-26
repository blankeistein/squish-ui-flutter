import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';

/// A line between two parts, with a word in the middle if you like.
///
/// ```dart
/// const SquishSeparator(label: 'or')
/// ```
class SquishSeparator extends StatelessWidget {
  /// Creates a line from side to side.
  const SquishSeparator({super.key, this.label, this.icon}) : vertical = false;

  /// Creates a line from top to bottom. It needs a height, for example that of an
  /// [IntrinsicHeight].
  const SquishSeparator.vertical({super.key})
    : label = null,
      icon = null,
      vertical = true;

  /// In the middle of the line, such as "or" or "Today".
  final String? label;

  /// Before the [label], usually an [Icon].
  final Widget? icon;

  /// Whether it goes from top to bottom.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final line = DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: colors.border,
      ),
      child: vertical
          ? const SizedBox(width: 2, height: double.infinity)
          : const SizedBox(width: double.infinity, height: 2),
    );
    if (label == null && icon == null) return line;

    return Row(
      spacing: 12,
      children: [
        Expanded(child: line),
        if (icon case final icon?)
          IconTheme.merge(
            data: IconThemeData(color: colors.mutedForeground, size: 20),
            child: icon,
          ),
        if (label case final label?)
          ConstrainedBox(
            // Leaves some of the line.
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.6,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.text(
                size: 14,
                lineHeight: 20,
                weight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
        Expanded(child: line),
      ],
    );
  }
}

/// Keys of a keyboard, such as those of a shortcut.
///
/// ```dart
/// const SquishKeys(['Ctrl', 'K'])
/// ```
class SquishKeys extends StatelessWidget {
  /// Creates one small key for each of the [keys].
  const SquishKeys(this.keys, {super.key});

  /// What is on the keys.
  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      // Keeps the order of the keys.
      textDirection: TextDirection.ltr,
      spacing: 4,
      children: [
        for (final key in keys)
          SquishSurface(
            color: colors.card,
            borderColor: colors.border,
            edgeColor: colors.border,
            radius: theme.radius * 0.4,
            depth: 2,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    key,
                    style: theme.text(
                      size: 13,
                      lineHeight: 18,
                      weight: FontWeight.w700,
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

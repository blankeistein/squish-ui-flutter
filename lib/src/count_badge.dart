import 'package:flutter/widgets.dart';

import 'theme.dart';

/// The badge on the corner of an icon or a button. A dot when it has no text.
class CountBadge extends StatelessWidget {
  /// Creates a badge.
  const CountBadge(this.text, {super.key});

  /// Usually a number.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    // With the outline.
    final size = text.isEmpty ? 14.0 : 26.0;
    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: EdgeInsets.symmetric(horizontal: text.isEmpty ? 0 : 5),
      decoration: ShapeDecoration(
        color: colors.destructive.color,
        shape: StadiumBorder(side: BorderSide(color: colors.card, width: 2)),
      ),
      child: text.isEmpty
          ? null
          : Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: theme.text(
                size: 12,
                lineHeight: 22,
                weight: FontWeight.w800,
                color: colors.destructive.foreground,
              ),
            ),
    );
  }
}

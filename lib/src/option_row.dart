import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'option.dart';
import 'theme.dart';

/// How one of the options looks in a list that pops up.
class OptionRow extends StatelessWidget {
  /// Creates a row.
  const OptionRow(
    this.option, {
    super.key,
    required this.chosen,
    required this.lit,
    required this.large,
  });

  /// What it is for.
  final SquishOption<Object?> option;

  /// Whether it has a tick.
  final bool chosen;

  /// Whether it is pressed, or has the mouse or the keyboard on it.
  final bool lit;

  /// Whether it is for fingers.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius * 0.8),
        color: lit ? colors.secondary.color : null,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: large ? 52 : 44),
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

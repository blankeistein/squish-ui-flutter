import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'glyph.dart';
import 'option.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// How a big card to choose looks.
class ChoiceCard extends StatelessWidget {
  /// Creates a card.
  const ChoiceCard(
    this.option, {
    super.key,
    required this.state,
    required this.chosen,
    this.multiple = false,
    this.invalid = false,
  });

  /// What it is for.
  final SquishOption<Object?> option;

  /// Whether it is pressed.
  final PressState state;

  /// Whether it is chosen.
  final bool chosen;

  /// Whether more than one can be chosen. The mark is square then.
  final bool multiple;

  /// Whether it is wrong.
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fill = invalid ? colors.destructive : colors.primary;
    final line = chosen || invalid ? fill.color : colors.input;

    return SquishSurface(
      color: state.hovered ? colors.muted : colors.card,
      borderColor: line,
      edgeColor: chosen ? fill.edge : line,
      radius: theme.radius,
      depth: theme.depth,
      press: state.press,
      squash: still ? null : state.squash,
      focusColor: state.focused ? colors.ring : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            spacing: 12,
            children: [
              if (option.leading case final leading?)
                IconTheme.merge(
                  data: IconThemeData(color: colors.primary.color, size: 26),
                  child: leading,
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      option.label,
                      style: theme.text(
                        lineHeight: 22,
                        weight: FontWeight.w700,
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
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    multiple ? math.min(theme.radius * 0.45, 8) : 12,
                  ),
                  color: chosen ? fill.color : colors.background,
                  border: Border.all(width: 2, color: line),
                ),
                child: AnimatedScale(
                  scale: chosen ? 1 : 0,
                  curve: SquishCurves.release,
                  duration: Duration(
                    milliseconds: still
                        ? 0
                        : chosen
                        ? 300
                        : 75,
                  ),
                  child: multiple
                      ? GlyphIcon(
                          Glyph.check,
                          size: 16,
                          stroke: 3.75,
                          color: fill.foreground,
                        )
                      : SizedBox.square(
                          dimension: 10,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: fill.foreground,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

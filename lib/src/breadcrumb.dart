import 'package:flutter/widgets.dart';

import 'field.dart';
import 'glyph.dart';
import 'menu.dart';
import 'press.dart';
import 'theme.dart';

/// One place on the way in a [SquishBreadcrumb].
@immutable
class SquishCrumb {
  /// Creates a place. Leave out [onPressed] for the page you are on.
  const SquishCrumb(this.label, {this.icon, this.onPressed});

  /// Its name.
  final String label;

  /// Before the [label], usually an [Icon].
  final Widget? icon;

  /// Goes there.
  final VoidCallback? onPressed;
}

/// The way from the start to the page you are on.
///
/// ```dart
/// SquishBreadcrumb(
///   max: 3,
///   items: [
///     SquishCrumb('Home', onPressed: goHome),
///     SquishCrumb('Course', onPressed: goToCourse),
///     const SquishCrumb('Lesson 4'),
///   ],
/// )
/// ```
class SquishBreadcrumb extends StatelessWidget {
  /// Creates the way, with the page you are on last.
  const SquishBreadcrumb({super.key, required this.items, this.max})
    : assert(max == null || max > 1);

  /// From the start to the page you are on.
  final List<SquishCrumb> items;

  /// With more than this, the ones after the first go in a menu.
  final int? max;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final hidden = max == null || items.length <= max!
        ? 0
        : items.length - max!;

    final parts = <Widget>[
      _Crumb(items.first, last: items.length == 1),
      if (hidden > 0)
        SquishMenu(
          items: [
            for (final item in items.skip(1).take(hidden))
              SquishMenuItem(
                label: item.label,
                leading: item.icon,
                onPressed: item.onPressed,
              ),
          ],
          builder: (context, show, open) => _Crumb(
            SquishCrumb('…', onPressed: show),
            semanticLabel: [
              for (final item in items.skip(1).take(hidden)) item.label,
            ].join(', '),
            last: false,
          ),
        ),
      for (var i = 1 + hidden; i < items.length; i++)
        _Crumb(items[i], last: i == items.length - 1),
    ];

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        for (final (i, part) in parts.indexed)
          // An arrow stays with what comes after it.
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              if (i > 0)
                RotatedBox(
                  quarterTurns: Directionality.of(context) == TextDirection.ltr
                      ? 3
                      : 1,
                  child: GlyphIcon(
                    Glyph.chevron,
                    size: 16,
                    stroke: 3.25,
                    color: theme.colors.mutedForeground,
                  ),
                ),
              Flexible(child: part),
            ],
          ),
      ],
    );
  }
}

class _Crumb extends StatelessWidget {
  const _Crumb(this.item, {required this.last, this.semanticLabel});

  final SquishCrumb item;
  final bool last;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;

    Widget content(Color color, {bool lit = false}) => Container(
      constraints: BoxConstraints(minHeight: touchFirst ? 44 : 36),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: lit ? colors.muted : null,
        borderRadius: BorderRadius.circular(theme.radius * 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (item.icon case final icon?)
            IconTheme.merge(
              data: IconThemeData(color: color, size: 22),
              child: icon,
            ),
          Flexible(
            child: Text(
              item.label,
              style: theme.text(
                lineHeight: 22,
                weight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );

    if (item.onPressed == null) {
      return Semantics(
        selected: last ? true : null,
        child: content(last ? colors.foreground : colors.mutedForeground),
      );
    }
    return PressDetector(
      onPressed: item.onPressed,
      button: true,
      semanticLabel: semanticLabel,
      builder: (context, state) {
        final lit = state.down || state.hovered || state.focused;
        final child = content(
          lit ? colors.foreground : colors.mutedForeground,
          lit: lit,
        );
        return semanticLabel == null ? child : ExcludeSemantics(child: child);
      },
    );
  }
}

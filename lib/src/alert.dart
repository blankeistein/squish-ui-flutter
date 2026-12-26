import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'popup.dart';
import 'theme.dart';

/// What a [SquishAlert] is about.
enum SquishAlertType {
  /// Good to know.
  info,

  /// It went well.
  success,

  /// It needs attention.
  warning,

  /// It went wrong.
  error,
}

/// A message that stays on the page. It is flat, since you read it rather than
/// press it.
///
/// ```dart
/// const SquishAlert(
///   type: SquishAlertType.warning,
///   title: 'You are offline',
///   description: 'We save your answers until you are back.',
/// )
/// ```
class SquishAlert extends StatelessWidget {
  /// Creates a message, as wide as it can be.
  const SquishAlert({
    super.key,
    this.type = SquishAlertType.info,
    required this.title,
    this.description,
    this.icon,
    this.action,
  });

  /// The colour, and the icon unless you give an [icon].
  final SquishAlertType type;

  /// What it is about.
  final String title;

  /// More about it.
  final String? description;

  /// In the coloured circle, usually an [Icon].
  final Widget? icon;

  /// What you can do about it, usually a small button. It goes below the text on a
  /// phone.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final narrow = isNarrow(context);
    final (fill, glyph) = switch (type) {
      SquishAlertType.info => (colors.pop, Glyph.info),
      SquishAlertType.success => (colors.success, Glyph.check),
      SquishAlertType.warning => (colors.warning, Glyph.alert),
      SquishAlertType.error => (colors.destructive, Glyph.close),
    };

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(title, style: theme.text(lineHeight: 22, weight: FontWeight.w700)),
        if (description case final description?)
          Text(
            description,
            style: theme.text(
              size: 14,
              lineHeight: 21,
              color: colors.mutedForeground,
            ),
          ),
      ],
    );

    return Semantics(
      container: true,
      // Says it as soon as it appears.
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(theme.radius),
          border: Border.all(
            width: 2,
            color: type == SquishAlertType.info ? colors.border : fill.color,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: description == null && action == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill.color,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(color: fill.foreground, size: 24),
                  child: icon ?? GlyphIcon(glyph, stroke: 3.25),
                ),
              ),
              Expanded(
                child: narrow && action != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [text, action!],
                      )
                    : text,
              ),
              if (!narrow) ?action,
            ],
          ),
        ),
      ),
    );
  }
}

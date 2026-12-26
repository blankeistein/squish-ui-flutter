import 'package:flutter/widgets.dart';

import 'popup.dart';
import 'press.dart';
import 'pressable.dart';
import 'surface.dart';
import 'theme.dart';

/// The look of a [SquishItem].
enum SquishItemVariant {
  /// Nothing around it. Best in a [SquishItemGroup].
  plain,

  /// A small card. With [SquishItem.onPressed] it is a key.
  outline,

  /// On a soft background.
  muted,
}

/// A row with a picture, a text and something at the end, such as a setting, a
/// person or a file.
///
/// ```dart
/// SquishItem(
///   icon: const Icon(Icons.notifications_rounded),
///   title: 'Reminders',
///   description: 'Every day at 19:00',
///   trailing: const Icon(Icons.chevron_right_rounded),
///   onPressed: openReminders,
/// )
/// ```
class SquishItem extends StatelessWidget {
  /// Creates a row, as wide as it can be.
  const SquishItem({
    super.key,
    this.variant = SquishItemVariant.plain,
    this.icon,
    this.leading,
    required this.title,
    this.description,
    this.trailing,
    this.footer,
    this.onPressed,
  }) : assert(icon == null || leading == null, 'Give an icon or a leading.');

  /// The look.
  final SquishItemVariant variant;

  /// Before the text on a coloured tile, usually an [Icon].
  final Widget? icon;

  /// Before the text as it is, such as a [SquishAvatar].
  final Widget? leading;

  /// What it is.
  final String title;

  /// Small text below the [title].
  final String? description;

  /// At the end, such as a [SquishSwitch], a [SquishBadge] or an [Icon].
  final Widget? trailing;

  /// Below everything, such as a [SquishProgress].
  final Widget? footer;

  /// Makes the whole row a button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;

    final row = Row(
      spacing: 16,
      children: [
        if (icon case final icon?)
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.secondary.color,
              borderRadius: BorderRadius.circular(theme.radius * 0.7),
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: colors.secondary.foreground, size: 26),
              child: icon,
            ),
          ),
        ?leading,
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                style: theme.text(lineHeight: 22, weight: FontWeight.w700),
              ),
              if (description case final description?)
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
        if (trailing case final trailing?)
          IconTheme.merge(
            data: IconThemeData(color: colors.mutedForeground, size: 24),
            child: DefaultTextStyle.merge(
              style: theme.text(
                weight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
              child: trailing,
            ),
          ),
      ],
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: footer == null
            ? row
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [row, footer!],
              ),
      ),
    );

    if (variant == SquishItemVariant.outline) {
      if (onPressed != null) {
        return SquishPressable(
          onPressed: onPressed,
          color: colors.card,
          hoverColor: colors.muted,
          edgeColor: colors.border,
          borderColor: colors.border,
          child: content,
        );
      }
      return SquishSurface(
        color: colors.card,
        edgeColor: colors.border,
        borderColor: colors.border,
        radius: theme.radius,
        depth: theme.depth,
        child: content,
      );
    }

    final muted = variant == SquishItemVariant.muted;
    Widget flat(Color? color) => DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(theme.radius),
      ),
      child: content,
    );
    if (onPressed == null) return flat(muted ? colors.muted : null);
    return PressDetector(
      onPressed: onPressed,
      button: true,
      builder: (context, state) => flat(
        state.down || state.focused || (state.hovered && muted)
            ? colors.secondary.color
            : state.hovered || muted
            ? colors.muted
            : null,
      ),
    );
  }
}

/// Puts rows on one card, with lines between them.
///
/// ```dart
/// SquishItemGroup(
///   title: 'Account',
///   children: [
///     SquishItem(title: 'Name', trailing: Text('Sari')),
///     SquishItem(title: 'Email', trailing: Text('sari@example.com')),
///   ],
/// )
/// ```
class SquishItemGroup extends StatelessWidget {
  /// Creates a group.
  const SquishItemGroup({super.key, this.title, required this.children});

  /// Above the card.
  final String? title;

  /// Usually a few of [SquishItem].
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.text(
                  size: 14,
                  lineHeight: 20,
                  weight: FontWeight.w700,
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ),
        PopupPanel(
          radius: theme.radius * 1.35,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0)
                  Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    color: colors.border,
                  ),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

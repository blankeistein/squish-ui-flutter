import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'pressable.dart';
import 'theme.dart';

/// The look of a [SquishButton].
enum SquishButtonVariant {
  /// Your colour, for the main action.
  primary,

  /// The contrasting second colour.
  pop,

  /// A quiet colour.
  secondary,

  /// An outline.
  outline,

  /// For something that deletes or breaks.
  destructive,

  /// No depth, for small actions that should not stand out.
  ghost,
}

/// The size of a [SquishButton].
enum SquishButtonSize {
  /// 36 pixels high. On phones it still reacts to touch in 48 by 48 pixels.
  small(36, 20, 14, 8, 20, 20),

  /// 48 pixels high.
  medium(48, 28, 16, 10, 22, 26),

  /// 56 pixels high.
  large(56, 40, 18, 12, 26, 30);

  const SquishButtonSize(
    this._height,
    this._padding,
    this._text,
    this._gap,
    this._icon,
    this._onlyIcon,
  );

  final double _height;
  final double _padding;
  final double _text;
  final double _gap;
  final double _icon;
  final double _onlyIcon;
}

/// A keycap that drops when pressed and springs back.
///
/// ```dart
/// SquishButton(onPressed: start, child: const Text('Get started'))
/// ```
class SquishButton extends StatelessWidget {
  /// Creates a button. It is disabled when [onPressed] is null.
  const SquishButton({
    super.key,
    required this.onPressed,
    this.variant = SquishButtonVariant.primary,
    this.size = SquishButtonSize.medium,
    this.leading,
    this.trailing,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required Widget this.child,
  });

  /// Creates a square button with only an icon. [semanticLabel] says what it
  /// does, for people who use a screen reader.
  const SquishButton.icon({
    super.key,
    required this.onPressed,
    this.variant = SquishButtonVariant.primary,
    this.size = SquishButtonSize.medium,
    required Widget icon,
    required String this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : leading = icon,
       trailing = null,
       child = null;

  /// Called when the button is pressed.
  final VoidCallback? onPressed;

  /// The look.
  final SquishButtonVariant variant;

  /// The size.
  final SquishButtonSize size;

  /// Before the [child], usually an [Icon].
  final Widget? leading;

  /// After the [child], usually an [Icon].
  final Widget? trailing;

  /// What a screen reader says, when the text inside is not enough.
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// The label, usually a [Text]. Null for [SquishButton.icon].
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final onlyIcon = child == null;
    final ghost = variant == SquishButtonVariant.ghost;
    final outline = variant == SquishButtonVariant.outline;

    final fill = switch (variant) {
      SquishButtonVariant.primary => colors.primary,
      SquishButtonVariant.pop => colors.pop,
      SquishButtonVariant.secondary => colors.secondary,
      SquishButtonVariant.destructive => colors.destructive,
      SquishButtonVariant.outline => SquishFill(
        color: colors.card,
        foreground: colors.foreground,
        edge: colors.border,
      ),
      SquishButtonVariant.ghost => SquishFill(
        color: colors.muted.withValues(alpha: 0),
        foreground: colors.foreground,
        edge: colors.muted.withValues(alpha: 0),
      ),
    };

    // Rows of buttons line up when a ghost button keeps room for the edge.
    final height = size._height + theme.depth;
    final width = onlyIcon ? size._height + theme.depth : 0.0;
    final phone = switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    double missing(double length) =>
        phone && length < 48 ? (48 - length) / 2 : 0;

    return SquishPressable(
      onPressed: onPressed,
      color: fill.color,
      edgeColor: fill.edge,
      borderColor: outline ? colors.border : null,
      hoverColor: ghost || outline ? colors.muted : _brighter(fill.color),
      pressedColor: ghost ? colors.secondary.color : null,
      depth: ghost ? 0 : null,
      touchPadding:
          EdgeInsets.symmetric(
            vertical: missing(height),
            horizontal: onlyIcon ? missing(width) : 0,
          ) +
          EdgeInsets.only(bottom: ghost ? theme.depth : 0),
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      autofocus: autofocus,
      child: ConstrainedBox(
        // Only a minimum: it grows when someone uses larger text.
        constraints: BoxConstraints(minHeight: size._height, minWidth: width),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: onlyIcon
                ? EdgeInsets.zero
                : EdgeInsets.symmetric(horizontal: size._padding, vertical: 4),
            child: IconTheme.merge(
              data: IconThemeData(
                color: fill.foreground,
                size: onlyIcon ? size._onlyIcon : size._icon,
              ),
              child: DefaultTextStyle.merge(
                style: theme.text(
                  size: size._text,
                  lineHeight: size._text * 1.4,
                  weight: FontWeight.w700,
                  color: fill.foreground,
                ),
                textAlign: TextAlign.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: size._gap,
                  children: [
                    ?leading,
                    if (child case final child?) Flexible(child: child),
                    ?trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Color _brighter(Color color) => Color.from(
    alpha: color.a,
    red: (color.r * 1.05).clamp(0, 1),
    green: (color.g * 1.05).clamp(0, 1),
    blue: (color.b * 1.05).clamp(0, 1),
  );
}

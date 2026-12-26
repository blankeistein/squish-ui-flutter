import 'package:flutter/widgets.dart';

import 'loading.dart';
import 'palette.dart' show tone;
import 'pressable.dart';
import 'theme.dart';

/// The look of a [SquishBubble].
enum SquishBubbleVariant {
  /// Your colour, for whoever is holding the phone.
  primary,

  /// A quiet colour.
  secondary,

  /// White with an outline, for the others.
  outline,

  /// Something that was not sent.
  error,
}

/// Tells a bubble which side it is on.
class _Side extends InheritedWidget {
  const _Side({required this.mine, required this.last, required super.child});

  final bool mine;
  final bool last;

  @override
  bool updateShouldNotify(_Side old) => mine != old.mine || last != old.last;
}

/// Something that someone says. The corner next to who says it is sharper.
///
/// ```dart
/// SquishBubble(mine: true, child: const Text('On my way!'))
/// ```
class SquishBubble extends StatelessWidget {
  /// Creates a bubble. In a [SquishMessage] it knows its side by itself.
  const SquishBubble({
    super.key,
    this.mine,
    this.variant,
    this.reactions,
    this.onPressed,
    required this.child,
  });

  /// Whether it is from whoever holds the phone.
  final bool? mine;

  /// The look. By default your colour for [mine], and white for the others.
  final SquishBubbleVariant? variant;

  /// In a small pill over the edge, such as a heart with a number.
  final Widget? reactions;

  /// Turns it into a key, for an answer to choose.
  final VoidCallback? onPressed;

  /// Usually a [Text].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final dark = colors.isDark;
    final side = context.dependOnInheritedWidgetOfExactType<_Side>();
    final mine = this.mine ?? side?.mine ?? false;

    Color shade(Color color, double lightness, double strength) => Color(
      0xff000000 | tone(color.toARGB32() & 0xffffff, lightness, strength),
    );
    final primary = colors.primary.color;
    final error = colors.destructive.color;
    final (color, text, line) = switch (variant ??
        (mine ? SquishBubbleVariant.primary : SquishBubbleVariant.outline)) {
      // Always bright with dark text, so a long message reads well.
      SquishBubbleVariant.primary => (
        dark ? shade(primary, 0.84, 0.8) : shade(primary, 0.88, 0.65),
        shade(primary, 0.26, 0.3),
        null,
      ),
      SquishBubbleVariant.secondary => (
        colors.secondary.color,
        colors.foreground,
        null,
      ),
      SquishBubbleVariant.outline => (
        colors.card,
        colors.foreground,
        colors.border,
      ),
      SquishBubbleVariant.error => (
        dark ? shade(error, 0.3, 0.4) : shade(error, 0.94, 0.2),
        colors.foreground,
        error,
      ),
    };

    final round = (theme.radius * 1.2).clamp(0.0, 26.0);
    final sharp = side?.last ?? true ? theme.radius * 0.3 : round;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: DefaultTextStyle.merge(
        style: theme.text(
          weight: onPressed == null ? FontWeight.w500 : FontWeight.w700,
          color: text,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: text, size: 22),
          child: child,
        ),
      ),
    );

    Widget bubble = onPressed == null
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              border: line == null ? null : Border.all(width: 2, color: line),
              borderRadius: BorderRadiusDirectional.only(
                topStart: Radius.circular(round),
                topEnd: Radius.circular(round),
                bottomStart: Radius.circular(mine ? round : sharp),
                bottomEnd: Radius.circular(mine ? sharp : round),
              ),
            ),
            child: content,
          )
        : SquishPressable(
            onPressed: onPressed,
            color: color,
            edgeColor:
                line ?? Color.lerp(color, const Color(0xff000000), 0.18)!,
            borderColor: line,
            hoverColor: Color.lerp(color, const Color(0xff000000), 0.03),
            radius: round,
            child: content,
          );

    if (reactions case final reactions?) {
      bubble = Stack(
        children: [
          Padding(padding: const EdgeInsets.only(bottom: 18), child: bubble),
          PositionedDirectional(
            bottom: 0,
            start: mine ? 12 : null,
            end: mine ? null : 12,
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.card,
                border: Border.all(width: 2, color: colors.border),
                borderRadius: BorderRadius.circular(15),
              ),
              child: DefaultTextStyle.merge(
                style: theme.text(
                  size: 14,
                  lineHeight: 18,
                  weight: FontWeight.w700,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(color: colors.foreground, size: 16),
                  child: reactions,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final aligned = LayoutBuilder(
      builder: (context, box) => Align(
        alignment: mine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: box.maxWidth * 0.86),
          child: bubble,
        ),
      ),
    );
    return aligned;
  }
}

/// One or more bubbles of one person, with their picture and name.
///
/// ```dart
/// SquishMessage(
///   avatar: const SquishAvatar(name: 'Budi'),
///   name: 'Budi',
///   footer: '09:41',
///   children: const [
///     SquishBubble(child: Text('Hi!')),
///     SquishBubble(child: Text('Are you there?')),
///   ],
/// )
/// ```
class SquishMessage extends StatelessWidget {
  /// Creates a message, as wide as it can be.
  const SquishMessage({
    super.key,
    this.mine = false,
    this.avatar,
    this.name,
    this.footer,
    required this.children,
  });

  /// Whether it is from whoever holds the phone. Then it goes to the other side.
  final bool mine;

  /// Next to the last bubble, usually a [SquishAvatar].
  final Widget? avatar;

  /// Above the bubbles.
  final String? name;

  /// Below the bubbles, such as the time.
  final String? footer;

  /// The bubbles, from first to last.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final small = theme.text(
      size: 14,
      lineHeight: 20,
      weight: FontWeight.w700,
      color: theme.colors.mutedForeground,
    );
    final side = mine ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          textDirection: mine ? _other(context) : null,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 12,
          children: [
            ?avatar,
            Expanded(
              child: Directionality(
                textDirection: Directionality.of(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: side,
                  spacing: 6,
                  children: [
                    if (name case final name?)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(name, style: small),
                      ),
                    for (final (i, child) in children.indexed)
                      _Side(
                        mine: mine,
                        last: i == children.length - 1,
                        child: child,
                      ),
                    if (footer case final footer? when avatar == null)
                      _footer(footer, small),
                  ],
                ),
              ),
            ),
          ],
        ),
        // Below the row, so the picture stays next to the last bubble.
        if (footer case final footer? when avatar != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6, start: 60),
            child: Align(
              alignment: mine
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: _footer(footer, small),
            ),
          ),
      ],
    );
  }

  Widget _footer(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Text(text, style: style.copyWith(fontWeight: FontWeight.w500)),
  );

  static TextDirection _other(BuildContext context) =>
      Directionality.of(context) == TextDirection.ltr
      ? TextDirection.rtl
      : TextDirection.ltr;
}

/// A bubble with hopping dots, while someone writes a message.
///
/// ```dart
/// const SquishMessage(children: [SquishTypingBubble()])
/// ```
class SquishTypingBubble extends StatelessWidget {
  /// Creates the dots.
  const SquishTypingBubble({super.key, this.mine, this.semanticLabel});

  /// Whether it is on the side of whoever holds the phone.
  final bool? mine;

  /// What a screen reader says. "Is typing" by default.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: SquishBubble(
        mine: mine,
        child: SquishSpinner(
          size: 28,
          color: theme.colors.mutedForeground,
          semanticLabel: semanticLabel ?? theme.words.typing,
        ),
      ),
    );
  }
}

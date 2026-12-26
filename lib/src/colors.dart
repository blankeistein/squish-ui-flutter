import 'dart:ui' show Brightness, Color;

import 'package:flutter/foundation.dart';

import 'palette.dart';

export 'palette.dart' show SquishLabel;

/// The three colours of something with depth: its face, what is written on it,
/// and the darker side below it.
@immutable
class SquishFill {
  /// Creates a fill. To make your own button colour, pick an [edge] that is the
  /// same hue as [color], but darker.
  const SquishFill({
    required this.color,
    required this.foreground,
    required this.edge,
  });

  /// The face.
  final Color color;

  /// Text and icons on the face.
  final Color foreground;

  /// The side below the face.
  final Color edge;

  @override
  bool operator ==(Object other) =>
      other is SquishFill &&
      other.color == color &&
      other.foreground == foreground &&
      other.edge == edge;

  @override
  int get hashCode => Object.hash(color, foreground, edge);
}

/// Every colour of a theme, made from one seed colour, or from two.
@immutable
class SquishColors {
  /// Makes all colours from [seed].
  ///
  /// The second colour, [pop], contrasts with it. Give [secondary] to choose that
  /// one too. It then also tints the pale [SquishColors.secondary].
  ///
  /// Text always has a contrast of at least 4.5:1 with what is behind it. With
  /// [SquishLabel.auto] that is also true for the labels on coloured fills.
  factory SquishColors.fromSeed(
    Color seed, {
    Color? secondary,
    Brightness brightness = Brightness.light,
    SquishLabel label = SquishLabel.white,
  }) {
    int hex(Color color) => color.toARGB32() & 0xffffff;
    final second = secondary == null ? null : hex(secondary);
    final key = (hex(seed), second, brightness, label);
    // Making a palette takes a few milliseconds, so keep the latest ones.
    final known = _cache.remove(key);
    if (known == null && _cache.length >= 16) _cache.remove(_cache.keys.first);
    return _cache[key] =
        known ??
        SquishColors._(
          generateTokens(
            key.$1,
            secondary: second,
            dark: brightness == Brightness.dark,
            label: label,
          ),
          brightness,
        );
  }

  SquishColors._(Tokens tokens, this.brightness)
    : background = _color(tokens, 'background'),
      foreground = _color(tokens, 'foreground'),
      card = _color(tokens, 'card'),
      primary = _fill(tokens, 'primary'),
      primaryText = _color(tokens, 'primary-text'),
      pop = _fill(tokens, 'pop'),
      secondary = _fill(tokens, 'secondary'),
      muted = _color(tokens, 'muted'),
      mutedForeground = _color(tokens, 'muted-foreground'),
      destructive = _fill(tokens, 'destructive'),
      destructiveText = _color(tokens, 'destructive-text'),
      success = _fill(tokens, 'success'),
      warning = _fill(tokens, 'warning'),
      border = _color(tokens, 'border'),
      input = _color(tokens, 'input'),
      off = _color(tokens, 'off'),
      ring = _color(tokens, 'ring'),
      chart = List.unmodifiable([
        for (var i = 1; i <= 5; i++) _color(tokens, 'chart-$i'),
      ]);

  static final _cache = <(int, int?, Brightness, SquishLabel), SquishColors>{};

  static Color _color(Tokens tokens, String name) =>
      Color(0xff000000 | tokens[name]!);

  static SquishFill _fill(Tokens tokens, String name) => SquishFill(
    color: _color(tokens, name),
    foreground: _color(tokens, '$name-foreground'),
    edge: _color(tokens, '$name-edge'),
  );

  /// Whether these are for light or dark mode.
  final Brightness brightness;

  /// Whether these are for dark mode.
  bool get isDark => brightness == Brightness.dark;

  /// The page.
  final Color background;

  /// Text on the page and on cards.
  final Color foreground;

  /// Raised surfaces.
  final Color card;

  /// Your colour.
  final SquishFill primary;

  /// Your colour, made readable as text on the page.
  final Color primaryText;

  /// Your second colour, or one that contrasts with yours.
  final SquishFill pop;

  /// Quiet controls, in a pale version of [pop].
  final SquishFill secondary;

  /// A soft background, for example while hovering.
  final Color muted;

  /// Less important text.
  final Color mutedForeground;

  /// Something that deletes or breaks.
  final SquishFill destructive;

  /// Error text on the page.
  final Color destructiveText;

  /// Something went well.
  final SquishFill success;

  /// Something needs attention.
  final SquishFill warning;

  /// The outline and the edge of cards and outlined buttons.
  final Color border;

  /// The bright outline of controls such as text fields.
  final Color input;

  /// A switch that is off. Quieter than [input], or it would look switched on.
  final Color off;

  /// The ring around what has the keyboard focus.
  final Color ring;

  /// Five colours for charts that are easy to tell apart.
  final List<Color> chart;
}

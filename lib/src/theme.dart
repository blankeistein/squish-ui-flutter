import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'words.dart';

/// The colour that Squish UI ships with.
const Color squishMango = Color(0xffffb01f);

/// How Squish widgets look and feel.
@immutable
class SquishThemeData {
  /// Creates a theme from colours you already have. Most apps want
  /// [SquishThemeData.fromSeed].
  const SquishThemeData({
    required this.colors,
    this.radius = 18,
    this.depth = 5,
    this.fontFamily = 'packages/squish_ui/MPLUSRounded1c',
    this.haptics = true,
    this.words = const SquishWords(),
  }) : assert(radius >= 0),
       assert(depth >= 0);

  /// Creates a theme from one colour, or from two.
  ///
  /// Without a [secondary] colour it uses one that contrasts with [seed].
  factory SquishThemeData.fromSeed({
    Color seed = squishMango,
    Color? secondary,
    Brightness brightness = Brightness.light,
    SquishLabel label = SquishLabel.white,
    double radius = 18,
    double depth = 5,
    String? fontFamily = 'packages/squish_ui/MPLUSRounded1c',
    bool haptics = true,
    SquishWords words = const SquishWords(),
  }) => SquishThemeData(
    colors: SquishColors.fromSeed(
      seed,
      secondary: secondary,
      brightness: brightness,
      label: label,
    ),
    radius: radius,
    depth: depth,
    fontFamily: fontFamily,
    haptics: haptics,
    words: words,
  );

  /// Every colour.
  final SquishColors colors;

  /// The roundness of buttons. Cards are a little rounder.
  final double radius;

  /// How far a control drops when pressed, which is also the height of its edge.
  final double depth;

  /// The depth of small controls, such as a checkbox.
  double get smallDepth => depth * 0.6;

  /// The font of all Squish widgets, or null for the one of your app.
  final String? fontFamily;

  /// Whether a tap gives a short vibration on phones.
  final bool haptics;

  /// The few words that widgets say by themselves, and how they write dates.
  final SquishWords words;

  /// A copy with some values replaced.
  SquishThemeData copyWith({
    SquishColors? colors,
    double? radius,
    double? depth,
    String? fontFamily,
    bool? haptics,
    SquishWords? words,
  }) => SquishThemeData(
    colors: colors ?? this.colors,
    radius: radius ?? this.radius,
    depth: depth ?? this.depth,
    fontFamily: fontFamily ?? this.fontFamily,
    haptics: haptics ?? this.haptics,
    words: words ?? this.words,
  );

  /// A text style in the font of this theme. [size] and [lineHeight] are in
  /// logical pixels.
  TextStyle text({
    double size = 16,
    double lineHeight = 24,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    height: lineHeight / size,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: weight,
    letterSpacing: 0,
    color: color ?? colors.foreground,
    decoration: TextDecoration.none,
  );

  @override
  bool operator ==(Object other) =>
      other is SquishThemeData &&
      identical(other.colors, colors) &&
      other.radius == radius &&
      other.depth == depth &&
      other.fontFamily == fontFamily &&
      other.haptics == haptics &&
      other.words == words;

  @override
  int get hashCode =>
      Object.hash(colors, radius, depth, fontFamily, haptics, words);
}

/// Gives a [SquishThemeData] to the widgets below it.
///
/// Put it above your navigator, so dialogs get it too:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => SquishTheme(
///     data: SquishThemeData.fromSeed(
///       seed: const Color(0xff2f6bff),
///       brightness: MediaQuery.platformBrightnessOf(context),
///     ),
///     child: child!,
///   ),
/// )
/// ```
class SquishTheme extends InheritedTheme {
  /// Creates a theme for [child].
  const SquishTheme({super.key, required this.data, required super.child});

  /// The theme.
  final SquishThemeData data;

  /// The nearest theme. Without one this is the standard theme, in light or dark
  /// mode like the phone.
  static SquishThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SquishTheme>()?.data ??
      SquishThemeData.fromSeed(
        brightness:
            MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light,
      );

  @override
  Widget wrap(BuildContext context, Widget child) =>
      SquishTheme(data: data, child: child);

  @override
  bool updateShouldNotify(SquishTheme oldWidget) => data != oldWidget.data;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty('data', data));
  }
}

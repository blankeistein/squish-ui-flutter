/// The palette engine of Squish UI: one seed colour in, and a second one if you
/// like, a full light and dark token set out.
///
/// A port of `lib/palette.ts` in blankeistein/squish-ui. Both must give the same
/// colours for the same seed, which `test/palette_test.dart` checks. Change them
/// together.
library;

import 'dart:math' as math;

/// Which text goes on a coloured fill.
enum SquishLabel {
  /// Always white. Looks the most playful, and leaves your colour untouched.
  white,

  /// White or dark, whichever reaches a contrast of 4.5:1.
  auto,
}

/// Colours by their name on the web, such as `primary-edge`, as 0xRRGGBB.
typedef Tokens = Map<String, int>;

typedef _Rgb = (double, double, double);
typedef _Lab = (double, double, double);

class _Oklch {
  const _Oklch(this.l, this.c, this.h);

  final double l;
  final double c;
  final double h;

  _Oklch withL(double l) => _Oklch(l, c, h);
}

double _toLinear(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _toGamma(double v) =>
    v <= 0.0031308 ? v * 12.92 : 1.055 * math.pow(v, 1 / 2.4) - 0.055;

double _cbrt(double v) => math.pow(v, 1 / 3).toDouble();
double _cube(double v) => v * v * v;

_Rgb _linear(int hex) => (
  _toLinear((hex >> 16 & 0xff) / 255),
  _toLinear((hex >> 8 & 0xff) / 255),
  _toLinear((hex & 0xff) / 255),
);

/// Mixes a colour with black, so that [part] of its lightness is left. It keeps
/// its hue, like `color-mix(in oklab, …)` on the web.
int darken(int hex, double part) {
  final (r, g, b) = _linear(hex);
  int channel(double v) => (_toGamma(v * _cube(part)) * 255).round();
  return channel(r) << 16 | channel(g) << 8 | channel(b);
}

/// The same hue at lightness [l], with [part] of its strength.
int tone(int hex, double l, double part) {
  final color = _toOklch(hex);
  return _toHex(_Oklch(l, color.c * part, color.h));
}

_Lab _toLab(_Rgb rgb) {
  final (r, g, b) = rgb;
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
  );
}

_Oklch _toOklch(int hex) {
  final (l, a, b) = _toLab(_linear(hex));
  return _Oklch(
    l,
    math.sqrt(a * a + b * b),
    (math.atan2(b, a) * 180 / math.pi + 360) % 360,
  );
}

_Rgb _oklchToLinear(double l, double c, double h) {
  final a = c * math.cos(h * math.pi / 180);
  final b = c * math.sin(h * math.pi / 180);
  final lc = _cube(l + 0.3963377774 * a + 0.2158037573 * b);
  final mc = _cube(l - 0.1055613458 * a - 0.0638541728 * b);
  final sc = _cube(l - 0.0894841775 * a - 1.291485548 * b);
  return (
    4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc,
    -1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc,
    -0.0041960863 * lc - 0.7034186147 * mc + 1.707614701 * sc,
  );
}

/// Lowers the chroma until the colour fits in sRGB.
int _toHex(_Oklch color) {
  final l = color.l.clamp(0.0, 1.0);
  var c = color.c;
  var rgb = _oklchToLinear(l, c, color.h);
  bool outside(double v) => v < -0.0005 || v > 1.0005;
  while (c > 0 && (outside(rgb.$1) || outside(rgb.$2) || outside(rgb.$3))) {
    c = math.max(0, c - 0.004);
    rgb = _oklchToLinear(l, c, color.h);
  }
  int channel(double v) => (_toGamma(v.clamp(0.0, 1.0)) * 255).round();
  return channel(rgb.$1) << 16 | channel(rgb.$2) << 8 | channel(rgb.$3);
}

double _luminance(int hex) {
  final (r, g, b) = _linear(hex);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// The WCAG contrast ratio between two colours, from 1 to 21.
double contrast(int a, int b) {
  final x = _luminance(a);
  final y = _luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// Moves the lightness in one direction until every surface has enough contrast.
int _ensure(_Oklch color, List<int> surfaces, double ratio, double step) {
  var next = color;
  var hex = _toHex(next);
  while (surfaces.any((s) => contrast(hex, s) < ratio) &&
      next.l > 0 &&
      next.l < 1) {
    next = next.withL((next.l + step).clamp(0.0, 1.0));
    hex = _toHex(next);
  }
  return hex;
}

const _white = 0xffffff;

int _textOn(int fill, double h) {
  if (contrast(fill, _white) >= 4.5) return _white;
  return _ensure(_Oklch(0.27, 0.06, h), [fill], 4.5, -0.01);
}

Tokens _fill(String name, _Oklch input, SquishLabel label) {
  var color = input;
  var base = _toHex(color);
  if (label == SquishLabel.auto && contrast(base, _white) >= 3.4) {
    while (contrast(base, _white) < 4.5) {
      color = color.withL(color.l - 0.005);
      base = _toHex(color);
    }
  }
  return {
    name: base,
    '$name-foreground': label == SquishLabel.white
        ? _white
        : _textOn(base, color.h),
    '$name-edge': _toHex(color.withL(color.l - 0.14)),
  };
}

// How red-green colour blind people see a colour (Machado et al., 2009).
const _colourBlind = [
  [
    0.152286,
    1.052583,
    -0.204868,
    0.114503,
    0.786281,
    0.099216,
    -0.003882,
    -0.048116,
    1.051998,
  ],
  [
    0.367322,
    0.860646,
    -0.227968,
    0.280085,
    0.672501,
    0.047413,
    -0.01182,
    0.04294,
    0.968881,
  ],
];

/// A colour with full colour vision, then with each kind of colour blindness.
List<_Lab> _views(int hex) {
  final (r, g, b) = _linear(hex);
  double row(List<double> m, int i) =>
      (m[i] * r + m[i + 1] * g + m[i + 2] * b).clamp(0.0, 1.0);
  return [
    _toLab((r, g, b)),
    for (final m in _colourBlind) _toLab((row(m, 0), row(m, 3), row(m, 6))),
  ];
}

/// How far apart two colours look, for full colour vision and at worst.
(double full, double blind) _apart(List<_Lab> a, List<_Lab> b) {
  double distance(int i) {
    final x = (a[i].$1 - b[i].$1) * 100;
    final y = (a[i].$2 - b[i].$2) * 100;
    final z = (a[i].$3 - b[i].$3) * 100;
    return math.sqrt(x * x + y * y + z * z);
  }

  return (distance(0), math.min(distance(1), distance(2)));
}

class _Candidate {
  _Candidate(double l, this.h) : hex = _toHex(_Oklch(l, 0.2, h)) {
    final actual = _toOklch(hex);
    this.l = actual.l;
    c = actual.c;
    views = _views(hex);
  }

  final double h;
  final int hex;
  late final double l;
  late final double c;
  late final List<_Lab> views;
}

List<_Candidate> _candidates(List<double> levels) => [
  for (final l in levels)
    for (var h = 0.0; h < 360; h += 15)
      // Dark yellow is brown, which looks out of place here.
      if (l >= 0.74 || h < 48 || h > 135) _Candidate(l, h),
];

final _lightSeries = _candidates([0.52, 0.58, 0.63, 0.68, 0.74]);
final _darkSeries = _candidates([0.56, 0.62, 0.68, 0.74]);

/// Up to five colours for a chart that are easy to tell apart, above all from
/// their neighbour, also for colour blind people.
Tokens _series(int first, double popHue, List<_Candidate> options) {
  final picked = [first];
  final views = [_views(first)];
  while (picked.length < 5) {
    var best = options.first;
    var top = double.negativeInfinity;
    for (final option in options) {
      var distance = double.infinity;
      for (var i = 0; i < views.length; i++) {
        final (full, blind) = _apart(option.views, views[i]);
        final neighbour = i == views.length - 1;
        distance = math.min(
          distance,
          math.min(full / 17, blind / (neighbour ? 9 : 6)),
        );
      }
      final offPop = ((option.h - popHue + 540) % 360 - 180).abs();
      final score =
          // Past this distance, further apart is no longer better.
          math.min(distance, 1) * 20 +
          option.c * 10 -
          (option.l - 0.68).abs() * 10 -
          (picked.length == 1 ? offPop / 30 : 0);
      if (score > top) {
        best = option;
        top = score;
      }
    }
    picked.add(best.hex);
    views.add(best.views);
  }
  return {for (var i = 0; i < 5; i++) 'chart-${i + 1}': picked[i]};
}

bool _isGrey(_Oklch color) => color.c < 0.03;

_Oklch _readSeed(int hex) {
  final raw = _toOklch(hex);
  // Very dark seeds are lightened, or there is no room for a darker edge.
  return raw.withL(math.max(raw.l, 0.45));
}

/// Every token for [seed], which is 0xRRGGBB.
///
/// Without [secondary] the second colour contrasts with the seed. With one it is
/// used for `pop`, and tints `secondary`.
Tokens generateTokens(
  int seed, {
  int? secondary,
  required bool dark,
  SquishLabel label = SquishLabel.white,
}) {
  final color = _readSeed(seed);
  final second = secondary == null ? null : _readSeed(secondary);
  final grey = _isGrey(color);
  final popHue = second != null && !_isGrey(second)
      ? second.h
      : (color.h + 170) % 360;
  // Neutrals take the cooler of the two hues: warm ones turn muddy when dark.
  double toCool(double h) => ((h - 255 + 540) % 360 - 180).abs();
  final neutralHue = toCool(color.h) < toCool(popHue) ? color.h : popHue;
  _Oklch tint(double l, double c) => _Oklch(l, grey ? 0 : c, neutralHue);
  // Dark yellow is brown, so those keep the tint of the page in dark mode.
  final muddy =
      dark &&
      second != null &&
      !_isGrey(second) &&
      second.h >= 48 &&
      second.h <= 135;
  _Oklch paleSecond(double l, double c, _Oklch automatic) =>
      second == null || muddy
      ? automatic
      : _Oklch(l, _isGrey(second) ? 0 : c, second.h);
  T pick<T>(T light, T darkValue) => dark ? darkValue : light;

  const danger = _Oklch(0.57, 0.21, 25);
  // The lightness step that moves a colour away from the page.
  final away = pick(-0.01, 0.01);
  final background = _toHex(pick(tint(0.965, 0.024), tint(0.21, 0.035)));
  final card = _toHex(pick(tint(0.995, 0.004), tint(0.27, 0.042)));
  final foreground = _toHex(pick(tint(0.27, 0.055), tint(0.96, 0.014)));
  final muted = _toHex(pick(tint(0.93, 0.03), tint(0.31, 0.045)));
  final pale = _toHex(
    pick(
      paleSecond(0.91, 0.07, tint(0.9, 0.045)),
      paleSecond(0.4, 0.07, tint(0.4, 0.06)),
    ),
  );
  final border = _toHex(pick(tint(0.85, 0.045), tint(0.38, 0.055)));
  // A chosen colour stays as it is, unless it would vanish against a dark page.
  _Oklch visible(_Oklch color) =>
      dark ? _toOklch(_ensure(color, [background, card], 3, away)) : color;
  final primary = visible(color);
  final pop = second == null ? _Oklch(0.68, 0.16, popHue) : visible(second);

  return {
    'background': background,
    'foreground': foreground,
    'card': card,
    'card-foreground': foreground,
    'card-edge': border,
    'popover': card,
    'popover-foreground': foreground,
    ..._fill('primary', primary, label),
    'primary-text': _ensure(color, [background, card, muted], 4.5, away),
    ..._fill('pop', pop, label),
    'secondary': pale,
    'secondary-foreground': foreground,
    'secondary-edge': _toHex(
      pick(
        paleSecond(0.78, 0.11, tint(0.77, 0.07)),
        paleSecond(0.3, 0.06, tint(0.3, 0.055)),
      ),
    ),
    'muted': muted,
    'muted-foreground': _ensure(
      pick(tint(0.5, 0.05), tint(0.75, 0.04)),
      [background, card, muted, pale],
      4.5,
      away,
    ),
    'accent': muted,
    'accent-foreground': foreground,
    ..._fill('destructive', danger, label),
    'destructive-text': _ensure(danger, [background, card, muted], 4.5, away),
    ..._fill('success', const _Oklch(0.64, 0.17, 150), label),
    ..._fill('warning', const _Oklch(0.7, 0.17, 55), label),
    'border': border,
    'input': _ensure(
      pick(tint(0.67, 0.15), tint(0.64, 0.13)),
      [background, card],
      3,
      away,
    ),
    'off': _ensure(
      pick(tint(0.68, 0.06), tint(0.55, 0.06)),
      [background, card],
      3,
      away,
    ),
    'ring': _ensure(color, [background, card], 3, away),
    // A very light seed would vanish against a light card.
    ..._series(
      _toHex(dark ? primary : primary.withL(math.min(primary.l, 0.82))),
      popHue,
      dark ? _darkSeries : _lightSeries,
    ),
  };
}

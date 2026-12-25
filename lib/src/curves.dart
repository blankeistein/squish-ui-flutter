import 'package:flutter/animation.dart';

/// The springs of Squish UI. They go past their end and settle.
abstract final class SquishCurves {
  /// For things that grow or slide, such as a progress bar.
  static const Curve squish = _Stops([
    (0, 0),
    (0.10, 0.45),
    (0.28, 1.14),
    (0.42, 1.05),
    (0.56, 0.97),
    (0.74, 1.01),
    (1, 1),
  ]);

  /// Springier, for the few pixels that a pressed control travels back up.
  static const Curve release = _Stops([
    (0, 0),
    (0.09, 0.62),
    (0.17, 1),
    (0.30, 1.3),
    (0.42, 1.12),
    (0.56, 0.92),
    (0.68, 0.98),
    (0.80, 1.03),
    (1, 1),
  ]);
}

/// Straight lines between points, like `linear()` in CSS.
class _Stops extends Curve {
  const _Stops(this.stops);

  final List<(double, double)> stops;

  @override
  double transformInternal(double t) {
    var i = 1;
    while (stops[i].$1 < t) {
      i++;
    }
    final (x0, y0) = stops[i - 1];
    final (x1, y1) = stops[i];
    return y0 + (y1 - y0) * (t - x0) / (x1 - x0);
  }
}

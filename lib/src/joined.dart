import 'package:flutter/widgets.dart';

/// Tells a key that it is joined to others, so only some corners are round.
class Joined extends InheritedWidget {
  /// Puts [corners] on the keys in [child].
  const Joined({super.key, required this.corners, required super.child});

  /// The corners at the outside of the row.
  final BorderRadius corners;

  /// The corners that apply to [context], or null when it stands alone.
  static BorderRadius? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Joined>()?.corners;

  /// The corners of key [index] out of [count].
  static BorderRadius at(
    int index,
    int count, {
    required double radius,
    required Axis axis,
    required TextDirection direction,
  }) {
    final round = Radius.circular(radius);
    final start = index == 0 ? round : Radius.zero;
    final end = index == count - 1 ? round : Radius.zero;
    return axis == Axis.vertical
        ? BorderRadius.vertical(top: start, bottom: end)
        : BorderRadiusDirectional.horizontal(
            start: start,
            end: end,
          ).resolve(direction);
  }

  @override
  bool updateShouldNotify(Joined oldWidget) => corners != oldWidget.corners;
}

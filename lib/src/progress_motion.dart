import 'dart:async';

import 'package:flutter/widgets.dart';

import 'curves.dart';

/// Moves the bar or the ring of something that shows how far it is.
mixin ProgressMotion<T extends StatefulWidget>
    on State<T>, TickerProviderStateMixin<T> {
  /// From 0 to 1, or null when nobody knows.
  double? get progress;

  late final _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  /// Goes round and round while [progress] is null.
  late final slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  /// Changes with every step of the movement.
  late final Listenable motion = Listenable.merge([_grow, slide]);

  late double _to = progress ?? 0;
  late double _from = _to;

  /// Whether someone turned animations off.
  bool isStill = false;

  /// What to show right now.
  double get shownProgress =>
      (_from + (_to - _from) * SquishCurves.squish.transform(_grow.value))
          .clamp(0.0, 1.0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
    final to = progress ?? 0;
    if (to == _to) return;
    // Start from where it is now, also halfway through a move.
    _from = shownProgress;
    _to = to;
    if (isStill) {
      _grow.value = 1;
    } else {
      unawaited(_grow.forward(from: 0));
    }
  }

  void _sync() {
    isStill = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final slides = progress == null && !isStill;
    if (slides && !slide.isAnimating) unawaited(slide.repeat());
    if (!slides && slide.isAnimating) slide.stop();
  }

  @override
  void dispose() {
    _grow.dispose();
    slide.dispose();
    super.dispose();
  }
}

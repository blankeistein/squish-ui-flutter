import 'dart:async';

import 'package:flutter/widgets.dart';

import 'curves.dart';

/// Springs its child up from small when [trigger] changes.
class PopIn extends StatefulWidget {
  /// Creates a spring. It stands still at first, unless [atFirst].
  const PopIn({
    super.key,
    required this.trigger,
    this.atFirst = false,
    this.from = 0,
    this.lift = 0,
    this.delay = 0,
    this.duration = const Duration(milliseconds: 500),
    required this.child,
  });

  /// Starts the spring when it changes.
  final Object? trigger;

  /// Whether it also springs when it appears.
  final bool atFirst;

  /// The size it starts with, where 1 is its own size.
  final double from;

  /// How far below its place it starts.
  final double lift;

  /// The part of [duration] to wait before it starts.
  final double delay;

  /// How long it takes to settle.
  final Duration duration;

  /// What springs up.
  final Widget child;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.atFirst ? 0 : 1,
  );
  late final _spring = CurvedAnimation(
    parent: _controller,
    curve: Interval(widget.delay, 1, curve: SquishCurves.squish),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value == 0) _start();
  }

  @override
  void didUpdateWidget(PopIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _start();
  }

  void _start() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _spring.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _spring,
    builder: (context, child) => Transform.translate(
      offset: Offset(0, widget.lift * (1 - _spring.value)),
      child: Transform.scale(
        scale: widget.from + (1 - widget.from) * _spring.value,
        child: child,
      ),
    ),
    child: widget.child,
  );
}

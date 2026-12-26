import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'count_badge.dart';
import 'curves.dart';
import 'glyph.dart';
import 'theme.dart';

/// Takes a [SquishMessageList] to its end, for example after sending something.
class SquishMessageListController {
  _SquishMessageListState? _list;

  /// Whether the newest message is in sight.
  bool get isAtEnd => _list?._stuck ?? true;

  /// Goes to the newest message.
  void toEnd() => _list?._toEnd();
}

/// A conversation that starts at its newest message, and stays there when more
/// come in. Whoever is reading something older is left in peace, and gets a button
/// with the number of new messages.
///
/// ```dart
/// SquishMessageList(
///   children: [
///     for (final message in messages)
///       SquishMessage(
///         key: ValueKey(message.id),
///         mine: message.mine,
///         children: [SquishBubble(child: Text(message.text))],
///       ),
///   ],
/// )
/// ```
class SquishMessageList extends StatefulWidget {
  /// Creates a list. It fills its parent, so put it in an [Expanded] or give it a
  /// height.
  const SquishMessageList({
    super.key,
    required this.children,
    this.controller,
    this.onStart,
    this.spacing = 14,
    this.padding = const EdgeInsets.all(16),
  });

  /// The messages, with the newest one last. Only those in sight are drawn. Give
  /// them a key when you also add older ones at the start.
  final List<Widget> children;

  /// Goes to the end when you say so.
  final SquishMessageListController? controller;

  /// Called when someone gets near the oldest message, so you can add older ones.
  /// Leave it out when there are no more.
  final VoidCallback? onStart;

  /// The space between the messages.
  final double spacing;

  /// The space around them.
  final EdgeInsets padding;

  @override
  State<SquishMessageList> createState() => _SquishMessageListState();
}

// The list is upside down, with two parts. What was there first grows up from the
// middle, and what comes in later grows down from it. So nothing moves when there
// are more messages at either end.
class _SquishMessageListState extends State<SquishMessageList> {
  final _middle = GlobalKey();
  late final _scroll = _ListScroll(this);

  /// How many of the messages are above the middle.
  late int _older = widget.children.length;

  /// Whether to stay at the newest message.
  bool _stuck = true;

  /// Counts the ways to the end, as a new one stops the one before it.
  int _trip = 0;
  bool _gliding = false;

  /// How many messages came in out of sight.
  int _unseen = 0;

  /// How many were above the middle when [SquishMessageList.onStart] was called.
  int? _asked;

  @override
  void initState() {
    super.initState();
    widget.controller?._list = this;
  }

  @override
  void didUpdateWidget(SquishMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (oldWidget.controller?._list == this) {
        oldWidget.controller?._list = null;
      }
      widget.controller?._list = this;
    }

    final before = oldWidget.children;
    final now = widget.children;
    if (before.isEmpty || now.isEmpty) {
      _older = now.length;
      _stuck = true;
      _unseen = 0;
      return;
    }

    // Finds the last one above the middle again, for when there are older ones.
    final newer = before.length - _older;
    var older = _older;
    if (older > 0 && older <= before.length) {
      if (before[older - 1].key case final key?) {
        final at = now.indexWhere((child) => child.key == key);
        if (at >= 0) older = at + 1;
      }
    }
    _older = math.min(older, now.length);

    final added = now.length - _older - newer;
    if (added <= 0) return;
    if (_stuck) {
      _glide();
    } else {
      _unseen += added;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._list == this) widget.controller?._list = null;
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    setState(() {
      _stuck = true;
      _unseen = 0;
    });
    _glide();
  }

  /// Moves to the end once the new messages have their size.
  void _glide() {
    final trip = ++_trip;
    _gliding = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || trip != _trip) return;
      if (_scroll.hasClients) {
        final position = _scroll.position;
        final far = position.pixels - position.minScrollExtent;
        final screen = position.viewportDimension;
        // Not past everything in between.
        if (far > screen * 2) {
          position.jumpTo(position.minScrollExtent + screen);
        }
        if (far > 0 &&
            !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
          await position.animateTo(
            position.minScrollExtent,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      }
      if (!mounted || trip != _trip || !_gliding) return;
      _gliding = false;
      if (_stuck && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.minScrollExtent);
      }
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      // A finger is stronger.
      _gliding = false;
      _trip++;
    }
    if (notification is ScrollUpdateNotification && !_gliding) {
      final stuck = metrics.pixels - metrics.minScrollExtent < 32;
      if (stuck != _stuck) {
        setState(() {
          _stuck = stuck;
          if (stuck) _unseen = 0;
        });
      }
    }
    _askMore(metrics);
    return false;
  }

  bool _onSize(ScrollMetricsNotification notification) {
    if (notification.depth == 0) _askMore(notification.metrics);
    return false;
  }

  void _askMore(ScrollMetrics metrics) {
    if (widget.onStart == null ||
        _older == _asked ||
        metrics.maxScrollExtent - metrics.pixels > 200) {
      return;
    }
    _asked = _older;
    // Not in the middle of a layout.
    scheduleMicrotask(() {
      if (mounted) widget.onStart?.call();
    });
  }

  /// How high the part above the middle is, as far as it is known.
  double get _olderHeight {
    final part = _middle.currentContext?.findRenderObject();
    return part is RenderSliver ? part.geometry?.scrollExtent ?? 0 : 0;
  }

  Widget _part(int count, int Function(int index) place) => SliverList(
    delegate: SliverChildBuilderDelegate((context, index) {
      final i = place(index);
      return Padding(
        key: switch (widget.children[i].key) {
          final key? => _Row(key),
          null => null,
        },
        padding: EdgeInsets.only(top: i == 0 ? 0 : widget.spacing),
        child: widget.children[i],
      );
    }, childCount: count),
  );

  @override
  Widget build(BuildContext context) {
    final padding = widget.padding;
    final sides = EdgeInsets.only(left: padding.left, right: padding.right);
    final older = _older;

    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onSize,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                controller: _scroll,
                reverse: true,
                center: _middle,
                slivers: [
                  SliverPadding(
                    padding: sides.copyWith(bottom: padding.bottom),
                    sliver: _part(
                      widget.children.length - older,
                      (index) => older + index,
                    ),
                  ),
                  SliverPadding(
                    key: _middle,
                    padding: sides.copyWith(top: padding.top),
                    sliver: _part(older, (index) => older - 1 - index),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 14,
          child: Center(
            child: _EndButton(
              shown: !_stuck,
              unseen: _unseen,
              onPressed: _toEnd,
            ),
          ),
        ),
      ],
    );
  }
}

/// The key of a message, for the space around it.
class _Row extends ValueKey<Key> {
  const _Row(super.value);
}

class _ListScroll extends ScrollController {
  _ListScroll(this._list);

  final _SquishMessageListState _list;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _ListPosition(
    list: _list,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _ListPosition extends ScrollPositionWithSingleContext {
  _ListPosition({
    required this.list,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final _SquishMessageListState list;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    // A short conversation does not scroll away from its end.
    final max = maxScrollExtent > 0
        ? maxScrollExtent
        : math.max(
            minScrollExtent,
            math.min(0.0, list._olderHeight - viewportDimension),
          );
    // Only when something changed size, or nobody could scroll away.
    final grew =
        !hasContentDimensions || minScrollExtent != this.minScrollExtent;
    if (grew && list._stuck && !list._gliding && pixels != minScrollExtent) {
      correctPixels(minScrollExtent);
      super.applyContentDimensions(minScrollExtent, max);
      return false;
    }
    return super.applyContentDimensions(minScrollExtent, max);
  }
}

/// Goes to the newest message.
class _EndButton extends StatelessWidget {
  const _EndButton({
    required this.shown,
    required this.unseen,
    required this.onPressed,
  });

  final bool shown;
  final int unseen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final words = SquishTheme.of(context).words;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final time = Duration(
      milliseconds: still
          ? 0
          : shown
          ? 320
          : 130,
    );
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: ExcludeSemantics(
          excluding: !shown,
          child: AnimatedOpacity(
            opacity: shown ? 1 : 0,
            duration: time * 0.5,
            child: AnimatedSlide(
              offset: Offset(0, shown ? 0 : 0.5),
              duration: time,
              curve: shown ? SquishCurves.release : Curves.easeOut,
              child: AnimatedScale(
                scale: shown ? 1 : 0.75,
                duration: time,
                curve: shown ? SquishCurves.release : Curves.easeOut,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SquishButton.icon(
                      variant: SquishButtonVariant.outline,
                      onPressed: onPressed,
                      icon: const GlyphIcon(Glyph.arrow),
                      semanticLabel: unseen == 0
                          ? words.newest
                          : '${words.newest}, $unseen ${words.newMessages}',
                    ),
                    if (unseen > 0)
                      PositionedDirectional(
                        end: -6,
                        top: -8,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: CountBadge(unseen > 99 ? '99+' : '$unseen'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

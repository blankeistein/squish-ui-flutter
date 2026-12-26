import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'glide.dart';
import 'glyph.dart';
import 'theme.dart';

/// Rows that you put in order. Drag the handle of a row, or use the arrow keys.
///
/// ```dart
/// SquishSortableList(
///   value: songs,
///   onChanged: (value) => setState(() => songs = value),
///   label: (song) => song.title,
/// )
/// ```
///
/// Every item is there once, as that is how the list knows which row is which.
class SquishSortableList<T extends Object> extends StatefulWidget {
  /// Creates a list. It cannot change when [onChanged] is null.
  const SquishSortableList({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.builder,
    this.semanticLabel,
  });

  /// The items, in order.
  final List<T> value;

  /// Called with all items in their new order, once a row is let go.
  final ValueChanged<List<T>>? onChanged;

  /// The name of an item, also for screen readers.
  final String Function(T item) label;

  /// What is on a row, next to the handle. The [label] by default.
  final Widget Function(BuildContext context, T item)? builder;

  /// What a screen reader calls the list.
  final String? semanticLabel;

  @override
  State<SquishSortableList<T>> createState() => _SquishSortableListState<T>();
}

class _SquishSortableListState<T extends Object>
    extends State<SquishSortableList<T>>
    with SingleTickerProviderStateMixin {
  /// How close to the edge of the screen a list starts to scroll.
  static const _edge = 56.0;

  final _column = GlobalKey<GlideColumnState>();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// The one you hold, and the last one, which stays on top while it settles.
  T? _held;
  T? _raised;

  // Read once: nothing changes place until you let go.
  List<({double top, double height})> _places = const [];
  int _from = 0;
  int _to = 0;
  double _by = 0;
  double _grabbedAt = 0;
  double _finger = 0;
  ScrollableState? _scroller;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didUpdateWidget(SquishSortableList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_held != null &&
        (widget.onChanged == null ||
            !listEquals(oldWidget.value, widget.value))) {
      _stop();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onEscape);
    _ticker.dispose();
    super.dispose();
  }

  double get _top => (_column.currentContext!.findRenderObject()! as RenderBox)
      .localToGlobal(Offset.zero)
      .dy;

  void _grab(T item, double y) {
    if (_held != null) return;
    _places = _column.currentState!.places;
    _from = _to = widget.value.indexOf(item);
    _by = 0;
    _finger = y;
    _grabbedAt = y - _top;
    _scroller = Scrollable.maybeOf(context, axis: Axis.vertical);
    HardwareKeyboard.instance.addHandler(_onEscape);
    if (SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    _last = Duration.zero;
    unawaited(_ticker.start());
    setState(() => _held = _raised = item);
  }

  bool _onEscape(KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.escape) return false;
    if (event is KeyDownEvent) setState(_stop);
    return true;
  }

  void _stop() {
    HardwareKeyboard.instance.removeHandler(_onEscape);
    _ticker.stop();
    _held = null;
  }

  void _drop() {
    if (_held == null) return;
    final item = _held!;
    final to = _to;
    setState(_stop);
    _move(item, to);
  }

  void _cancel() {
    if (_held != null) setState(_stop);
  }

  void _move(T item, int to) {
    final next = [...widget.value]
      ..remove(item)
      ..insert(to, item);
    if (!listEquals(next, widget.value)) widget.onChanged?.call(next);
  }

  void _step(T item, int to) {
    if (_held != null || to < 0 || to >= widget.value.length) return;
    _raised = item;
    _move(item, to);
  }

  // Every frame, so it also follows while the page scrolls below the finger.
  void _tick(Duration now) {
    final seconds = (now - _last).inMicroseconds / 1e6;
    _last = now;
    final first = _places.first;
    final last = _places.last;
    final own = _places[_from];

    // It goes no further than the first and the last place.
    final wanted = _finger - _top - _grabbedAt;
    final by = wanted.clamp(
      first.top - own.top - 8,
      last.top + last.height - own.top - own.height + 8,
    );
    if ((wanted - by).abs() < 1) _scroll(seconds);

    final start = own.top + by;
    final end = start + own.height;
    var to = _from;
    // Another row makes room as soon as you are over its middle.
    for (final (i, place) in _places.indexed) {
      final middle = place.top + place.height / 2;
      if (i < _from && start < middle) to = math.min(to, i);
      if (i > _from && end > middle) to = math.max(to, i);
    }
    if (by == _by && to == _to) return;
    if (to != _to && SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(() {
      _by = by;
      _to = to;
    });
  }

  void _scroll(double seconds) {
    final scroller = _scroller;
    if (scroller == null || !scroller.mounted) return;
    final box = scroller.context.findRenderObject()! as RenderBox;
    final view = box.localToGlobal(Offset.zero) & box.size;
    final past =
        math.min(_finger - view.top - _edge, 0.0) +
        math.max(_finger - view.bottom + _edge, 0.0);
    if (past == 0) return;
    final position = scroller.position;
    final reversed = position.axisDirection == AxisDirection.up;
    final to = (position.pixels + (reversed ? -past : past) * 12 * seconds)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (to != position.pixels) position.jumpTo(to);
  }

  /// How far each row is from its own place, while you hold one.
  List<double> get _shifts {
    final gap = _from + 1 < _places.length
        ? _places[_from + 1].top - _places[_from].top
        : _from > 0
        ? _places[_from].top +
              _places[_from].height -
              _places[_from - 1].top -
              _places[_from - 1].height
        : 0.0;
    return [
      for (var i = 0; i < _places.length; i++)
        if (i == _from)
          _by
        else if (i > _from && i <= _to)
          -gap
        else if (i < _from && i >= _to)
          gap
        else
          0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final value = widget.value;
    final raised = _raised == null ? -1 : value.indexOf(_raised!);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: GlideColumn(
        key: _column,
        spacing: 8,
        held: _held == null ? null : _from,
        raised: raised < 0 ? null : raised,
        shifts: _held == null ? const [] : _shifts,
        children: [
          for (final (i, item) in value.indexed)
            _Row(
              key: ValueKey(item),
              held: item == _held,
              handle: _Handle(
                label: widget.label(item),
                place: '${i + 1} / ${value.length}',
                enabled: widget.onChanged != null,
                held: item == _held,
                onGrab: (y) => _grab(item, y),
                onDrag: (y) => _finger = y,
                onDrop: _drop,
                onCancel: _cancel,
                onStep: (by) => _step(item, value.indexOf(item) + by),
                onPlace: (first) => _step(item, first ? 0 : value.length - 1),
              ),
              child:
                  widget.builder?.call(context, item) ??
                  Text(
                    widget.label(item),
                    style: theme.text(weight: FontWeight.w700),
                  ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.held,
    required this.handle,
    required this.child,
  });

  final bool held;
  final Widget handle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: held ? 1 : 0),
      duration: Duration(milliseconds: still ? 0 : 300),
      curve: SquishCurves.release,
      builder: (context, lift, child) => Transform.scale(
        scale: 1 + 0.03 * lift,
        child: CustomPaint(
          painter: _RowPainter(
            face: colors.card,
            border: Color.lerp(
              colors.border,
              colors.primary.color,
              lift.clamp(0, 1),
            )!,
            edge: Color.lerp(
              colors.border,
              colors.primary.edge,
              lift.clamp(0, 1),
            )!,
            radius: theme.radius,
            depth: theme.depth,
            lift: lift,
          ),
          child: child,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: theme.depth),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
            child: Row(
              spacing: 8,
              children: [
                handle,
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: theme.text(weight: FontWeight.w700),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowPainter extends CustomPainter {
  const _RowPainter({
    required this.face,
    required this.border,
    required this.edge,
    required this.radius,
    required this.depth,
    required this.lift,
  });

  final Color face;
  final Color border;
  final Color edge;
  final double radius;
  final double depth;

  /// From 0, where it lies, to 1, where it is held.
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & Size(size.width, size.height - depth),
      Radius.circular(radius),
    );
    canvas
      ..drawRRect(
        shape.shift(Offset(0, depth * (1 + lift))),
        Paint()..color = edge,
      )
      ..drawRRect(shape, Paint()..color = border)
      ..drawRRect(shape.deflate(2), Paint()..color = face);
  }

  @override
  bool shouldRepaint(_RowPainter old) =>
      old.face != face ||
      old.border != border ||
      old.edge != edge ||
      old.radius != radius ||
      old.depth != depth ||
      old.lift != lift;
}

/// The part that you drag, so the rest of a row can still be pressed or
/// scrolled.
class _Handle extends StatefulWidget {
  const _Handle({
    required this.label,
    required this.place,
    required this.enabled,
    required this.held,
    required this.onGrab,
    required this.onDrag,
    required this.onDrop,
    required this.onCancel,
    required this.onStep,
    required this.onPlace,
  });

  final String label;
  final String place;
  final bool enabled;
  final bool held;
  final ValueChanged<double> onGrab;
  final ValueChanged<double> onDrag;
  final VoidCallback onDrop;
  final VoidCallback onCancel;
  final ValueChanged<int> onStep;

  /// To the first place, or else to the last.
  final ValueChanged<bool> onPlace;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  bool _hovered = false;
  bool _focused = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        widget.onStep(-1);
      case LogicalKeyboardKey.arrowDown:
        widget.onStep(1);
      case LogicalKeyboardKey.home:
        widget.onPlace(true);
      case LogicalKeyboardKey.end:
        widget.onPlace(false);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final words = theme.words;
    final enabled = widget.enabled;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: '${words.move} ${widget.label}',
      value: widget.place,
      customSemanticsActions: enabled
          ? {
              CustomSemanticsAction(label: words.moveUp): () =>
                  widget.onStep(-1),
              CustomSemanticsAction(label: words.moveDown): () =>
                  widget.onStep(1),
            }
          : null,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: !enabled
              ? SystemMouseCursors.basic
              : widget.held
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.grab,
          onShowHoverHighlight: (value) => setState(() => _hovered = value),
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: enabled
                ? {
                    _GrabRecognizer:
                        GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
                          () => _GrabRecognizer(debugOwner: this),
                          (grab) => grab
                            ..dragStartBehavior = DragStartBehavior.down
                            ..onStart = ((details) =>
                                widget.onGrab(details.globalPosition.dy))
                            ..onUpdate = ((details) =>
                                widget.onDrag(details.globalPosition.dy))
                            ..onEnd = ((_) => widget.onDrop())
                            ..onCancel = widget.onCancel,
                        ),
                  }
                : const {},
            child: Opacity(
              opacity: enabled ? 1 : 0.5,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.radius * 0.6),
                  color: _hovered && !widget.held ? colors.muted : null,
                  border: _focused
                      ? Border.all(width: 3, color: colors.ring)
                      : null,
                ),
                child: GlyphIcon(
                  Glyph.grip,
                  size: 26,
                  stroke: 3.5,
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes the finger at once, so the page below does not scroll instead.
class _GrabRecognizer extends VerticalDragGestureRecognizer {
  _GrabRecognizer({super.debugOwner});

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

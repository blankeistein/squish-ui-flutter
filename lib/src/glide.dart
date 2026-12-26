import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A column whose [children] glide to their new place when their order changes.
/// Each of them needs a key.
class GlideColumn extends StatefulWidget {
  /// Creates a column.
  const GlideColumn({
    super.key,
    this.spacing = 0,
    this.shifts = const [],
    this.held,
    this.raised,
    required this.children,
  });

  /// The room between two children.
  final double spacing;

  /// How far to move each child down from its place, for example to make room.
  final List<double> shifts;

  /// The child that follows a finger, so it does not glide.
  final int? held;

  /// The child on top of the others.
  final int? raised;

  /// From top to bottom.
  final List<Widget> children;

  @override
  State<GlideColumn> createState() => GlideColumnState();
}

/// Knows where the children are.
class GlideColumnState extends State<GlideColumn>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );

  /// The top and the height of every child, at rest.
  List<({double top, double height})> get places {
    final column = context.findRenderObject()! as _RenderGlide;
    return [
      for (final (_, child) in column._all)
        (top: column._data(child).offset.dy, height: child.size.height),
    ];
  }

  @override
  void didUpdateWidget(GlideColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.children;
    final now = widget.children;
    final kept = {for (final child in now) child.key};
    final before = [
      for (final child in old)
        if (kept.contains(child.key)) child.key,
    ];
    final known = before.toSet();
    final after = [
      for (final child in now)
        if (known.contains(child.key)) child.key,
    ];

    bool makesRoom() {
      if (oldWidget.held != widget.held) return true;
      for (var i = 0; i < now.length; i++) {
        double at(List<double> shifts) => i < shifts.length ? shifts[i] : 0;
        if (i != widget.held && at(oldWidget.shifts) != at(widget.shifts)) {
          return true;
        }
      }
      return false;
    }

    if (listEquals(before, after) && !makesRoom()) return;
    (context.findRenderObject()! as _RenderGlide).remember();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _move.value = 1;
    } else {
      unawaited(_move.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Glide(
    move: _move,
    spacing: widget.spacing,
    shifts: widget.shifts,
    held: widget.held,
    raised: widget.raised,
    children: widget.children,
  );
}

class _Glide extends MultiChildRenderObjectWidget {
  const _Glide({
    required this.move,
    required this.spacing,
    required this.shifts,
    required this.held,
    required this.raised,
    required super.children,
  });

  final Animation<double> move;
  final double spacing;
  final List<double> shifts;
  final int? held;
  final int? raised;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlide(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGlide).config = this;
  }
}

class _GlideData extends ContainerBoxParentData<RenderBox> {
  /// Where it was before it started to move.
  double? from;
}

class _RenderGlide extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GlideData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GlideData> {
  _RenderGlide(this._config);

  static const _curve = Cubic(0.34, 1.3, 0.64, 1);

  _Glide _config;
  set config(_Glide value) {
    final relayout = value.spacing != _config.spacing;
    _config = value;
    if (relayout) markNeedsLayout();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  /// Every child, with its place among them.
  Iterable<(int, RenderBox)> get _all sync* {
    var child = firstChild;
    for (var i = 0; child != null; i++) {
      yield (i, child);
      child = childAfter(child);
    }
  }

  _GlideData _data(RenderBox child) => child.parentData! as _GlideData;

  /// Where a child is on the screen now.
  Offset _place(int index, RenderBox child) {
    final data = _data(child);
    final shift = index < _config.shifts.length ? _config.shifts[index] : 0.0;
    final to = data.offset.dy + shift;
    final from = data.from;
    if (from == null || index == _config.held) return Offset(0, to);
    return Offset(0, from + (to - from) * _curve.transform(_config.move.value));
  }

  /// Glides on from where the children are now.
  void remember() {
    if (!hasSize) return;
    for (final (i, child) in _all.toList()) {
      _data(child).from = _place(i, child).dy;
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GlideData) child.parentData = _GlideData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.move.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _config.move.removeListener(markNeedsPaint);
    super.detach();
  }

  Size _layout(BoxConstraints constraints, ChildLayouter layout) {
    final inner = BoxConstraints(
      minWidth: constraints.hasBoundedWidth ? constraints.maxWidth : 0,
      maxWidth: constraints.maxWidth,
    );
    var width = 0.0;
    var height = 0.0;
    for (final (i, child) in _all) {
      final size = layout(child, inner);
      if (i > 0) height += _config.spacing;
      if (layout == ChildLayoutHelper.layoutChild) {
        _data(child).offset = Offset(0, height);
      }
      width = math.max(width, size.width);
      height += size.height;
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() =>
      size = _layout(constraints, ChildLayoutHelper.layoutChild);

  double _widest(double Function(RenderBox child) of) =>
      _all.fold<double>(0, (widest, one) => math.max(widest, of(one.$2)));

  double _total(double Function(RenderBox child) of) =>
      _all.fold<double>(0, (total, one) => total + of(one.$2)) +
      _config.spacing * math.max(0, childCount - 1);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _total((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _total((child) => child.getMaxIntrinsicHeight(width));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = _place(_all.firstWhere((one) => one.$2 == child).$1, child);
    transform.multiply(Matrix4.translationValues(at.dx, at.dy, 0));
  }

  /// From the bottom to the top of the pile.
  List<(int, RenderBox)> get _pile {
    final all = _all.toList();
    final raised = _config.raised;
    if (raised != null && raised < all.length) all.add(all.removeAt(raised));
    return all;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final (i, child) in _pile.reversed) {
      final hit = result.addWithPaintOffset(
        offset: _place(i, child),
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final (i, child) in _pile) {
      context.paintChild(child, offset + _place(i, child));
    }
  }
}

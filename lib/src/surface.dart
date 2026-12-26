import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A raised surface: a face with a darker edge below it.
///
/// The edge is part of the size, so nothing overlaps it. [press] moves the face
/// down onto its edge: 0 is at rest and 1 is fully down. Springs may go past both.
class SquishSurface extends SingleChildRenderObjectWidget {
  /// Creates a raised surface.
  const SquishSurface({
    super.key,
    required this.color,
    required this.edgeColor,
    this.borderColor,
    required this.radius,
    this.corners,
    required this.depth,
    this.press = const AlwaysStoppedAnimation(0),
    this.squash,
    this.focusColor,
    super.child,
  });

  /// The face.
  final Color color;

  /// The side below the face.
  final Color edgeColor;

  /// An outline on the face, 2 pixels wide.
  final Color? borderColor;

  /// The roundness of the corners. [double.infinity] makes it an oval.
  final double radius;

  /// Which corners are round, for a key that is joined to others. All of them by
  /// default.
  final BorderRadius? corners;

  /// The height of the edge.
  final double depth;

  /// How far the face is pressed down.
  final Animation<double> press;

  /// How much wider and flatter the face gets, from 0 to 1. It has to change
  /// together with [press].
  final Animation<double>? squash;

  /// Draws a ring around everything when set.
  final Color? focusColor;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSurface(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSurface).config = this;
  }
}

class _RenderSurface extends RenderShiftedBox {
  _RenderSurface(this._config) : super(null);

  SquishSurface _config;
  set config(SquishSurface value) {
    final old = _config;
    _config = value;
    if (old.press != value.press && attached) {
      old.press.removeListener(markNeedsPaint);
      value.press.addListener(markNeedsPaint);
    }
    if (old.depth != value.depth) markNeedsLayout();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.press.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _config.press.removeListener(markNeedsPaint);
    super.detach();
  }

  double get _depth => _config.depth;

  BoxConstraints _inner(BoxConstraints constraints) =>
      constraints.deflate(EdgeInsets.only(bottom: _depth));

  Size _outer(BoxConstraints constraints, Size face) =>
      constraints.constrain(Size(face.width, face.height + _depth));

  @override
  double computeMinIntrinsicWidth(double height) =>
      super.computeMinIntrinsicWidth(math.max(0, height - _depth));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(math.max(0, height - _depth));

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width) + _depth;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width) + _depth;

  @override
  Size computeDryLayout(BoxConstraints constraints) => _outer(
    constraints,
    child?.getDryLayout(_inner(constraints)) ?? Size.zero,
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child?.getDryBaseline(_inner(constraints), baseline);

  @override
  void performLayout() {
    child?.layout(_inner(constraints), parentUsesSize: true);
    size = _outer(constraints, child?.size ?? Size.zero);
  }

  /// Moves the face down, and squashes it around its own centre.
  Matrix4 get _transform {
    final press = _config.press.value;
    final squash = _config.squash?.value ?? 0;
    final width = size.width;
    final height = size.height - _depth;
    // Percentages look right on a button, but wild on something large.
    final wide = width > 0 ? math.min(0.03, 6 / width) * squash : 0.0;
    final flat = height > 0 ? math.min(0.08, 4 / height) * squash : 0.0;
    return Matrix4(
      1 + wide,
      0,
      0,
      0, //
      0,
      1 - flat,
      0,
      0, //
      0,
      0,
      1,
      0, //
      -wide * width / 2,
      flat * height / 2 + _depth * press,
      0,
      1,
    );
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child?.hitTest(result, position: position) ?? false,
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_config.focusColor case final color?) {
      context.canvas.drawRRect(
        _round((offset & size).inflate(3.5), 3.5),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    if (_config.press.value == 0 && (_config.squash?.value ?? 0) == 0) {
      layer = null;
      _paintFace(context, offset);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _transform,
        _paintFace,
        oldLayer: layer as TransformLayer?,
      );
    }
  }

  /// The shape around [rect], which is [extra] larger than the face.
  RRect _round(Rect rect, [double extra = 0]) {
    if (_config.corners case final corners?) {
      Radius corner(Radius radius) => radius + Radius.circular(extra);
      return RRect.fromRectAndCorners(
        rect,
        topLeft: corner(corners.topLeft),
        topRight: corner(corners.topRight),
        bottomLeft: corner(corners.bottomLeft),
        bottomRight: corner(corners.bottomRight),
      );
    }
    final radius = _config.radius;
    return radius.isInfinite
        ? RRect.fromRectXY(rect, rect.width / 2, rect.height / 2)
        : RRect.fromRectAndRadius(rect, Radius.circular(radius + extra));
  }

  void _paintFace(PaintingContext context, Offset offset) {
    final face = _round(
      offset & Size(size.width, math.max(0, size.height - _depth)),
    );
    final canvas = context.canvas;
    final edge = _depth * (1 - _config.press.value);
    if (edge > 0 && _config.edgeColor.a > 0) {
      // Cut the face out, so no edge colour shines through its smooth corners.
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(face.shift(Offset(0, edge))),
          Path()..addRRect(face.deflate(0.5)),
        ),
        Paint()..color = _config.edgeColor,
      );
    }
    if (_config.borderColor case final border?) {
      canvas.drawRRect(face, Paint()..color = border);
      canvas.drawRRect(face.deflate(2), Paint()..color = _config.color);
    } else {
      canvas.drawRRect(face, Paint()..color = _config.color);
    }
    if (child case final child?) context.paintChild(child, offset);
  }
}

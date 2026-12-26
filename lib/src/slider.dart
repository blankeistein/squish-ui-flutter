import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'field.dart';
import 'groove.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// A keycap that slides along a groove.
///
/// ```dart
/// SquishSlider(
///   value: volume,
///   onChanged: (value) => setState(() => volume = value),
///   label: 'Volume',
///   showValue: true,
/// )
/// ```
class SquishSlider extends StatefulWidget {
  /// Creates a slider. It is disabled when [onChanged] is null.
  const SquishSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.step,
    double? nudge,
    this.gradient,
    this.thumbColor,
    this.label,
    this.showValue = false,
    this.format,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min < max),
       assert(step == null || step > 0),
       nudge = nudge ?? step ?? (max - min) / 20;

  /// Between [min] and [max].
  final double value;

  /// Called while it moves.
  final ValueChanged<double>? onChanged;

  /// Called when it is let go, for example to save the value.
  final ValueChanged<double>? onChangeEnd;

  /// The value at the start.
  final double min;

  /// The value at the end.
  final double max;

  /// The distance between two values, or null for every value in between.
  final double? step;

  /// How far an arrow key goes, or a screen reader. It is one [step] by default,
  /// or a twentieth of the way.
  final double nudge;

  /// Colours along the whole groove, instead of a filled part.
  final Gradient? gradient;

  /// A colour on the thumb, such as the one that it stands on.
  final Color? thumbColor;

  /// Above the slider.
  final String? label;

  /// Whether to show the value above the slider.
  final bool showValue;

  /// Writes the value, also for screen readers. A percentage by default.
  final String Function(double value)? format;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  State<SquishSlider> createState() => _SquishSliderState();
}

class _SquishSliderState extends State<SquishSlider>
    with SingleTickerProviderStateMixin {
  static const _thumb = Size(32, 28);
  static const _height = 48.0;

  final _bar = GlobalKey();
  late final _motion = PressMotion(this);
  Timer? _timer;
  bool _focused = false;

  /// The distance from the middle of the thumb to the finger that holds it.
  double _grip = 0;
  late double _latest = widget.value;

  bool get _enabled => widget.onChanged != null;
  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  bool get _ltr => Directionality.of(context) == TextDirection.ltr;
  double get _range => widget.max - widget.min;
  double get _fraction =>
      ((widget.value - widget.min) / _range).clamp(0.0, 1.0);

  @override
  void didUpdateWidget(SquishSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = widget.value;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  RenderBox get _box => _bar.currentContext!.findRenderObject()! as RenderBox;

  /// Where the middle of the thumb is.
  double get _middle {
    final fraction = _ltr ? _fraction : 1 - _fraction;
    return _thumb.width / 2 + fraction * (_box.size.width - _thumb.width);
  }

  bool _isOnThumb(Offset position) {
    final at = _box.globalToLocal(position);
    return (at.dx - _middle).abs() <= _thumb.width / 2 + 8 &&
        at.dy >= 0 &&
        at.dy <= _height;
  }

  void _set(double value) {
    var next = value;
    if (widget.step case final step?) {
      next = widget.min + ((value - widget.min) / step).round() * step;
      // 0.1 + 0.2 is not quite 0.3.
      next = double.parse(next.toStringAsFixed(9));
    }
    next = next.clamp(widget.min, widget.max);
    if (next == _latest) return;
    _latest = next;
    if (widget.step != null && SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onChanged?.call(next);
  }

  void _moveTo(Offset position) {
    final x = _box.globalToLocal(position).dx - _grip - _thumb.width / 2;
    final fraction = x / math.max(1, _box.size.width - _thumb.width);
    _set(widget.min + (_ltr ? fraction : 1 - fraction) * _range);
  }

  void _drop() {
    _timer?.cancel();
    _timer = null;
    _motion.drop();
  }

  void _lift() => _motion.settle(0, still: _still);

  void _onDown(PointerDownEvent event) {
    if (!_enabled || event.buttons & kPrimaryButton == 0) return;
    if (_isOnThumb(event.position)) {
      _grip = _box.globalToLocal(event.position).dx - _middle;
      _drop();
    } else {
      _grip = 0;
    }
  }

  void _end() {
    _lift();
    widget.onChangeEnd?.call(_latest);
  }

  void _onTap(TapUpDetails details) {
    _drop();
    _moveTo(details.globalPosition);
    // Down for a moment, or you would not see it.
    _timer = Timer(const Duration(milliseconds: 90), _lift);
    widget.onChangeEnd?.call(_latest);
  }

  void _change(double value) {
    _set(value);
    widget.onChangeEnd?.call(_latest);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final value = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => _latest + widget.nudge,
      LogicalKeyboardKey.arrowDown => _latest - widget.nudge,
      LogicalKeyboardKey.arrowRight =>
        _latest + (_ltr ? widget.nudge : -widget.nudge),
      LogicalKeyboardKey.arrowLeft =>
        _latest - (_ltr ? widget.nudge : -widget.nudge),
      LogicalKeyboardKey.home => widget.min,
      LogicalKeyboardKey.end => widget.max,
      _ => null,
    };
    if (value == null) return KeyEventResult.ignored;
    _change(value);
    return KeyEventResult.handled;
  }

  String _write(double value) {
    if (widget.format case final format?) return format(value);
    return '${((value - widget.min) / _range * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final value = widget.value.clamp(widget.min, widget.max);
    final shown = widget.showValue ? _write(value) : null;

    final bar = CustomPaint(
      painter: _TrackPainter(
        fraction: _fraction,
        thumb: _thumb.width,
        groove: colors.secondary,
        fill: colors.primary,
        gradient: widget.gradient,
        ltr: _ltr,
      ),
      child: SizedBox(
        key: _bar,
        height: _height,
        width: double.infinity,
        child: Stack(
          children: [
            // Raised above the middle, so it sits level with the groove when it
            // is pressed.
            Positioned(
              left: 0,
              right: 0,
              bottom: (_height - _thumb.height) / 2,
              child: Align(
                heightFactor: 1,
                alignment: AlignmentDirectional(_fraction * 2 - 1, 0),
                child: SquishSurface(
                  color: const Color(0xffffffff),
                  borderColor: colors.primary.color,
                  edgeColor: colors.primary.edge,
                  radius: math.min(theme.radius * 0.6, 14),
                  depth: theme.depth,
                  press: _motion.press,
                  squash: _still ? null : _motion.squash,
                  focusColor: _focused ? colors.ring : null,
                  child: SizedBox.fromSize(
                    size: _thumb,
                    child: widget.thumbColor == null
                        ? null
                        : Padding(
                            padding: const EdgeInsets.all(5),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: widget.thumbColor,
                                borderRadius: BorderRadius.circular(
                                  math.min(theme.radius * 0.35, 9),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      slider: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      value: _write(value),
      increasedValue: _write(math.min(value + widget.nudge, widget.max)),
      decreasedValue: _write(math.max(value - widget.nudge, widget.min)),
      onIncrease: _enabled ? () => _change(_latest + widget.nudge) : null,
      onDecrease: _enabled ? () => _change(_latest - widget.nudge) : null,
      child: Opacity(
        opacity: _enabled ? 1 : 0.5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.label != null || shown != null)
              ValueHeader(label: widget.label, value: shown),
            Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: _onKey,
              child: FocusableActionDetector(
                enabled: _enabled,
                focusNode: widget.focusNode,
                autofocus: widget.autofocus,
                mouseCursor: _enabled
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onShowFocusHighlight: (value) =>
                    setState(() => _focused = value),
                child: Listener(
                  onPointerDown: _onDown,
                  child: RawGestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    gestures: _enabled ? _gestures(context) : const {},
                    child: bar,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<Type, GestureRecognizerFactory> _gestures(BuildContext context) => {
    _SlideRecognizer: GestureRecognizerFactoryWithHandlers<_SlideRecognizer>(
      _SlideRecognizer.new,
      (slide) => slide
        ..isOnThumb = _isOnThumb
        ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
        ..onStart = (details) {
          _drop();
          _moveTo(details.globalPosition);
        }
        ..onUpdate = ((details) => _moveTo(details.globalPosition))
        ..onEnd = ((_) => _end())
        ..onCancel = _lift,
    ),
    TapGestureRecognizer:
        GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          TapGestureRecognizer.new,
          (tap) => tap.onTapUp = _onTap,
        ),
  };
}

/// Slides sideways. A finger on the thumb can only mean the slider, so then it
/// does not wait to see if you want to scroll.
class _SlideRecognizer extends HorizontalDragGestureRecognizer {
  late bool Function(Offset position) isOnThumb;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (isOnThumb(event.position)) resolve(GestureDisposition.accepted);
  }
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter({
    required this.fraction,
    required this.thumb,
    required this.groove,
    required this.fill,
    required this.gradient,
    required this.ltr,
  });

  final double fraction;
  final double thumb;
  final SquishFill groove;
  final SquishFill fill;
  final Gradient? gradient;
  final bool ltr;

  @override
  void paint(Canvas canvas, Size size) {
    const height = 16.0;
    canvas.translate(0, (size.height - height) / 2);
    if (gradient case final gradient?) {
      if (!ltr) {
        canvas
          ..translate(size.width, 0)
          ..scale(-1, 1);
      }
      final bar = Offset.zero & Size(size.width, height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, const Radius.circular(height / 2)),
        // From where the thumb starts to where it ends.
        Paint()
          ..shader = gradient.createShader(
            Rect.fromLTRB(thumb / 2, 0, size.width - thumb / 2, height),
            textDirection: TextDirection.ltr,
          ),
      );
      return;
    }
    GroovePainter(
      color: groove.color,
      shade: groove.edge,
      radius: height / 2,
    ).paint(canvas, Size(size.width, height));
    if (!ltr) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }

    // Up to the middle of the thumb.
    final end = thumb / 2 + fraction * (size.width - thumb);
    final bar = RRect.fromLTRBR(
      0,
      0,
      end,
      height,
      const Radius.circular(height / 2),
    );
    canvas
      ..drawRRect(bar, Paint()..color = fill.color)
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(bar),
          Path()..addRRect(bar.shift(const Offset(0, -4))),
        ),
        Paint()..color = fill.edge,
      );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.fraction != fraction ||
      old.groove != groove ||
      old.fill != fill ||
      old.gradient != gradient ||
      old.ltr != ltr;
}

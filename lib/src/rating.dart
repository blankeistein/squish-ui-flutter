import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'colors.dart';
import 'field.dart';
import 'press.dart';
import 'svg.dart';
import 'theme.dart';

/// The shape of a [SquishRating].
enum SquishRatingIcon {
  /// Stars in your colour.
  star(
    'M12 2.8l2.75 5.75 6.3.83-4.62 4.36 1.16 6.24L12 16.95l-5.59 3.03 '
    '1.16-6.24-4.62-4.36 6.3-.83z',
  ),

  /// Red hearts.
  heart(
    'M12 20.2C7.2 16.6 3 13.2 3 8.9 3 6 5.1 4 7.6 4c1.8 0 3.4 1 4.4 2.7'
    'C13 5 14.6 4 16.4 4 18.9 4 21 6 21 8.9c0 4.3-4.2 7.7-9 11.3z',
  );

  const SquishRatingIcon(this._data);

  final String _data;

  /// On a grid of 24 by 24.
  static final _paths = {for (final icon in values) icon: svgPath(icon._data)};
}

/// Stars to press, or to slide over with your thumb.
///
/// ```dart
/// SquishRating(
///   label: 'How was the pie?',
///   value: stars,
///   onChanged: (value) => setState(() => stars = value),
/// )
/// ```
class SquishRating extends StatefulWidget {
  /// Creates stars to choose with. It is disabled when [onChanged] is null.
  const SquishRating({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 5,
    this.step = 1,
    this.icon = SquishRatingIcon.star,
    this.size = SquishButtonSize.medium,
    this.label,
    this.format,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : _readOnly = false,
       assert(max > 0),
       assert(step > 0);

  /// Creates flat stars that only show a [value], such as the 4.3 of a shop.
  const SquishRating.readOnly({
    super.key,
    required this.value,
    this.max = 5,
    this.icon = SquishRatingIcon.star,
    this.size = SquishButtonSize.small,
    this.label,
    this.format,
    this.semanticLabel,
  }) : _readOnly = true,
       step = 1,
       onChanged = null,
       focusNode = null,
       autofocus = false,
       assert(max > 0);

  /// How many stars. 0 is none.
  final double value;

  /// Called with each new value, also while someone slides.
  final ValueChanged<double>? onChanged;

  /// How many stars there are.
  final int max;

  /// Use 0.5 for halves.
  final double step;

  /// The shape.
  final SquishRatingIcon icon;

  /// How big it is.
  final SquishButtonSize size;

  /// Above the stars.
  final String? label;

  /// What a screen reader says for a value, such as "3 of 5".
  final String Function(double value)? format;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  final bool _readOnly;

  @override
  State<SquishRating> createState() => _SquishRatingState();
}

class _SquishRatingState extends State<SquishRating>
    with TickerProviderStateMixin {
  final _stars = GlobalKey();
  late final _motion = PressMotion(this);
  late final _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  );
  Timer? _timer;

  /// The star under the finger.
  int? _pressed;

  /// The first star that pops up.
  int _popFrom = 0;
  double? _hovered;
  bool _focused = false;
  late double _latest = widget.value;

  bool get _enabled => widget.onChanged != null;
  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  bool get _ltr => Directionality.of(context) == TextDirection.ltr;

  @override
  void didUpdateWidget(SquishRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = widget.value;
    if (widget.value > oldWidget.value && !_still) {
      _popFrom = oldWidget.value.floor();
      unawaited(_pop.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    _pop.dispose();
    super.dispose();
  }

  double _valueAt(Offset position) {
    final box = _stars.currentContext!.findRenderObject()! as RenderBox;
    var part = box.globalToLocal(position).dx / box.size.width;
    if (!_ltr) part = 1 - part;
    return _round((part * widget.max / widget.step).ceil() * widget.step);
  }

  double _round(double value) =>
      double.parse(value.toStringAsFixed(9)).clamp(0, widget.max).toDouble();

  void _set(double value) {
    final next = _round(value);
    if (next == _latest) return;
    _latest = next;
    if (SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onChanged?.call(next);
  }

  void _drop(Offset position) {
    _timer?.cancel();
    final star = _valueAt(position).ceil() - 1;
    if (star != _pressed) setState(() => _pressed = star);
    _motion.drop();
  }

  void _lift() => _motion.settle(0, still: _still);

  void _onTap(TapUpDetails details) {
    _drop(details.globalPosition);
    // Down for a moment, or you would not see it.
    _timer = Timer(const Duration(milliseconds: 90), _lift);
    _set(_valueAt(details.globalPosition));
  }

  void _slideTo(Offset position) {
    _drop(position);
    _set(_valueAt(position));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final step = widget.step;
    final value = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => _latest + step,
      LogicalKeyboardKey.arrowDown => _latest - step,
      LogicalKeyboardKey.arrowRight => _latest + (_ltr ? step : -step),
      LogicalKeyboardKey.arrowLeft => _latest - (_ltr ? step : -step),
      LogicalKeyboardKey.home => 0.0,
      LogicalKeyboardKey.end => widget.max.toDouble(),
      _ => null,
    };
    if (value == null) return KeyEventResult.ignored;
    _set(value);
    return KeyEventResult.handled;
  }

  String _write(double value) {
    if (widget.format case final format?) return format(value);
    final short = value == value.roundToDouble()
        ? '${value.round()}'
        : '$value';
    return '$short ${SquishTheme.of(context).words.outOf} ${widget.max}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final size = switch (widget.size) {
      SquishButtonSize.small => 28.0,
      SquishButtonSize.medium => 48.0,
      SquishButtonSize.large => 60.0,
    };
    final readOnly = widget._readOnly;

    Widget stars = CustomPaint(
      key: _stars,
      size: Size(size * widget.max, size),
      painter: _StarsPainter(
        repaint: Listenable.merge([_motion.press, _pop]),
        icon: widget.icon,
        max: widget.max,
        value: _hovered ?? widget.value,
        fill: widget.icon == SquishRatingIcon.heart
            ? colors.destructive
            : colors.primary,
        empty: readOnly ? colors.secondary.color : colors.card,
        outline: readOnly ? colors.secondary.color : colors.input,
        emptyEdge: readOnly ? colors.secondary.edge : colors.input,
        depth:
            theme.depth * (widget.size == SquishButtonSize.small ? 0.4 : 0.6),
        ltr: _ltr,
        press: _motion.press,
        pressed: _pressed,
        pop: _pop,
        popFrom: _popFrom,
        popTo: widget.value.ceil(),
        focusColor: _focused ? colors.ring : null,
      ),
    );

    if (!readOnly) {
      // Small stars are still easy to touch.
      final missing = touchFirst ? math.max(0.0, 48 - size) / 2 : 0.0;
      stars = Focus(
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
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          child: MouseRegion(
            onHover: _enabled
                ? (event) {
                    final value = _valueAt(event.position);
                    if (value != _hovered) setState(() => _hovered = value);
                  }
                : null,
            onExit: (_) => setState(() => _hovered = null),
            child: Listener(
              onPointerDown: (event) {
                if (!_enabled || event.buttons & kPrimaryButton == 0) return;
                _hovered = null;
                _drop(event.position);
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: _enabled ? _onTap : null,
                onTapCancel: _enabled ? _lift : null,
                onHorizontalDragStart: _enabled
                    ? (details) => _slideTo(details.globalPosition)
                    : null,
                onHorizontalDragUpdate: _enabled
                    ? (details) => _slideTo(details.globalPosition)
                    : null,
                onHorizontalDragEnd: _enabled ? (_) => _lift() : null,
                onHorizontalDragCancel: _enabled ? _lift : null,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: missing),
                  child: stars,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final value = widget.value;
    return Semantics(
      container: true,
      slider: readOnly ? null : true,
      image: readOnly ? true : null,
      enabled: readOnly ? null : _enabled,
      label: widget.semanticLabel ?? widget.label,
      value: _write(value),
      increasedValue: _enabled ? _write(_round(value + widget.step)) : null,
      decreasedValue: _enabled ? _write(_round(value - widget.step)) : null,
      onIncrease: _enabled ? () => _set(_latest + widget.step) : null,
      onDecrease: _enabled ? () => _set(_latest - widget.step) : null,
      child: Opacity(
        opacity: _enabled || readOnly ? 1 : 0.5,
        child: FieldFrame(
          label: widget.label,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            // Shrinks when there is no room for all of them.
            child: FittedBox(fit: BoxFit.scaleDown, child: stars),
          ),
        ),
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  _StarsPainter({
    required Listenable repaint,
    required this.icon,
    required this.max,
    required this.value,
    required this.fill,
    required this.empty,
    required this.outline,
    required this.emptyEdge,
    required this.depth,
    required this.ltr,
    required this.press,
    required this.pressed,
    required this.pop,
    required this.popFrom,
    required this.popTo,
    required this.focusColor,
  }) : super(repaint: repaint);

  final SquishRatingIcon icon;
  final int max;
  final double value;
  final SquishFill fill;
  final Color empty;
  final Color outline;
  final Color emptyEdge;
  final double depth;
  final bool ltr;
  final Animation<double> press;
  final int? pressed;
  final Animation<double> pop;
  final int popFrom;
  final int popTo;
  final Color? focusColor;

  static final _bounce = TweenSequence([
    for (final (from, to, weight) in [
      (1.0, 1.3, 35.0),
      (1.3, 0.94, 35.0),
      (0.94, 1.0, 30.0),
    ])
      TweenSequenceItem(
        tween: Tween(
          begin: from,
          end: to,
        ).chain(CurveTween(curve: Curves.ease)),
        weight: weight,
      ),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    if (focusColor case final color?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(3.5),
          const Radius.circular(16),
        ),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    final width = size.height;
    // A little smaller than its square, so there is room between two.
    final scale = width * 0.88 / 24;
    final drop = depth / scale;

    for (var i = 0; i < max; i++) {
      canvas.save();
      canvas.translate(width * ((ltr ? i : max - 1 - i) + 0.5), width / 2);
      if (i >= popFrom && i < popTo && pop.value < 1) {
        // One after another.
        final start = math.min(0.4, (i - popFrom) * 0.09);
        final t = ((pop.value - start) / 0.6).clamp(0.0, 1.0);
        canvas.scale(_bounce.transform(t));
      }
      canvas
        ..scale(scale)
        ..translate(-12, -12);

      final down = i == pressed ? press.value : 0.0;
      canvas.translate(0, drop * down);
      final edge = drop * (1 - down);
      final part = (value - i).clamp(0.0, 1.0);
      if (part < 1) _star(canvas, empty, outline, emptyEdge, edge);
      if (part > 0) {
        if (part < 1) {
          final left = ltr ? -3.0 : 24 * (1 - part);
          final right = ltr ? 24 * part : 27.0;
          canvas.clipRect(Rect.fromLTRB(left, -9, right, 33));
        }
        _star(canvas, fill.color, fill.color, fill.edge, edge);
      }
      canvas.restore();
    }
  }

  void _star(Canvas canvas, Color face, Color line, Color side, double edge) {
    final path = SquishRatingIcon._paths[icon]!;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    if (edge > 0) {
      final below = path.shift(Offset(0, edge));
      canvas
        ..drawPath(below, Paint()..color = side)
        ..drawPath(below, stroke..color = side);
    }
    canvas
      ..drawPath(path, Paint()..color = face)
      ..drawPath(path, stroke..color = line);
  }

  @override
  bool shouldRepaint(_StarsPainter old) =>
      old.icon != icon ||
      old.max != max ||
      old.value != value ||
      old.fill != fill ||
      old.empty != empty ||
      old.outline != outline ||
      old.emptyEdge != emptyEdge ||
      old.depth != depth ||
      old.ltr != ltr ||
      old.pressed != pressed ||
      old.popFrom != popFrom ||
      old.popTo != popTo ||
      old.focusColor != focusColor;
}

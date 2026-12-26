import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'field.dart';
import 'glyph.dart';
import 'input.dart';
import 'theme.dart';

/// A number between a minus and a plus key. Hold a key and the number runs. You
/// can type in the middle too.
///
/// ```dart
/// SquishNumberField(
///   label: 'Cookies',
///   value: cookies,
///   min: 1,
///   max: 24,
///   onChanged: (value) => setState(() => cookies = value),
/// )
/// ```
///
/// It works with whole numbers for an `int` and with decimals for a `double`.
class SquishNumberField<T extends num> extends StatefulWidget {
  /// Creates a number field. It is disabled when [onChanged] is null.
  const SquishNumberField({
    super.key,
    required this.value,
    required this.onChanged,
    this.min,
    this.max,
    this.step,
    this.label,
    this.helper,
    this.format,
    this.size = SquishButtonSize.medium,
    this.variant = SquishButtonVariant.primary,
    this.fieldWidth,
    this.semanticLabel,
  });

  /// The number.
  final T value;

  /// Called with each new number.
  final ValueChanged<T>? onChanged;

  /// The lowest number.
  final num? min;

  /// The highest number.
  final num? max;

  /// How far one press goes. 1 by default.
  final num? step;

  /// Above the field.
  final String? label;

  /// Below the field.
  final String? helper;

  /// Writes the number while nobody types, such as `$2.50`.
  final String Function(T value)? format;

  /// How big it is.
  final SquishButtonSize size;

  /// The look of the two keys.
  final SquishButtonVariant variant;

  /// The width of the part between the keys.
  final double? fieldWidth;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  @override
  State<SquishNumberField<T>> createState() => _SquishNumberFieldState<T>();
}

class _SquishNumberFieldState<T extends num>
    extends State<SquishNumberField<T>> {
  late final _text = TextEditingController(text: _format(widget.value));
  late final _focus = FocusNode()..addListener(_onFocus);

  /// The last number we know of. A key that is held can be faster than a frame.
  late T _latest = widget.value;
  bool _focused = false;

  /// Whether the text is not finished, so nobody else may change it.
  bool _typing = false;

  bool get _enabled => widget.onChanged != null;
  num get _step => widget.step ?? 1;

  @override
  void didUpdateWidget(SquishNumberField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = widget.value;
    if (!_typing) _write();
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  String _format(T value) => widget.format?.call(value) ?? _plain(value);

  /// Without the zero of 2.0.
  String _plain(T value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();

  void _write() {
    final text = _focused ? _plain(_latest) : _format(_latest);
    if (text == _text.text) return;
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  T? _parse(String text) {
    // Many languages write a comma.
    final number = num.tryParse(text.trim().replaceAll(',', '.'));
    if (number == null || !number.isFinite) return null;
    return _as(number);
  }

  /// 0.1 + 0.2 is not quite 0.3, so this also rounds.
  T _as(num number) {
    if (T == int) return number.round() as T;
    final rounded = double.parse(number.toStringAsFixed(9));
    return (T == double ? rounded : number) as T;
  }

  T _limit(T value) {
    if (widget.min case final min? when value < min) return _as(min);
    if (widget.max case final max? when value > max) return _as(max);
    return value;
  }

  void _set(T value) {
    if (value == _latest) return;
    _latest = value;
    widget.onChanged?.call(value);
  }

  void _onFocus() {
    if (_focus.hasFocus == _focused) return;
    _focused = _focus.hasFocus;
    if (!_focused) _finish();
    _write();
  }

  void _onType(String text) {
    _typing = true;
    final value = _parse(text);
    // Halfway through 24 it may be too low. That is settled in the end.
    if (value != null && value == _limit(value)) _set(value);
  }

  void _finish() {
    if (!_typing) return;
    _typing = false;
    if (_parse(_text.text) case final value?) _set(_limit(value));
    _write();
  }

  void _move(int direction) {
    if (!_enabled) return;
    _finish();
    _set(_limit(_as(_latest + _step * direction)));
    _write();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        _move(1);
      case LogicalKeyboardKey.arrowDown:
        _move(-1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _key(int direction) {
    final words = SquishTheme.of(context).words;
    final up = direction > 0;
    final limit = up ? widget.max : widget.min;
    final free =
        limit == null || (up ? widget.value < limit : widget.value > limit);
    return _HoldKey(
      onStep: _enabled && free ? () => _move(direction) : null,
      builder: (onPressed) => SquishButton.icon(
        onPressed: onPressed,
        size: widget.size,
        variant: widget.variant,
        icon: GlyphIcon(up ? Glyph.plus : Glyph.minus, stroke: 3.5),
        semanticLabel: up ? words.increase : words.decrease,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (text, lineHeight, padding, width) = switch (widget.size) {
      SquishButtonSize.small => (16.0, 24.0, 6.0, 64.0),
      SquishButtonSize.medium => (20.0, 24.0, 12.0, 84.0),
      SquishButtonSize.large => (24.0, 32.0, 12.0, 100.0),
    };

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      enabled: _enabled,
      onLabelTap: _focus.requestFocus,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          _key(-1),
          Flexible(
            // Level with the faces of the keys, without their edges.
            child: Container(
              width: widget.fieldWidth ?? width,
              margin: EdgeInsets.only(bottom: SquishTheme.of(context).depth),
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onKeyEvent: _onKey,
                child: SquishInput(
                  controller: _text,
                  focusNode: _focus,
                  enabled: _enabled,
                  semanticLabel: widget.semanticLabel ?? widget.label,
                  textAlign: TextAlign.center,
                  padding: padding,
                  style: TextStyle(
                    fontSize: text,
                    height: lineHeight / text,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: T != int,
                    signed: (widget.min ?? -1) < 0,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,-]')),
                  ],
                  onChanged: _onType,
                  onSubmitted: (_) => _finish(),
                ),
              ),
            ),
          ),
          _key(1),
        ],
      ),
    );
  }
}

/// Steps once for a tap, and again and again while it is held.
class _HoldKey extends StatefulWidget {
  const _HoldKey({required this.onStep, required this.builder});

  final VoidCallback? onStep;
  final Widget Function(VoidCallback? onPressed) builder;

  @override
  State<_HoldKey> createState() => _HoldKeyState();
}

class _HoldKeyState extends State<_HoldKey> {
  Timer? _timer;
  Offset _start = Offset.zero;

  /// Whether it already stepped, so letting go does not step once more.
  bool _ran = false;

  @override
  void didUpdateWidget(_HoldKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onStep == null) _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    if (widget.onStep == null || event.buttons & kPrimaryButton == 0) return;
    _start = event.position;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), () {
      _ran = true;
      _run();
      _timer = Timer.periodic(const Duration(milliseconds: 70), (_) => _run());
    });
  }

  void _run() {
    if (SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onStep?.call();
  }

  void _onEnd(PointerEvent event) {
    _timer?.cancel();
    // The tap comes right after this.
    scheduleMicrotask(() => _ran = false);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _onDown,
    onPointerMove: (event) {
      // It is a scroll.
      if ((event.position - _start).distance > kTouchSlop) _timer?.cancel();
    },
    onPointerUp: _onEnd,
    onPointerCancel: _onEnd,
    child: widget.builder(
      widget.onStep == null
          ? null
          : () {
              if (!_ran) widget.onStep?.call();
            },
    ),
  );
}

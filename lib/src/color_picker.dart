import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'input.dart';
import 'opener.dart';
import 'option.dart';
import 'palette.dart';
import 'picker.dart';
import 'popup.dart';
import 'press.dart';
import 'pressable.dart';
import 'slider.dart';
import 'surface.dart';
import 'theme.dart';

/// The colours to choose from right away, unless you give your own.
const squishColorPresets = [
  SquishOption(value: squishMango, label: 'Mango'),
  SquishOption(value: Color(0xffe0245e), label: 'Raspberry'),
  SquishOption(value: Color(0xff2f6bff), label: 'Blueberry'),
  SquishOption(value: Color(0xff1fbf8f), label: 'Mint'),
  SquishOption(value: Color(0xff8b4dff), label: 'Grape'),
  SquishOption(value: Color(0xffff6b2c), label: 'Tangerine'),
];

/// Without transparency, and in the colours that a hex code can write.
Color _solid(Color color) => Color(color.toARGB32() | 0xff000000);

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}'
        .toUpperCase();

/// Reads `#rgb` and `#rrggbb`, with or without the hash.
Color? _readHex(String text) {
  var digits = text.replaceFirst('#', '');
  if (digits.length == 3) {
    digits = [for (final digit in digits.split('')) digit * 2].join();
  }
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(digits)) return null;
  return Color(0xff000000 | int.parse(digits, radix: 16));
}

/// The side below a key of any colour.
Color _edge(Color color) => Color(0xff000000 | darken(color.toARGB32(), 0.76));

/// A field that opens a [SquishColorPanel]. On a phone that comes up from the
/// bottom. On a larger screen it opens next to the field.
///
/// ```dart
/// SquishColorPicker(
///   label: 'Bedroom wall',
///   value: wall,
///   onChanged: (color) => setState(() => wall = color),
/// )
/// ```
class SquishColorPicker extends StatefulWidget {
  /// Creates a field with the colour and its hex code.
  const SquishColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.presets = squishColorPresets,
    this.label,
    this.helper,
    this.error,
    this.placeholder,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : _swatch = false;

  /// Creates a square key in the colour itself, for a toolbar or next to
  /// something else.
  const SquishColorPicker.swatch({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.presets = squishColorPresets,
    required String this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : _swatch = true,
       label = null,
       helper = null,
       error = null,
       placeholder = null;

  final bool _swatch;

  /// The chosen colour, or null for none yet. Transparency is left out.
  final Color? value;

  /// Called with each new colour, also while someone drags. Without it the
  /// picker is disabled.
  final ValueChanged<Color>? onChanged;

  /// Called when a colour is let go, for example to save it.
  final ValueChanged<Color>? onChangeEnd;

  /// Colours to choose from right away. Leave the list empty for none.
  final List<SquishOption<Color>> presets;

  /// Above the field, and above the colours on a phone.
  final String? label;

  /// Below the field.
  final String? helper;

  /// What is wrong. Shown instead of [helper].
  final String? error;

  /// Shown while there is no colour.
  final String? placeholder;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  State<SquishColorPicker> createState() => _SquishColorPickerState();
}

class _SquishColorPickerState extends State<SquishColorPicker>
    with OpensPanel<SquishColorPicker> {
  static const _height = 400.0;

  Widget _choice(BuildContext context, {required bool sheet}) => _Choice(
    widget,
    title:
        widget.label ??
        widget.semanticLabel ??
        widget.placeholder ??
        SquishTheme.of(context).words.pickColor,
    sheet: sheet,
  );

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final enabled = widget.onChanged != null;
    final value = switch (widget.value) {
      final color? => _solid(color),
      _ => null,
    };

    if (!widget._swatch) {
      return PickerField<void>(
        label: widget.label,
        helper: widget.helper,
        error: widget.error,
        semanticLabel: widget.semanticLabel,
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        leading: DecoratedBox(
          decoration: BoxDecoration(
            color: value ?? colors.secondary.color,
            borderRadius: BorderRadius.circular(math.min(theme.radius / 2, 14)),
            border: Border.all(color: const Color(0x1f000000), width: 2),
          ),
          child: const SizedBox.square(dimension: 28),
        ),
        text: value == null ? null : _hex(value),
        // A code reads the same way everywhere.
        textDirection: value == null ? null : TextDirection.ltr,
        placeholder: widget.placeholder ?? theme.words.pickColor,
        fill: false,
        height: _height,
        builder: _choice,
      );
    }

    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return PressDetector(
      onPressed: enabled
          ? () => unawaited(
              openPanel<void>(
                label: widget.semanticLabel,
                height: _height,
                fill: false,
                builder: _choice,
              ),
            )
          : null,
      latched: isOpen,
      button: true,
      expanded: isOpen,
      semanticLabel: widget.semanticLabel,
      semanticValue: value == null ? null : _hex(value),
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      builder: (context, state) => SquishSurface(
        color: value ?? colors.secondary.color,
        edgeColor: value == null ? colors.secondary.edge : _edge(value),
        radius: theme.radius,
        depth: theme.depth,
        press: state.press,
        squash: still ? null : state.squash,
        focusColor: state.focused ? colors.ring : null,
        child: const SizedBox.square(dimension: 48),
      ),
    );
  }
}

/// The panel that opens. It remembers the colour, because the route does not
/// follow the page below it.
class _Choice extends StatefulWidget {
  const _Choice(this.picker, {required this.title, required this.sheet});

  final SquishColorPicker picker;
  final String title;
  final bool sheet;

  @override
  State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<_Choice> {
  late Color _color = widget.picker.value ?? squishMango;

  @override
  Widget build(BuildContext context) {
    final panel = SquishColorPanel(
      value: _color,
      onChanged: (color) {
        setState(() => _color = color);
        widget.picker.onChanged?.call(color);
      },
      onChangeEnd: widget.picker.onChangeEnd,
      presets: widget.picker.presets,
      areaHeight: widget.sheet ? 240 : 160,
    );

    if (!widget.sheet) {
      return SizedBox(
        width: 304,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: panel,
        ),
      );
    }
    return PopupContents(
      title: widget.title,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      actions: [
        SquishButton(
          size: SquishButtonSize.large,
          onPressed: () => Navigator.pop(context),
          child: Text(SquishTheme.of(context).words.done),
        ),
      ],
      child: panel,
    );
  }
}

/// The colours themselves, without a field to open them: drag through them, type
/// a hex code or press a ready-made one. It is as wide as it can be.
///
/// ```dart
/// SquishColorPanel(
///   value: color,
///   onChanged: (value) => setState(() => color = value),
/// )
/// ```
class SquishColorPanel extends StatefulWidget {
  /// Creates a panel.
  const SquishColorPanel({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.presets = squishColorPresets,
    this.areaHeight = 160,
  }) : assert(areaHeight > 32);

  /// The chosen colour. Transparency is left out.
  final Color value;

  /// Called with each new colour, also while someone drags.
  final ValueChanged<Color> onChanged;

  /// Called when a colour is let go, for example to save it.
  final ValueChanged<Color>? onChangeEnd;

  /// Colours to choose from right away. Leave the list empty for none.
  final List<SquishOption<Color>> presets;

  /// How high the area is that you drag through.
  final double areaHeight;

  @override
  State<SquishColorPanel> createState() => _SquishColorPanelState();
}

class _SquishColorPanelState extends State<SquishColorPanel> {
  static const _perRow = 6;

  // The place is kept apart from the colour, as black and grey do not say where
  // the hue was.
  late HSVColor _hsv = HSVColor.fromColor(_solid(widget.value));
  late final _text = TextEditingController(text: _hex(_color));
  final _typing = FocusNode();

  Color get _color => _solid(_hsv.toColor());

  @override
  void initState() {
    super.initState();
    _typing.addListener(_onTyping);
  }

  @override
  void didUpdateWidget(SquishColorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Changed by someone else.
    if (_solid(widget.value) != _color) {
      _hsv = _place(widget.value);
      _write();
    }
  }

  @override
  void dispose() {
    _typing.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Grey has no hue and black has no saturation. Those stay what they were.
  HSVColor _place(Color color) {
    final next = HSVColor.fromColor(_solid(color));
    if (next.value == 0) return _hsv.withValue(0);
    if (next.saturation == 0) return next.withHue(_hsv.hue);
    return next;
  }

  void _write() {
    final hex = _hex(_color);
    if (_text.text != hex) _text.text = hex;
  }

  void _onTyping() {
    if (_typing.hasFocus) return;
    _write();
    widget.onChangeEnd?.call(_color);
  }

  void _set(HSVColor next) {
    final before = _color;
    setState(() => _hsv = next);
    if (_color != before) widget.onChanged(_color);
  }

  void _move(HSVColor next) {
    _set(next);
    _write();
  }

  void _end() {
    // This also calls [SquishColorPanel.onChangeEnd].
    if (_typing.hasFocus) return _typing.unfocus();
    widget.onChangeEnd?.call(_color);
  }

  void _type(String text) {
    if (_readHex(text) case final color?) _set(_place(color));
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final color = _color;
    final presets = widget.presets;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Colours and codes have no reading direction.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Area(
                hsv: _hsv,
                height: widget.areaHeight,
                onChanged: _move,
                onEnd: _end,
              ),
              const SizedBox(height: 10),
              SquishSlider(
                semanticLabel: theme.words.hue,
                value: _hsv.hue,
                max: 360,
                nudge: 5,
                format: (hue) => '${hue.round()}°',
                gradient: const LinearGradient(
                  colors: [
                    Color(0xffff0000),
                    Color(0xffffff00),
                    Color(0xff00ff00),
                    Color(0xff00ffff),
                    Color(0xff0000ff),
                    Color(0xffff00ff),
                    Color(0xffff0000),
                  ],
                ),
                thumbColor: HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
                onChanged: (hue) => _move(_hsv.withHue(hue)),
                onChangeEnd: (_) => _end(),
              ),
              const SizedBox(height: 10),
              SquishInput(
                controller: _text,
                focusNode: _typing,
                semanticLabel: theme.words.hexCode,
                style: const TextStyle(fontWeight: FontWeight.w700),
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                  LengthLimitingTextInputFormatter(7),
                  TextInputFormatter.withFunction(
                    (before, after) =>
                        after.copyWith(text: after.text.toUpperCase()),
                  ),
                ],
                onChanged: _type,
              ),
            ],
          ),
        ),
        for (var row = 0; row < presets.length; row += _perRow)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 16 : 10),
            child: Row(
              spacing: 10,
              children: [
                for (var i = row; i < row + _perRow; i++)
                  Expanded(
                    child: i < presets.length
                        ? _Preset(
                            presets[i],
                            chosen: _solid(presets[i].value) == color,
                            onPressed: () {
                              _move(_place(presets[i].value));
                              _end();
                            },
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A small key in a ready-made colour. The chosen one stays halfway down.
class _Preset extends StatelessWidget {
  const _Preset(this.option, {required this.chosen, required this.onPressed});

  final SquishOption<Color> option;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = _solid(option.value);
    final light = color.r * 0.299 + color.g * 0.587 + color.b * 0.114 > 0.75;

    return MergeSemantics(
      child: Semantics(
        selected: chosen,
        child: SquishPressable(
          onPressed: option.enabled ? onPressed : null,
          color: color,
          edgeColor: _edge(color),
          radius: math.min(SquishTheme.of(context).radius * 0.7, 16),
          latched: chosen,
          semanticLabel: option.label,
          child: AspectRatio(
            aspectRatio: 1,
            child: chosen
                ? Center(
                    child: GlyphIcon(
                      Glyph.check,
                      size: 20,
                      stroke: 3.5,
                      color: light
                          ? const Color(0xcc000000)
                          : const Color(0xffffffff),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Every saturation, from left to right, and every brightness, from the bottom to
/// the top, of one hue.
class _Area extends StatefulWidget {
  const _Area({
    required this.hsv,
    required this.height,
    required this.onChanged,
    required this.onEnd,
  });

  final HSVColor hsv;
  final double height;
  final ValueChanged<HSVColor> onChanged;
  final VoidCallback onEnd;

  @override
  State<_Area> createState() => _AreaState();
}

class _AreaState extends State<_Area> with SingleTickerProviderStateMixin {
  static const _thumb = 32.0;

  /// Half a thumb, so the thumb stays inside the colours that it picks from.
  static const _inset = _thumb / 2;

  late final _motion = PressMotion(this);
  bool _focused = false;

  /// Two keys can come before the next frame.
  late HSVColor _latest = widget.hsv;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_Area oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = widget.hsv;
  }

  void _set(double saturation, double value) {
    _latest = _latest
        .withSaturation(saturation.clamp(0.0, 1.0))
        .withValue(value.clamp(0.0, 1.0));
    widget.onChanged(_latest);
  }

  void _moveTo(Offset at) {
    final size = context.size!;
    _set(
      (at.dx - _inset) / math.max(1, size.width - _thumb),
      1 - (at.dy - _inset) / (size.height - _thumb),
    );
  }

  void _nudge(double saturation, double value) {
    _set(_latest.saturation + saturation, _latest.value + value);
    widget.onEnd();
  }

  void _lift() => _motion.settle(0, still: _still);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final step = HardwareKeyboard.instance.isShiftPressed ? 0.1 : 0.01;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _nudge(-step, 0);
      case LogicalKeyboardKey.arrowRight:
        _nudge(step, 0);
      case LogicalKeyboardKey.arrowUp:
        _nudge(0, step);
      case LogicalKeyboardKey.arrowDown:
        _nudge(0, -step);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// What a screen reader finds. It can only change one value at a time.
  Widget _part(String label, double value, ValueChanged<double> nudge) {
    String write(double value) => '${(value.clamp(0.0, 1.0) * 100).round()}%';
    return Expanded(
      child: Semantics(
        container: true,
        slider: true,
        label: label,
        value: write(value),
        increasedValue: write(value + 0.05),
        decreasedValue: write(value - 0.05),
        onIncrease: () => nudge(0.05),
        onDecrease: () => nudge(-0.05),
        child: const SizedBox.expand(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final HSVColor(:hue, :saturation, :value) = widget.hsv;

    final thumb = SquishSurface(
      color: const Color(0xffffffff),
      borderColor: colors.primary.color,
      edgeColor: colors.primary.edge,
      radius: _inset,
      depth: theme.depth,
      press: _motion.press,
      squash: _still ? null : _motion.squash,
      focusColor: _focused ? colors.ring : null,
      child: SizedBox.square(
        dimension: _thumb,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.hsv.toColor(),
            ),
          ),
        ),
      ),
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.precise,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            _HoldRecognizer:
                GestureRecognizerFactoryWithHandlers<_HoldRecognizer>(
                  _HoldRecognizer.new,
                  (hold) => hold
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onStart = (details) {
                      _motion.drop();
                      _moveTo(details.localPosition);
                    }
                    ..onUpdate = ((details) => _moveTo(details.localPosition))
                    ..onEnd = (_) {
                      _lift();
                      widget.onEnd();
                    }
                    ..onCancel = _lift,
                ),
          },
          child: SizedBox(
            height: widget.height,
            child: CustomPaint(
              painter: _AreaPainter(hue: hue, radius: theme.radius),
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: Row(
                        children: [
                          _part(
                            theme.words.saturation,
                            saturation,
                            (by) => _nudge(by, 0),
                          ),
                          _part(
                            theme.words.brightness,
                            value,
                            (by) => _nudge(0, by),
                          ),
                        ],
                      ),
                    ),
                    // Raised above its place, so it is right there when it is
                    // pressed.
                    Positioned(
                      left: saturation * (constraints.maxWidth - _thumb),
                      top: (1 - value) * (widget.height - _thumb) - theme.depth,
                      child: IgnorePointer(child: thumb),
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

/// A finger on the colours can only mean the colours, so it does not wait to see
/// if you want to scroll, or to drag the sheet away.
class _HoldRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _AreaPainter extends CustomPainter {
  const _AreaPainter({required this.hue, required this.radius});

  final double hue;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      box,
      Radius.circular(radius),
    ).scaleRadii();
    final inside = box.deflate(_AreaState._inset);
    final full = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    canvas
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            colors: [const Color(0xffffffff), full],
          ).createShader(inside),
      )
      ..drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xff000000)],
          ).createShader(inside),
      );
  }

  @override
  bool shouldRepaint(_AreaPainter old) =>
      old.hue != hue || old.radius != radius;
}

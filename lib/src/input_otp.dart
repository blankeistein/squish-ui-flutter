import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsValidationResult;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'groove.dart';
import 'text_menu.dart';
import 'theme.dart';

/// A box for every character of a code that someone got by message.
///
/// Phones can fill in the code by themselves, and it can be pasted at once.
///
/// ```dart
/// SquishInputOtp(
///   length: 6,
///   groups: const [3, 3],
///   label: 'Code',
///   error: wrong ? 'That is not the code.' : null,
///   onCompleted: check,
/// )
/// ```
class SquishInputOtp extends StatefulWidget {
  /// Creates the boxes.
  const SquishInputOtp({
    super.key,
    this.length = 6,
    this.groups,
    this.controller,
    this.focusNode,
    this.label,
    this.helper,
    this.error,
    this.semanticLabel,
    this.enabled = true,
    this.autofocus = false,
    this.digitsOnly = true,
    this.obscureText = false,
    this.onChanged,
    this.onCompleted,
  }) : assert(length > 0);

  /// How many characters the code has.
  final int length;

  /// Splits the boxes with a dash, such as `[3, 3]`. Together as many as [length].
  final List<int>? groups;

  /// Holds the code. Without one the field keeps it itself.
  final TextEditingController? controller;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Above the boxes.
  final String? label;

  /// Below the boxes.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the boxes red.
  final String? error;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Whether it can be used.
  final bool enabled;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// Whether it only takes digits, and shows the keyboard for those.
  final bool digitsOnly;

  /// Whether to show dots, for a secret code.
  final bool obscureText;

  /// Called for every change.
  final ValueChanged<String>? onChanged;

  /// Called when the last box is filled.
  final ValueChanged<String>? onCompleted;

  @override
  State<SquishInputOtp> createState() => _SquishInputOtpState();
}

class _SquishInputOtpState extends State<SquishInputOtp> {
  final _text = GlobalKey<EditableTextState>();
  final _controls = _NoHandles();

  TextEditingController? _ownController;
  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(SquishInputOtp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _ownFocus?.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _type() {
    _toEnd();
    _text.currentState?.requestKeyboard();
  }

  /// You always type behind the last character.
  void _toEnd() {
    final end = TextSelection.collapsed(offset: _controller.text.length);
    if (_controller.selection != end) _controller.selection = end;
  }

  void _showMenu() {
    _type();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _text.currentState?.showToolbar(),
    );
  }

  void _onChanged(String code) {
    widget.onChanged?.call(code);
    if (code.length == widget.length) widget.onCompleted?.call(code);
  }

  // Not written inside build, as in SquishInput.
  Widget _menu(BuildContext _, EditableTextState state) =>
      TextMenu(state, SquishTheme.of(context));

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final invalid = widget.error != null;
    const hidden = Color(0x00000000);

    final field = EditableText(
      key: _text,
      controller: _controller,
      focusNode: _focus,
      readOnly: !widget.enabled,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      autocorrect: false,
      enableSuggestions: false,
      showCursor: false,
      keyboardType: widget.digitsOnly ? TextInputType.number : null,
      textCapitalization: TextCapitalization.characters,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        if (widget.digitsOnly)
          FilteringTextInputFormatter.digitsOnly
        else
          FilteringTextInputFormatter.deny(RegExp(r'\s')),
        LengthLimitingTextInputFormatter(widget.length),
      ],
      onChanged: _onChanged,
      onSelectionChanged: (selection, _) {
        // Selecting everything to copy or replace it is fine.
        if (selection.isCollapsed) _toEnd();
      },
      // The boxes show the text.
      style: theme.text(color: hidden),
      cursorColor: hidden,
      backgroundCursorColor: hidden,
      selectionColor: hidden,
      selectionControls: _controls,
      contextMenuBuilder: _menu,
      rendererIgnoresPointer: true,
      mouseCursor: MouseCursor.defer,
    );

    final split = <int>{};
    var at = 0;
    for (final size in widget.groups ?? const <int>[]) {
      split.add(at += size);
    }
    assert(
      widget.groups == null || at == widget.length,
      'The groups have $at boxes, and the code has ${widget.length}.',
    );

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      enabled: widget.enabled,
      onLabelTap: _type,
      child: TextFieldTapRegion(
        child: Opacity(
          opacity: widget.enabled ? 1 : 0.5,
          child: Semantics(
            container: true,
            enabled: widget.enabled,
            label: widget.semanticLabel ?? widget.label,
            validationResult: invalid
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
            child: MouseRegion(
              cursor: widget.enabled
                  ? SystemMouseCursors.text
                  : SystemMouseCursors.basic,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: widget.enabled ? _type : null,
                onLongPress: widget.enabled ? _showMenu : null,
                onSecondaryTapUp: widget.enabled ? (_) => _showMenu() : null,
                child: Stack(
                  children: [
                    Positioned.fill(child: field),
                    ExcludeSemantics(
                      child: ListenableBuilder(
                        listenable: _controller,
                        builder: (context, _) => _boxes(context, split),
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

  Widget _boxes(BuildContext context, Set<int> split) {
    final colors = SquishTheme.of(context).colors;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final code = _controller.text;
    final all =
        _controller.selection.isValid && !_controller.selection.isCollapsed;
    final next = math.min(code.length, widget.length - 1);

    return Row(
      mainAxisSize: MainAxisSize.min,
      // A code reads from left to right in every language.
      textDirection: TextDirection.ltr,
      spacing: wide ? 8 : 6,
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (split.contains(i))
            Container(
              width: wide ? 14 : 8,
              height: 4,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: colors.off,
              ),
            ),
          Flexible(
            child: _Box(
              character: i >= code.length
                  ? null
                  : widget.obscureText
                  ? '•'
                  : code[i],
              active: _focus.hasFocus && (all || i == next),
              invalid: widget.error != null,
              size: wide ? const Size(56, 64) : const Size(48, 58),
            ),
          ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.character,
    required this.active,
    required this.invalid,
    required this.size,
  });

  final String? character;
  final bool active;
  final bool invalid;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = invalid ? colors.destructive.color : colors.primary.color;
    return AnimatedScale(
      // The box you are in hops up a little.
      scale: active && !still ? 1.07 : 1,
      curve: SquishCurves.squish,
      duration: Duration(milliseconds: still ? 0 : 300),
      child: CustomPaint(
        painter: GroovePainter(
          color: colors.card,
          shade: colors.muted,
          radius: theme.radius * 0.8,
          borderColor: active || invalid ? accent : colors.input,
          ringColor: active ? accent.withValues(alpha: 0.4) : null,
        ),
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Center(
            child: character == null
                ? active
                      ? SizedBox(
                          width: 3,
                          height: size.height * 0.42,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              color: accent,
                            ),
                          ),
                        )
                      : null
                : FittedBox(
                    child: Text(
                      character!,
                      style: theme.text(
                        size: size.height * 0.45,
                        lineHeight: size.height * 0.6,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The menu for pasting is all that is needed.
class _NoHandles extends EmptyTextSelectionControls
    with TextSelectionHandleControls {}

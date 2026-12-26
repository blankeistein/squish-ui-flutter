import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'glyph.dart';
import 'opener.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// A button that looks like a field, and opens something to choose from. It stays
/// halfway down while that is open.
class PickerField<R> extends StatefulWidget {
  /// Creates a field.
  const PickerField({
    super.key,
    this.label,
    this.helper,
    this.error,
    this.semanticLabel,
    this.enabled = true,
    this.focusNode,
    this.autofocus = false,
    this.leading,
    required this.text,
    this.textDirection,
    this.content,
    required this.placeholder,
    this.chevron = false,
    this.fill = true,
    required this.height,
    required this.builder,
    this.onPicked,
  });

  /// Above the button.
  final String? label;

  /// Below the button.
  final String? helper;

  /// What is wrong. Shown instead of [helper].
  final String? error;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Whether it can be used.
  final bool enabled;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// Before the text.
  final Widget? leading;

  /// What is chosen, or null for nothing.
  final String? text;

  /// Which way [text] is read, when that is not the way of the app.
  final TextDirection? textDirection;

  /// Shown instead of [text], which screen readers still say. It can have buttons
  /// of its own.
  final Widget? content;

  /// Shown while nothing is chosen.
  final String placeholder;

  /// Whether there is an arrow at the end.
  final bool chevron;

  /// Whether what opens is at least as wide as the button.
  final bool fill;

  /// About how high the thing that opens is, next to the button.
  final double height;

  /// Builds what opens. On a phone that is in a sheet.
  final Widget Function(BuildContext context, {required bool sheet}) builder;

  /// Called with what [builder] gave to [Navigator.pop].
  final ValueChanged<R>? onPicked;

  @override
  State<PickerField<R>> createState() => _PickerFieldState<R>();
}

class _PickerFieldState<R> extends State<PickerField<R>> with OpensPanel {
  Future<void> _show() async {
    final picked = await openPanel<R>(
      label: widget.semanticLabel ?? widget.label ?? widget.placeholder,
      height: widget.height,
      fill: widget.fill,
      builder: widget.builder,
    );
    if (picked != null && mounted) widget.onPicked?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final text = widget.text;
    final line = widget.error != null
        ? colors.destructive.color
        : isOpen
        ? colors.primary.color
        : colors.input;

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      enabled: widget.enabled,
      onLabelTap: _show,
      child: PressDetector(
        onPressed: widget.enabled ? _show : null,
        latched: isOpen,
        button: true,
        expanded: isOpen,
        semanticLabel: widget.semanticLabel ?? widget.label,
        semanticValue: text ?? widget.placeholder,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        builder: (context, state) => SquishSurface(
          color: state.hovered ? colors.muted : colors.card,
          borderColor: line,
          edgeColor: isOpen && widget.error == null
              ? colors.primary.edge
              : line,
          radius: theme.radius,
          depth: theme.depth,
          press: state.press,
          squash: still ? null : state.squash,
          focusColor: state.focused ? colors.ring : null,
          child: ExcludeSemantics(
            excluding: widget.content == null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: widget.content == null
                    ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
                    : const EdgeInsetsDirectional.fromSTEB(8, 7, 16, 7),
                child: Row(
                  spacing: 12,
                  children: [
                    if (widget.leading case final leading?)
                      IconTheme.merge(
                        data: IconThemeData(color: colors.foreground, size: 20),
                        child: leading,
                      ),
                    Expanded(
                      child:
                          widget.content ??
                          Text(
                            text ?? widget.placeholder,
                            textDirection: widget.textDirection,
                            textAlign:
                                Directionality.of(context) == TextDirection.ltr
                                ? TextAlign.left
                                : TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.text(
                              weight: FontWeight.w700,
                              color: text == null
                                  ? colors.mutedForeground
                                  : null,
                            ),
                          ),
                    ),
                    if (widget.chevron)
                      AnimatedRotation(
                        turns: isOpen ? 0.5 : 0,
                        curve: SquishCurves.squish,
                        duration: Duration(milliseconds: still ? 0 : 300),
                        child: GlyphIcon(
                          Glyph.chevron,
                          size: 20,
                          color: colors.mutedForeground,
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

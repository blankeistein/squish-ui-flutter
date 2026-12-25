import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'glyph.dart';
import 'popup.dart';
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

class _PickerFieldState<R> extends State<PickerField<R>> {
  PopupPanelRoute<R>? _route;
  bool get _open => _route != null;

  bool _active = true;
  Rect _place = Rect.zero;

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void dispose() {
    // Without the button there is nothing left to choose for.
    if (_route case final route?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    super.dispose();
  }

  /// Where the button is in [navigator], or where it was.
  Rect _find(NavigatorState navigator) {
    if (!_active) return _place;
    final button = context.findRenderObject()! as RenderBox;
    final screen = navigator.context.findRenderObject()! as RenderBox;
    return _place =
        button.localToGlobal(Offset.zero, ancestor: screen) & button.size;
  }

  Future<void> _show() async {
    if (_open) return;
    // Or the keyboard would come back afterwards.
    final focus = FocusManager.instance.primaryFocus;
    if (focus?.context?.findAncestorStateOfType<EditableTextState>() != null) {
      focus!.unfocus();
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    final sheet = isNarrow(context);
    final route = PopupPanelRoute<R>(
      context: context,
      navigator: navigator,
      place: sheet ? PopupPlace.bottom : PopupPlace.anchor,
      label: widget.semanticLabel ?? widget.label ?? widget.placeholder,
      anchor: () => _find(navigator),
      height: widget.height,
      fill: widget.fill,
      builder: (context) => widget.builder(context, sheet: sheet),
    );
    setState(() => _route = route);
    final picked = await navigator.push(route);
    if (!mounted) return;
    setState(() => _route = null);
    if (picked != null) widget.onPicked?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final text = widget.text;
    final line = widget.error != null
        ? colors.destructive.color
        : _open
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
        latched: _open,
        button: true,
        expanded: _open,
        semanticLabel: widget.semanticLabel ?? widget.label,
        semanticValue: text ?? widget.placeholder,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        builder: (context, state) => SquishSurface(
          color: state.hovered ? colors.muted : colors.card,
          borderColor: line,
          edgeColor: _open && widget.error == null ? colors.primary.edge : line,
          radius: theme.radius,
          depth: theme.depth,
          press: state.press,
          squash: still ? null : state.squash,
          focusColor: state.focused ? colors.ring : null,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    if (widget.leading case final leading?)
                      IconTheme.merge(
                        data: IconThemeData(color: colors.foreground, size: 20),
                        child: leading,
                      ),
                    Expanded(
                      child: Text(
                        text ?? widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.text(
                          weight: FontWeight.w700,
                          color: text == null ? colors.mutedForeground : null,
                        ),
                      ),
                    ),
                    if (widget.chevron)
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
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

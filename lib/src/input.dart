import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show SemanticsValidationResult;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'field.dart';
import 'groove.dart';
import 'surface.dart';
import 'theme.dart';

/// A field to type in. It is sunk in, because you do not press it.
///
/// ```dart
/// SquishInput(
///   label: 'Email',
///   placeholder: 'you@example.com',
///   keyboardType: TextInputType.emailAddress,
///   error: valid ? null : 'That is not an email address.',
///   onChanged: check,
/// )
/// ```
class SquishInput extends StatefulWidget {
  /// Creates a field. It is as wide as it can be.
  const SquishInput({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.leading,
    this.trailing,
    this.semanticLabel,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.minLines,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.style,
    this.padding = 12,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  /// Holds the text. Without one the field keeps the text itself.
  final TextEditingController? controller;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Above the field.
  final String? label;

  /// Inside the field while it is empty.
  final String? placeholder;

  /// Below the field.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the field red.
  final String? error;

  /// Before the text, usually an [Icon].
  final Widget? leading;

  /// After the text, usually an [Icon] or a small ghost button.
  final Widget? trailing;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Whether it can be used.
  final bool enabled;

  /// Whether the text can only be selected and copied.
  final bool readOnly;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  /// Whether to hide the text, for passwords.
  final bool obscureText;

  /// Whether the phone corrects the text.
  final bool autocorrect;

  /// Whether the phone suggests words.
  final bool enableSuggestions;

  /// How many lines it has at least. It grows up to [maxLines].
  final int? minLines;

  /// How many lines it has at most, or null for no limit.
  final int? maxLines;

  /// Where the text goes.
  final TextAlign textAlign;

  /// Changes the look of the text, such as its size or weight.
  final TextStyle? style;

  /// The space above and below the text.
  final double padding;

  /// The kind of keyboard on phones.
  final TextInputType? keyboardType;

  /// The action key of the keyboard on phones.
  final TextInputAction? textInputAction;

  /// When the phone uses capitals.
  final TextCapitalization textCapitalization;

  /// What the phone may fill in, such as [AutofillHints.email].
  final Iterable<String>? autofillHints;

  /// Checks or changes the text while someone types.
  final List<TextInputFormatter>? inputFormatters;

  /// Called for every change.
  final ValueChanged<String>? onChanged;

  /// Called with the action key of the keyboard.
  final ValueChanged<String>? onSubmitted;

  @override
  State<SquishInput> createState() => _SquishInputState();
}

class _SquishInputState extends State<SquishInput>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final editableTextKey = GlobalKey<EditableTextState>();

  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);
  final _controls = _Handles();

  TextEditingController? _ownController;
  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  bool _handles = false;

  @override
  bool get forcePressEnabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  bool get selectionEnabled => widget.enabled;

  @override
  void initState() {
    super.initState();
    _focus
      ..canRequestFocus = widget.enabled
      ..addListener(_changed);
  }

  @override
  void didUpdateWidget(SquishInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && oldWidget.controller != null) {
      _ownController ??= TextEditingController.fromValue(
        oldWidget.controller!.value,
      );
    }
    if (widget.focusNode != oldWidget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
    _focus.canRequestFocus = widget.enabled;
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
    if (!widget.enabled) return;
    if (!_controller.selection.isValid) {
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
    editableTextKey.currentState?.requestKeyboard();
  }

  void _onSelection(TextSelection selection, SelectionChangedCause? cause) {
    final show =
        _gestures.shouldShowSelectionToolbar &&
        cause != SelectionChangedCause.keyboard &&
        !(widget.readOnly && selection.isCollapsed) &&
        (cause == SelectionChangedCause.longPress ||
            _controller.text.isNotEmpty);
    if (show != _handles) setState(() => _handles = show);

    final editable = editableTextKey.currentState;
    if (cause == SelectionChangedCause.longPress) {
      editable?.bringIntoView(selection.extent);
    } else if (cause == SelectionChangedCause.drag && !touchFirst) {
      editable?.hideToolbar();
    }
  }

  void _onHandleTap() {
    if (_controller.selection.isCollapsed) {
      editableTextKey.currentState?.toggleToolbar();
    }
  }

  // Not written inside build: a new function there makes Flutter throw away the
  // open menu and the handles.
  Widget _menu(BuildContext _, EditableTextState state) =>
      _Menu(state, SquishTheme.of(context));

  /// Something at the start or the end, in the middle of a square.
  Widget _side(Widget child, SquishThemeData theme) => IconTheme.merge(
    data: IconThemeData(color: theme.colors.mutedForeground, size: 20),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        // Nothing sticks out of something that is sunk in.
        child: SquishTheme(data: theme.copyWith(depth: 0), child: child),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final invalid = widget.error != null;
    final focused = _focus.hasFocus;
    final style = theme.text().merge(widget.style);
    final accent = invalid ? colors.destructive.color : colors.primary.color;

    final text = RepaintBoundary(
      child: EditableText(
        key: editableTextKey,
        controller: _controller,
        focusNode: _focus,
        readOnly: widget.readOnly || !widget.enabled,
        autofocus: widget.autofocus,
        obscureText: widget.obscureText,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        textAlign: widget.textAlign,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        autofillHints: widget.autofillHints,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: style,
        cursorColor: colors.primaryText,
        cursorWidth: 2.5,
        cursorRadius: const Radius.circular(2),
        cursorOpacityAnimates: defaultTargetPlatform == TargetPlatform.iOS,
        backgroundCursorColor: colors.mutedForeground,
        keyboardAppearance: colors.brightness,
        selectionColor: focused
            ? colors.primary.color.withValues(alpha: 0.35)
            : null,
        selectionControls: _controls,
        showSelectionHandles: _handles,
        onSelectionChanged: _onSelection,
        onSelectionHandleTapped: _onHandleTap,
        contextMenuBuilder: _menu,
        rendererIgnoresPointer: true,
        mouseCursor: MouseCursor.defer,
      ),
    );

    final field = Semantics(
      container: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? widget.label,
      hint: widget.placeholder,
      validationResult: invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      onTap: widget.enabled && !widget.readOnly ? _type : null,
      child: _gestures.buildGestureDetector(
        behavior: HitTestBehavior.translucent,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            widget.leading == null ? 16 : 0,
            widget.padding,
            widget.trailing == null ? 16 : 0,
            widget.padding,
          ),
          child: Stack(
            children: [
              if (widget.placeholder case final placeholder?)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: ValueListenableBuilder(
                      valueListenable: _controller,
                      builder: (context, value, child) =>
                          value.text.isEmpty ? child! : const SizedBox.shrink(),
                      child: Text(
                        placeholder,
                        style: style.copyWith(color: colors.mutedForeground),
                        textAlign: widget.textAlign,
                        maxLines: widget.maxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              text,
            ],
          ),
        ),
      ),
    );

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      enabled: widget.enabled,
      onLabelTap: _type,
      child: TextFieldTapRegion(
        child: IgnorePointer(
          ignoring: !widget.enabled,
          child: Opacity(
            opacity: widget.enabled ? 1 : 0.5,
            child: MouseRegion(
              cursor: SystemMouseCursors.text,
              child: CustomPaint(
                painter: GroovePainter(
                  color: colors.card,
                  shade: colors.muted,
                  radius: theme.radius,
                  borderColor: focused || invalid ? accent : colors.input,
                  ringColor: focused ? accent.withValues(alpha: 0.4) : null,
                ),
                child: Row(
                  children: [
                    if (widget.leading case final leading?)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: _type,
                        child: _side(leading, theme),
                      ),
                    Expanded(child: field),
                    if (widget.trailing case final trailing?)
                      _side(trailing, theme),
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

/// Cut, copy, paste and so on, as a small card.
class _Menu extends StatelessWidget {
  const _Menu(this.editable, this.theme);

  final EditableTextState editable;
  final SquishThemeData theme;

  @override
  Widget build(BuildContext context) {
    // On newer iPhones the menu of the phone itself, which can paste without
    // asking first.
    if (SystemContextMenu.isSupported(context)) {
      return SystemContextMenu.editableText(editableTextState: editable);
    }
    final words = WidgetsLocalizations.of(context);
    final colors = theme.colors;
    final buttons = [
      for (final item in editable.contextMenuButtonItems)
        if (item.label ??
                switch (item.type) {
                  ContextMenuButtonType.cut => words.cutButtonLabel,
                  ContextMenuButtonType.copy => words.copyButtonLabel,
                  ContextMenuButtonType.paste => words.pasteButtonLabel,
                  ContextMenuButtonType.selectAll => words.selectAllButtonLabel,
                  ContextMenuButtonType.lookUp => words.lookUpButtonLabel,
                  ContextMenuButtonType.searchWeb => words.searchWebButtonLabel,
                  ContextMenuButtonType.share => words.shareButtonLabel,
                  _ => null,
                }
            case final label?)
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: item.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Text(
                  label,
                  style: theme.text(
                    size: 14,
                    lineHeight: 20,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    final anchors = editable.contextMenuAnchors;
    final top = MediaQuery.paddingOf(context).top + 8;
    final height = 48 + theme.smallDepth;
    // The handles hang below the text.
    final above = anchors.primaryAnchor - Offset(8, top + 8);
    final below =
        (anchors.secondaryAnchor ?? anchors.primaryAnchor) -
        Offset(8, top - 26);

    return Padding(
      padding: EdgeInsets.fromLTRB(8, top, 8, 8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: above,
          anchorBelow: below,
          fitsAbove: above.dy >= height,
        ),
        child: SquishSurface(
          color: colors.card,
          edgeColor: colors.border,
          borderColor: colors.border,
          radius: theme.radius * 0.8,
          depth: theme.smallDepth,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: buttons),
          ),
        ),
      ),
    );
  }
}

/// The two drops at the ends of selected text, on phones.
class _Handles extends TextSelectionControls with TextSelectionHandleControls {
  static const _size = 22.0;

  // An iPhone shows nothing below the cursor, and a mouse needs no handles.
  bool _hidden(TextSelectionHandleType type) =>
      !touchFirst ||
      (type == TextSelectionHandleType.collapsed &&
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Size getHandleSize(double textLineHeight) =>
      touchFirst ? const Size.square(_size) : Size.zero;

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      switch (type) {
        _ when !touchFirst => Offset.zero,
        TextSelectionHandleType.collapsed => const Offset(_size / 2, -4),
        TextSelectionHandleType.left => const Offset(_size, 0),
        TextSelectionHandleType.right => Offset.zero,
      };

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) {
    if (_hidden(type)) return const SizedBox.shrink();
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: Transform.rotate(
        // The sharp corner points at the text.
        angle: switch (type) {
          TextSelectionHandleType.left => math.pi / 2,
          TextSelectionHandleType.right => 0,
          TextSelectionHandleType.collapsed => math.pi / 4,
        },
        child: SizedBox.square(
          dimension: _size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SquishTheme.of(context).colors.ring,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(_size / 2),
                bottomLeft: Radius.circular(_size / 2),
                bottomRight: Radius.circular(_size / 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

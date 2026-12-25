import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'field.dart';
import 'glyph.dart';
import 'option.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// Chooses one of a list. The list comes up from the bottom on a phone, and
/// opens below the button on a larger screen.
///
/// ```dart
/// SquishSelect(
///   label: 'Language',
///   placeholder: 'Choose a language',
///   value: language,
///   onChanged: (value) => setState(() => language = value),
///   options: const [
///     SquishOption(value: 'id', label: 'Bahasa Indonesia'),
///     SquishOption(value: 'en', label: 'English'),
///   ],
/// )
/// ```
class SquishSelect<T> extends StatefulWidget {
  /// Creates a select. It is disabled when [onChanged] is null, and as wide as it
  /// can be.
  const SquishSelect({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// The chosen one, or null for none.
  final T? value;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// Above the button. Also the title of the list on a phone.
  final String? label;

  /// On the button while nothing is chosen.
  final String? placeholder;

  /// Below the button.
  final String? helper;

  /// What is wrong. Shown instead of [helper], and makes the button red.
  final String? error;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  State<SquishSelect<T>> createState() => _SquishSelectState<T>();
}

class _SquishSelectState<T> extends State<SquishSelect<T>> {
  /// The open list.
  _SelectRoute<T>? _route;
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
    final navigator = Navigator.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final route = _SelectRoute<T>(
      anchor: () => _find(navigator),
      options: widget.options,
      value: widget.value,
      title: widget.label,
      theme: SquishTheme.of(context),
      direction: Directionality.of(context),
      sheet: MediaQuery.sizeOf(context).width < 600,
      still: still,
    );
    setState(() => _route = route);
    final picked = await navigator.push(route);
    if (!mounted) return;
    setState(() => _route = null);
    if (picked != null && picked.$1 != widget.value) {
      widget.onChanged?.call(picked.$1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final index = widget.options.indexWhere((o) => o.value == widget.value);
    final chosen = index < 0 ? null : widget.options[index];
    final line = widget.error != null
        ? colors.destructive.color
        : _open
        ? colors.ring
        : colors.input;

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      enabled: widget.onChanged != null,
      onLabelTap: _show,
      child: PressDetector(
        onPressed: widget.onChanged == null ? null : _show,
        latched: _open,
        button: true,
        expanded: _open,
        semanticLabel: widget.semanticLabel ?? widget.label,
        semanticValue: chosen?.label ?? widget.placeholder,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        builder: (context, state) => SquishSurface(
          color: state.hovered ? colors.muted : colors.card,
          borderColor: line,
          edgeColor: line,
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
                    if (chosen?.leading case final leading?)
                      IconTheme.merge(
                        data: IconThemeData(color: colors.foreground, size: 20),
                        child: leading,
                      ),
                    Expanded(
                      child: Text(
                        chosen?.label ?? widget.placeholder ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.text(
                          weight: FontWeight.w700,
                          color: chosen == null ? colors.mutedForeground : null,
                        ),
                      ),
                    ),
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

/// Gives the choice in a record, because the choice itself can be null.
class _SelectRoute<T> extends PopupRoute<(T,)> {
  _SelectRoute({
    required this.anchor,
    required this.options,
    required this.value,
    required this.title,
    required this.theme,
    required this.direction,
    required this.sheet,
    required this.still,
  });

  final Rect Function() anchor;
  final List<SquishOption<T>> options;
  final T? value;
  final String? title;
  final SquishThemeData theme;
  final TextDirection direction;
  final bool sheet;
  final bool still;

  @override
  Color? get barrierColor => sheet ? const Color(0x80000000) : null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration(
    milliseconds: still
        ? 0
        : sheet
        ? 420
        : 260,
  );

  @override
  Duration get reverseTransitionDuration => Duration(
    milliseconds: still
        ? 0
        : sheet
        ? 240
        : 100,
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final list = _Options<T>(
      options: options,
      value: value,
      large: sheet,
      onPicked: (value) => Navigator.pop(context, (value,)),
    );
    return Directionality(
      textDirection: direction,
      child: SquishTheme(
        data: theme,
        child: sheet
            ? _Sheet(title: title, animation: animation, child: list)
            : _Popover(
                anchor: anchor(),
                rows: options.length,
                animation: animation,
                child: list,
              ),
      ),
    );
  }
}

/// The list itself.
class _Options<T> extends StatefulWidget {
  const _Options({
    required this.options,
    required this.value,
    required this.large,
    required this.onPicked,
  });

  final List<SquishOption<T>> options;
  final T? value;
  final bool large;
  final ValueChanged<T> onPicked;

  @override
  State<_Options<T>> createState() => _OptionsState<T>();
}

class _OptionsState<T> extends State<_Options<T>> {
  final _focus = OptionFocus();

  @override
  void initState() {
    super.initState();
    final chosen = widget.options.indexWhere((o) => o.value == widget.value);
    _focus.update(widget.options, chosen);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final home = _focus.nodes.where((node) => !node.skipTraversal);
      if (!mounted || home.isEmpty) return;
      home.first.requestFocus();
      if (chosen >= 0) _reveal(home.first, alignment: 0.5);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _reveal(FocusNode node, {required double alignment}) {
    if (node.context case final context?) {
      unawaited(Scrollable.ensureVisible(context, alignment: alignment));
    }
  }

  void _step(int index) {
    final node = _focus.nodes[index];
    if (node.context case final context?) {
      // Only scrolls when it is out of view.
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(Scrollable.ensureVisible(context, alignmentPolicy: policy));
      }
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final options = widget.options;
    final result = _focus.onKey(
      event,
      options,
      direction: Directionality.of(context),
      onMove: _step,
    );
    // Typing a letter goes to the next option that starts with it.
    final letter = event.character?.toLowerCase().trim() ?? '';
    if (result == KeyEventResult.handled ||
        event is! KeyDownEvent ||
        letter.isEmpty) {
      return result;
    }
    final from = _focus.nodes.indexWhere((node) => node.hasFocus);
    for (var i = 1; i <= options.length; i++) {
      final to = (from + i) % options.length;
      if (options[to].enabled &&
          options[to].label.toLowerCase().startsWith(letter)) {
        _focus.nodes[to].requestFocus();
        _step(to);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: _onKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, option) in widget.options.indexed)
          PressDetector(
            onPressed: option.enabled
                ? () => widget.onPicked(option.value)
                : null,
            focusNode: _focus.nodes[i],
            button: true,
            selected: option.value == widget.value,
            exclusive: true,
            builder: (context, state) => _row(option, state),
          ),
      ],
    ),
  );

  Widget _row(SquishOption<T> option, PressState state) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final chosen = option.value == widget.value;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius * 0.8),
        color: state.down || state.hovered || state.focused
            ? colors.secondary.color
            : null,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.large ? 52 : 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              if (option.leading case final leading?)
                IconTheme.merge(
                  data: IconThemeData(color: colors.foreground, size: 22),
                  child: leading,
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: theme.text(
                        weight: chosen ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    if (option.description case final description?)
                      Text(
                        description,
                        style: theme.text(
                          size: 14,
                          lineHeight: 20,
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: 24,
                child: chosen
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.primary.color,
                        ),
                        child: Center(
                          child: GlyphIcon(
                            Glyph.check,
                            size: 16,
                            stroke: 3.5,
                            color: colors.primary.foreground,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floats just off the bottom of the screen. Drag it down to close it.
class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.title,
    required this.animation,
    required this.child,
  });

  final String? title;
  final Animation<double> animation;
  final Widget child;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SingleTickerProviderStateMixin {
  late final _drag = AnimationController.unbounded(vsync: this);
  late final _slide = CurvedAnimation(
    parent: widget.animation,
    curve: const Cubic(0.34, 1.2, 0.64, 1),
    reverseCurve: Curves.easeIn,
  );

  @override
  void dispose() {
    _slide.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _onEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed > 600 || (_drag.value > 100 && speed > -100)) {
      Navigator.pop(context);
    } else {
      unawaited(
        _drag.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: const Cubic(0.34, 1.2, 0.64, 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final screen = MediaQuery.of(context);
    final title = widget.title;
    final bottom = math.max(12.0, screen.padding.bottom);

    return Align(
      alignment: Alignment.bottomCenter,
      child: SlideTransition(
        position: _slide.drive(
          Tween(begin: const Offset(0, 1.1), end: Offset.zero),
        ),
        child: AnimatedBuilder(
          animation: _drag,
          builder: (context, child) => Transform.translate(
            // Pulls back when you drag it up.
            offset: Offset(
              0,
              _drag.value > 0 ? _drag.value : -math.sqrt(-_drag.value),
            ),
            child: child,
          ),
          child: GestureDetector(
            onVerticalDragUpdate: (details) =>
                _drag.value += details.primaryDelta!,
            onVerticalDragEnd: _onEnd,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 512,
                  maxHeight: math.max(
                    200,
                    screen.size.height - screen.padding.top - bottom - 56,
                  ),
                ),
                child: SquishSurface(
                  color: colors.card,
                  borderColor: colors.border,
                  edgeColor: colors.border,
                  radius: theme.radius * 1.5,
                  depth: theme.depth,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(theme.radius * 1.5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 12),
                            child: Center(
                              child: Container(
                                width: 48,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: colors.border,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                          if (title != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                              child: Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  style: theme.text(
                                    size: 20,
                                    lineHeight: 26,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          Flexible(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                              child: widget.child,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens below the button, or above it when there is more room there.
class _Popover extends StatelessWidget {
  const _Popover({
    required this.anchor,
    required this.rows,
    required this.animation,
    required this.child,
  });

  final Rect anchor;
  final int rows;
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final screen = MediaQuery.of(context);
    final safe = (screen.padding + screen.viewInsets + const EdgeInsets.all(8))
        .deflateRect(Offset.zero & screen.size);
    final below = safe.bottom - anchor.bottom;
    final above = anchor.top - safe.top;
    final down = below >= rows * 44 + 40 || below >= above;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final width = math.min(anchor.width, safe.width);

    return CustomSingleChildLayout(
      delegate: _PopoverLayout(anchor, safe, down: down, ltr: ltr),
      child: FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.scale(
            alignment: down ? Alignment.topCenter : Alignment.bottomCenter,
            // Springs open, but does not bounce on its way out.
            scale: animation.status == AnimationStatus.reverse
                ? 0.95 + 0.05 * animation.value
                : 0.85 + 0.15 * SquishCurves.release.transform(animation.value),
            child: child,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: width),
            child: IntrinsicWidth(
              child: SquishSurface(
                color: colors.card,
                borderColor: colors.border,
                edgeColor: colors.border,
                radius: theme.radius * 0.8 + 6,
                depth: theme.depth,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radius * 0.8 + 4),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(4),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  const _PopoverLayout(
    this.anchor,
    this.safe, {
    required this.down,
    required this.ltr,
  });

  static const _gap = 8.0;

  final Rect anchor;
  final Rect safe;
  final bool down;
  final bool ltr;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: safe.width,
        maxHeight: math.max(
          100,
          (down ? safe.bottom - anchor.bottom : anchor.top - safe.top) - _gap,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (ltr ? anchor.left : anchor.right - childSize.width).clamp(
      safe.left,
      math.max(safe.left, safe.right - childSize.width),
    ),
    down ? anchor.bottom + _gap : anchor.top - _gap - childSize.height,
  );

  @override
  bool shouldRelayout(_PopoverLayout old) =>
      old.anchor != anchor ||
      old.safe != safe ||
      old.down != down ||
      old.ltr != ltr;
}

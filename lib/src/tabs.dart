import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'groove.dart';
import 'option.dart';
import 'press.dart';
import 'theme.dart';

/// The look of [SquishTabs].
enum SquishTabsVariant {
  /// A keycap that slides through a groove.
  keycap,

  /// A thick line below the chosen tab.
  line,
}

/// Switches between parts of a screen. Show the part that belongs to [value]
/// yourself, below the tabs.
///
/// ```dart
/// SquishTabs(
///   value: tab,
///   onChanged: (value) => setState(() => tab = value),
///   options: const [
///     SquishOption(value: 'week', label: 'Week'),
///     SquishOption(value: 'month', label: 'Month'),
///   ],
/// )
/// ```
class SquishTabs<T> extends StatefulWidget {
  /// Creates the tabs. When they do not fit, you can scroll them sideways.
  const SquishTabs({
    super.key,
    required this.value,
    required this.onChanged,
    required this.options,
    this.variant = SquishTabsVariant.keycap,
    this.expand = false,
    this.semanticLabel,
  });

  /// The chosen tab.
  final T value;

  /// Called with the new tab.
  final ValueChanged<T> onChanged;

  /// The tabs.
  final List<SquishOption<T>> options;

  /// The look.
  final SquishTabsVariant variant;

  /// Whether the tabs fill the width, all equally wide.
  final bool expand;

  /// What a screen reader calls the tabs.
  final String? semanticLabel;

  @override
  State<SquishTabs<T>> createState() => _SquishTabsState<T>();
}

class _SquishTabsState<T> extends State<SquishTabs<T>>
    with SingleTickerProviderStateMixin {
  static const _curve = Cubic(0.34, 1.15, 0.64, 1);

  final _focus = OptionFocus();
  final _row = GlobalKey();
  final _tabs = <GlobalKey>[];
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  /// Where the keycap comes from, and where it was drawn last.
  Rect? _from;
  Rect? _shown;

  int get _chosen =>
      widget.options.indexWhere((option) => option.value == widget.value);

  @override
  void didUpdateWidget(SquishTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    _from = _shown;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _move.value = 1;
    } else {
      unawaited(_move.forward(from: 0));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    _focus.dispose();
    _move.dispose();
    super.dispose();
  }

  /// Scrolls the chosen tab into view, without scrolling the page.
  void _reveal() {
    if (!mounted || widget.expand || _chosen < 0) return;
    final tab = _tabs[_chosen].currentContext;
    if (tab == null) return;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    unawaited(
      Scrollable.of(tab).position.ensureVisible(
        tab.findRenderObject()!,
        alignment: 0.5,
        duration: Duration(milliseconds: still ? 0 : 300),
        curve: Curves.easeOut,
      ),
    );
  }

  /// Where the keycap is. Only works while painting, when every size is known.
  Rect? _place() {
    if (_chosen < 0) return _shown = null;
    final row = _row.currentContext!.findRenderObject()! as RenderBox;
    final tab = _tabs[_chosen].currentContext!.findRenderObject()! as RenderBox;
    final to = tab.localToGlobal(Offset.zero, ancestor: row) & tab.size;
    return _shown = Rect.lerp(_from ?? to, to, _curve.transform(_move.value));
  }

  void _choose(int index) {
    final value = widget.options[index].value;
    if (value != widget.value) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final options = widget.options;
    final chosen = _chosen;
    final keycap = widget.variant == SquishTabsVariant.keycap;
    _focus.update(options, chosen);
    while (_tabs.length < options.length) {
      _tabs.add(GlobalKey());
    }

    Widget row = CustomPaint(
      key: _row,
      painter: _KeycapPainter(
        place: _place,
        move: _move,
        color: colors.primary.color,
        edge: keycap ? colors.primary.edge : null,
        depth: theme.smallDepth,
        radius: theme.radius * 0.8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: keycap ? 0 : 4,
        children: [
          for (final (i, option) in options.indexed)
            if (_tab(theme, option, i, i == chosen) case final tab)
              if (widget.expand) Expanded(child: tab) else tab,
        ],
      ),
    );
    // Inside the scroll view, because only tabs may be directly in a tab bar.
    row = Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.tabBar,
      label: widget.semanticLabel,
      child: row,
    );
    final padding = EdgeInsets.all(keycap ? 6 : 0);
    if (widget.expand) {
      row = Padding(padding: padding, child: row);
    } else {
      row = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: row,
      );
    }
    if (keycap) {
      final radius = theme.radius * 0.8 + 6;
      row = CustomPaint(
        painter: GroovePainter(
          color: colors.secondary.color,
          shade: colors.secondary.edge,
          radius: radius,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: row,
        ),
      );
    }

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) => _focus.onKey(
        event,
        options,
        direction: Directionality.of(context),
        onMove: _choose,
      ),
      child: row,
    );
  }

  Widget _tab(
    SquishThemeData theme,
    SquishOption<T> option,
    int index,
    bool chosen,
  ) {
    final colors = theme.colors;
    final keycap = widget.variant == SquishTabsVariant.keycap;
    final depth = theme.smallDepth;

    return PressDetector(
      key: _tabs[index],
      onPressed: option.enabled ? () => _choose(index) : null,
      selected: chosen,
      role: SemanticsRole.tab,
      focusNode: _focus.nodes[index],
      builder: (context, state) {
        final color = chosen
            ? (keycap ? colors.primary.foreground : colors.foreground)
            : state.hovered
            ? colors.foreground
            : colors.mutedForeground;
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radius * 0.8),
            border: state.focused
                ? Border.all(color: colors.foreground, width: 3)
                : null,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: keycap ? 40 : 48),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                widget.expand ? 6 : 20,
                4,
                widget.expand ? 6 : 20,
                4 + (keycap ? depth : 6),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: AnimatedBuilder(
                  animation: state.press,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, depth * state.press.value),
                    child: child,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(color: color, size: 20),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        ?option.leading,
                        Flexible(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: theme.text(
                              lineHeight: 22,
                              weight: FontWeight.w700,
                              color: color,
                            ),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            child: Text(option.label),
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
      },
    );
  }
}

class _KeycapPainter extends CustomPainter {
  _KeycapPainter({
    required this.place,
    required Listenable move,
    required this.color,
    required this.edge,
    required this.depth,
    required this.radius,
  }) : super(repaint: move);

  final Rect? Function() place;
  final Color color;

  /// The side of the keycap, or null for a line.
  final Color? edge;
  final double depth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = place();
    if (box == null) return;
    if (edge case final edge?) {
      final face = RRect.fromLTRBR(
        box.left,
        box.top,
        box.right,
        box.bottom - depth,
        Radius.circular(radius),
      );
      canvas
        ..drawRRect(face.shift(Offset(0, depth)), Paint()..color = edge)
        ..drawRRect(face, Paint()..color = color);
    } else {
      canvas.drawRRect(
        RRect.fromLTRBR(
          box.left,
          box.bottom - 6,
          box.right,
          box.bottom,
          const Radius.circular(3),
        ),
        Paint()..color = color,
      );
    }
  }

  // The tabs may have moved.
  @override
  bool shouldRepaint(_KeycapPainter old) => true;
}

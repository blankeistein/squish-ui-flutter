import 'dart:async';

import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'glyph.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// One part of a [SquishAccordion].
@immutable
class SquishAccordionItem {
  /// Creates a part that shows [child] when you open it.
  const SquishAccordionItem({
    required this.title,
    this.leading,
    this.enabled = true,
    required this.child,
  });

  /// Always in sight.
  final String title;

  /// Before the [title], usually an [Icon].
  final Widget? leading;

  /// Whether you can open and close it.
  final bool enabled;

  /// What opens.
  final Widget child;
}

/// Cards that open when you press them, such as questions and their answers. An
/// open card stays halfway down.
///
/// ```dart
/// SquishAccordion(
///   items: const [
///     SquishAccordionItem(
///       title: 'Can I change the colour?',
///       child: Text('Yes, one seed colour changes everything.'),
///     ),
///   ],
/// )
/// ```
class SquishAccordion extends StatefulWidget {
  /// Creates an accordion.
  const SquishAccordion({
    super.key,
    required this.items,
    this.multiple = false,
    this.initiallyOpen = const {},
    this.onChanged,
  });

  /// The parts.
  final List<SquishAccordionItem> items;

  /// Whether several can be open. Otherwise opening one closes the other.
  final bool multiple;

  /// The indexes of what is open at first.
  final Set<int> initiallyOpen;

  /// Called with the indexes of everything that is open.
  final ValueChanged<Set<int>>? onChanged;

  @override
  State<SquishAccordion> createState() => _SquishAccordionState();
}

class _SquishAccordionState extends State<SquishAccordion> {
  late Set<int> _open = {...widget.initiallyOpen};

  void _toggle(int index) {
    final others = widget.multiple
        ? _open.where((i) => i != index)
        : const <int>[];
    setState(() => _open = {...others, if (!_open.contains(index)) index});
    widget.onChanged?.call({..._open});
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      for (final (i, item) in widget.items.indexed)
        _Item(item: item, open: _open.contains(i), onToggle: () => _toggle(i)),
    ],
  );
}

class _Item extends StatefulWidget {
  const _Item({required this.item, required this.open, required this.onToggle});

  final SquishAccordionItem item;
  final bool open;
  final VoidCallback onToggle;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> with TickerProviderStateMixin {
  // The title moves the whole card.
  late final _motion = PressMotion(this, rest: widget.open ? 0.5 : 0);
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 200),
    value: widget.open ? 1 : 0,
  );
  late final _height = CurvedAnimation(
    parent: _reveal,
    curve: const Cubic(0.34, 1.15, 0.64, 1),
    reverseCurve: Curves.easeIn,
  );

  @override
  void didUpdateWidget(_Item oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open == widget.open) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _reveal.value = widget.open ? 1 : 0;
    } else {
      unawaited(widget.open ? _reveal.forward() : _reveal.reverse());
    }
  }

  @override
  void dispose() {
    _height.dispose();
    _reveal.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return SquishSurface(
      color: colors.card,
      borderColor: colors.border,
      edgeColor: colors.border,
      radius: theme.radius,
      depth: theme.depth,
      press: _motion.press,
      squash: still ? null : _motion.squash,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PressDetector(
            onPressed: widget.item.enabled ? widget.onToggle : null,
            latched: widget.open,
            motion: _motion,
            button: true,
            expanded: widget.open,
            builder: (context, state) => _title(theme, state, still: still),
          ),
          AnimatedBuilder(
            animation: _reveal,
            // Not in the tree while it is closed.
            builder: (context, child) => _reveal.isDismissed
                ? const SizedBox.shrink()
                : ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: _height.value,
                      child: child,
                    ),
                  ),
            child: ExcludeFocus(
              excluding: !widget.open,
              child: ExcludeSemantics(
                excluding: !widget.open,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DefaultTextStyle.merge(
                      style: theme.text(color: colors.mutedForeground),
                      child: widget.item.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(
    SquishThemeData theme,
    PressState state, {
    required bool still,
  }) {
    final colors = theme.colors;
    final fill = widget.open ? colors.primary : colors.secondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius),
        color: state.hovered ? colors.muted : null,
        border: state.focused
            ? Border.all(color: colors.ring, width: 3)
            : state.hovered
            // The outline of the card, which would be covered otherwise.
            ? Border.all(color: colors.border, width: 2)
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 14, 12),
          child: Row(
            spacing: 12,
            children: [
              if (widget.item.leading case final leading?)
                IconTheme.merge(
                  data: IconThemeData(color: colors.primary.color, size: 26),
                  child: leading,
                ),
              Expanded(
                child: Text(
                  widget.item.title,
                  style: theme.text(lineHeight: 22, weight: FontWeight.w700),
                ),
              ),
              AnimatedRotation(
                turns: widget.open ? 0.5 : 0,
                curve: SquishCurves.squish,
                duration: Duration(milliseconds: still ? 0 : 300),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill.color,
                  ),
                  child: GlyphIcon(
                    Glyph.chevron,
                    size: 20,
                    stroke: 3,
                    color: fill.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'keycap.dart';
import 'option.dart';
import 'press.dart';
import 'theme.dart';

/// One of the places in a [SquishNavBar].
@immutable
class SquishNavItem<T> {
  /// Creates a place.
  const SquishNavItem({
    required this.value,
    required this.label,
    required this.icon,
    this.chosenIcon,
    this.badge,
  });

  /// What you get when it is chosen.
  final T value;

  /// Below the [icon]. Keep it to one short word.
  final String label;

  /// Usually an [Icon].
  final Widget icon;

  /// Shown instead of [icon] while this is chosen, for example a filled one.
  final Widget? chosenIcon;

  /// On the corner of the icon, such as the number of new messages. An empty text
  /// makes a dot.
  final String? badge;
}

/// The main places of an app, at the bottom of the screen. A keycap slides to the
/// chosen one.
///
/// ```dart
/// Scaffold(
///   body: pages[page],
///   bottomNavigationBar: SquishNavBar(
///     value: page,
///     onChanged: (value) => setState(() => page = value),
///     items: const [
///       SquishNavItem(value: 0, label: 'Home', icon: Icon(Icons.home)),
///       SquishNavItem(value: 1, label: 'You', icon: Icon(Icons.person)),
///     ],
///   ),
/// )
/// ```
class SquishNavBar<T> extends StatefulWidget {
  /// Creates a bar. Use it for three to five places.
  const SquishNavBar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.items,
    this.semanticLabel,
  });

  /// The chosen place.
  final T value;

  /// Called with the place that is pressed, also when that is the chosen one. You
  /// can scroll to the top then.
  final ValueChanged<T> onChanged;

  /// The places.
  final List<SquishNavItem<T>> items;

  /// What a screen reader calls the bar.
  final String? semanticLabel;

  static final _bars = <State<StatefulWidget>>{};

  /// How much of the bottom of [navigator] is covered by a bar on the page that
  /// is in sight. Toasts go above it.
  static double heightAtBottom(NavigatorState navigator) {
    var height = 0.0;
    final screen = navigator.context.findRenderObject();
    if (screen is! RenderBox || !screen.hasSize) return 0;
    for (final bar in _bars) {
      final context = bar.context;
      final box = context.findRenderObject();
      if (box is! RenderBox ||
          !box.hasSize ||
          Navigator.of(context, rootNavigator: true) != navigator ||
          !(ModalRoute.of(context)?.isCurrent ?? true)) {
        continue;
      }
      final top = box.localToGlobal(Offset.zero, ancestor: screen).dy;
      // Something in the middle of a page is not in the way.
      if (top + box.size.height >= screen.size.height - 1) {
        height = math.max(height, screen.size.height - top);
      }
    }
    return height;
  }

  @override
  State<SquishNavBar<T>> createState() => _SquishNavBarState<T>();
}

class _SquishNavBarState<T> extends State<SquishNavBar<T>> {
  final _focus = OptionFocus();
  final _keys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    SquishNavBar._bars.add(this);
  }

  @override
  void dispose() {
    SquishNavBar._bars.remove(this);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final items = widget.items;
    final chosen = items.indexWhere((item) => item.value == widget.value);
    final options = [
      for (final item in items)
        SquishOption(value: item.value, label: item.label),
    ];
    _focus.update(options, chosen);
    while (_keys.length < items.length) {
      _keys.add(GlobalKey());
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onKeyEvent: (_, event) => _focus.onKey(
                  event,
                  options,
                  direction: Directionality.of(context),
                ),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  role: SemanticsRole.tabBar,
                  label: widget.semanticLabel,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: SlidingKeycap(
                      value: widget.value,
                      chosen: chosen,
                      keys: _keys,
                      color: colors.primary.color,
                      edge: colors.primary.edge,
                      depth: theme.smallDepth,
                      radius: theme.radius * 0.8,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, item) in items.indexed)
                            Expanded(child: _item(theme, item, i, i == chosen)),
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

  Widget _item(
    SquishThemeData theme,
    SquishNavItem<T> item,
    int index,
    bool chosen,
  ) {
    final colors = theme.colors;
    final depth = theme.smallDepth;
    return PressDetector(
      onPressed: () => widget.onChanged(item.value),
      selected: chosen,
      role: SemanticsRole.tab,
      focusNode: _focus.nodes[index],
      builder: (context, state) {
        final icon = chosen ? item.chosenIcon ?? item.icon : item.icon;
        return Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.radius * 0.8),
                  border: state.focused
                      ? Border.all(color: colors.foreground, width: 3)
                      : null,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 64),
                  child: SizedBox(
                    key: _keys[index],
                    width: double.infinity,
                    height: 36 + depth,
                    child: AnimatedBuilder(
                      animation: state.press,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, depth * state.press.value),
                        child: child,
                      ),
                      child: Padding(
                        padding: EdgeInsets.only(bottom: depth),
                        child: Center(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconTheme.merge(
                                data: IconThemeData(
                                  size: 28,
                                  color: chosen
                                      ? colors.primary.foreground
                                      : state.hovered
                                      ? colors.foreground
                                      : colors.mutedForeground,
                                ),
                                child: icon,
                              ),
                              if (item.badge case final badge?)
                                PositionedDirectional(
                                  start: badge.isEmpty ? 18 : 15,
                                  top: badge.isEmpty ? -2 : -7,
                                  child: _Count(badge),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                item.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: theme.text(
                  size: 13,
                  lineHeight: 18,
                  weight: chosen ? FontWeight.w800 : FontWeight.w700,
                  color: chosen ? colors.foreground : colors.mutedForeground,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The badge on an icon.
class _Count extends StatelessWidget {
  const _Count(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final size = text.isEmpty ? 14.0 : 22.0;
    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: EdgeInsets.symmetric(horizontal: text.isEmpty ? 0 : 5),
      decoration: ShapeDecoration(
        color: colors.destructive.color,
        shape: StadiumBorder(side: BorderSide(color: colors.card, width: 2)),
      ),
      child: text.isEmpty
          ? null
          : Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: theme.text(
                size: 12,
                lineHeight: 22,
                weight: FontWeight.w800,
                color: colors.destructive.foreground,
              ),
            ),
    );
  }
}

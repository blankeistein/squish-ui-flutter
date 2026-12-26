import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'count_badge.dart';
import 'glyph.dart';
import 'nav_bar.dart';
import 'popup.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';
import 'tooltip.dart';

/// Places of an app that belong together, in a [SquishSidebar].
@immutable
class SquishSidebarGroup<T> {
  /// Creates a group.
  const SquishSidebarGroup({this.label, required this.items});

  /// Above the places.
  final String? label;

  /// The places. A [SquishNavBar] has the same ones.
  final List<SquishNavItem<T>> items;
}

/// What [SquishSidebar.of] gives.
abstract interface class SquishSidebarControls {
  /// Whether the sidebar is a drawer, because the screen is small.
  bool get isDrawer;

  /// Whether the names of the places are in sight.
  bool get isOpen;

  /// Opens or closes it.
  void toggle();
}

/// The places of an app, next to the page. On a phone they are in a drawer, and a
/// [SquishSidebarTrigger] on your page opens it.
///
/// ```dart
/// SquishSidebar(
///   value: page,
///   onChanged: (value) => setState(() => page = value),
///   groups: const [
///     SquishSidebarGroup(
///       label: 'Kitchen',
///       items: [
///         SquishNavItem(value: 0, label: 'Recipes', icon: Icon(Icons.menu_book)),
///         SquishNavItem(value: 1, label: 'Shopping', icon: Icon(Icons.list)),
///       ],
///     ),
///   ],
///   child: pages[page],
/// )
/// ```
class SquishSidebar<T> extends StatefulWidget {
  /// Creates a sidebar with a page next to it.
  const SquishSidebar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.groups,
    this.header,
    this.footer,
    this.floating = false,
    this.initiallyOpen = true,
    this.onOpenChanged,
    this.width = 272,
    this.breakpoint = 768,
    this.semanticLabel,
    required this.child,
  });

  /// The chosen place.
  final T value;

  /// Called with the place that is pressed.
  final ValueChanged<T> onChanged;

  /// The places.
  final List<SquishSidebarGroup<T>> groups;

  /// Above the places, such as your logo and name. Only its first 48 pixels are in
  /// sight while the sidebar is closed.
  final Widget? header;

  /// Below the places, such as who is logged in. The same goes for it.
  final Widget? footer;

  /// Whether it is a raised card with space around it.
  final bool floating;

  /// Whether it starts with the names in sight. Without them only the icons are
  /// left. A drawer always starts closed.
  final bool initiallyOpen;

  /// Called when someone opens or closes it on a large screen, so you can remember
  /// it.
  final ValueChanged<bool>? onOpenChanged;

  /// How wide it is while it is open.
  final double width;

  /// On a screen that is narrower than this it is a drawer.
  final double breakpoint;

  /// What a screen reader calls it. "Menu" by default.
  final String? semanticLabel;

  /// The page.
  final Widget child;

  /// Opens and closes the sidebar around [context].
  static SquishSidebarControls of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_Scope>();
    assert(scope != null, 'There is no SquishSidebar above this widget.');
    return scope!.controls;
  }

  @override
  State<SquishSidebar<T>> createState() => _SquishSidebarState<T>();
}

class _SquishSidebarState<T> extends State<SquishSidebar<T>>
    implements SquishSidebarControls {
  final _page = GlobalKey();
  late bool _open = widget.initiallyOpen;
  PopupPanelRoute<(T,)>? _drawer;

  @override
  bool isDrawer = false;

  @override
  bool get isOpen => isDrawer ? _drawer != null : _open;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    isDrawer = MediaQuery.sizeOf(context).width < widget.breakpoint;
    if (!isDrawer) _dropDrawer();
  }

  @override
  void dispose() {
    _dropDrawer();
    super.dispose();
  }

  void _dropDrawer() {
    final route = _drawer;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void toggle() {
    if (!isDrawer) {
      setState(() => _open = !_open);
      widget.onOpenChanged?.call(_open);
    } else if (_drawer == null) {
      unawaited(_showDrawer());
    } else {
      _drawer!.navigator?.pop();
    }
  }

  Future<void> _showDrawer() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final screen = MediaQuery.sizeOf(context).width;
    // Room to tap next to it.
    final width = math.min(widget.width + 28, screen - 64);
    final route = PopupPanelRoute<(T,)>(
      context: context,
      navigator: navigator,
      place: PopupPlace.start,
      label: widget.semanticLabel ?? SquishTheme.of(context).words.menu,
      builder: (context) => SizedBox(
        width: width,
        child: _Places<T>(
          sidebar: widget,
          open: true,
          width: width - 24,
          padding: const EdgeInsets.all(12),
          onChosen: (value) => Navigator.pop(context, (value,)),
        ),
      ),
    );
    setState(() => _drawer = route);
    final picked = await navigator.push(route);
    if (!mounted) return;
    setState(() => _drawer = null);
    if (picked != null) widget.onChanged(picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    isDrawer = screen.size.width < widget.breakpoint;

    return _Scope(
      controls: this,
      isDrawer: isDrawer,
      isOpen: isOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isDrawer) _bar(),
          Expanded(
            child: MediaQuery(
              key: _page,
              // The sidebar is already next to a notch.
              data: isDrawer
                  ? screen
                  : screen.removePadding(removeLeft: ltr, removeRight: !ltr),
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar() {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final safe = MediaQuery.paddingOf(context);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final notch = ltr ? safe.left : safe.right;
    final floating = widget.floating;
    final inside = widget.width - 24;
    final time = Duration(milliseconds: still ? 0 : 300);
    const curve = Cubic(0.22, 1, 0.36, 1);

    final places = Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel ?? theme.words.menu,
      child: _Places<T>(
        sidebar: widget,
        open: _open,
        width: inside,
        padding: floating
            ? const EdgeInsets.all(12)
            : EdgeInsets.fromLTRB(12, safe.top + 12, 12, safe.bottom + 12),
        onChosen: widget.onChanged,
      ),
    );

    final sized = AnimatedContainer(
      width: (_open ? inside : 48) + 24 + (floating ? 4 : 2),
      duration: time,
      curve: curve,
      child: floating
          ? SquishSurface(
              color: colors.card,
              borderColor: colors.border,
              edgeColor: colors.border,
              radius: theme.radius * 1.35,
              depth: theme.depth,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    math.max(0, theme.radius * 1.35 - 2),
                  ),
                  child: places,
                ),
              ),
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                color: colors.card,
                border: BorderDirectional(
                  end: BorderSide(color: colors.border, width: 2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 2),
                child: places,
              ),
            ),
    );

    if (!floating) {
      return ColoredBox(
        color: colors.card,
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: notch),
          child: sized,
        ),
      );
    }
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        math.max(12, notch),
        math.max(12, safe.top),
        0,
        math.max(12, safe.bottom),
      ),
      child: sized,
    );
  }
}

/// Opens and closes the [SquishSidebar] around it.
class SquishSidebarTrigger extends StatelessWidget {
  /// Creates a button. Put it at the top of your page.
  const SquishSidebarTrigger({
    super.key,
    this.variant = SquishButtonVariant.outline,
    this.size = SquishButtonSize.small,
    this.semanticLabel,
  });

  /// The look.
  final SquishButtonVariant variant;

  /// The size.
  final SquishButtonSize size;

  /// What a screen reader says. "Menu" by default.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sidebar = SquishSidebar.of(context);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return Semantics(
      expanded: sidebar.isOpen,
      child: SquishButton.icon(
        variant: variant,
        size: size,
        onPressed: sidebar.toggle,
        icon: Transform.flip(
          flipX: !ltr,
          child: const GlyphIcon(Glyph.panel, stroke: 2.5),
        ),
        semanticLabel: semanticLabel ?? SquishTheme.of(context).words.menu,
      ),
    );
  }
}

class _Scope extends InheritedWidget {
  const _Scope({
    required this.controls,
    required this.isDrawer,
    required this.isOpen,
    required super.child,
  });

  final SquishSidebarControls controls;
  final bool isDrawer;
  final bool isOpen;

  @override
  bool updateShouldNotify(_Scope old) =>
      isDrawer != old.isDrawer || isOpen != old.isOpen;
}

/// What is on the sidebar. Everything is as wide as when it is open, so nothing
/// moves while the rest of it slides out of sight.
class _Places<T> extends StatelessWidget {
  const _Places({
    required this.sidebar,
    required this.open,
    required this.width,
    required this.padding,
    required this.onChosen,
  });

  final SquishSidebar<T> sidebar;
  final bool open;
  final double width;
  final EdgeInsets padding;
  final ValueChanged<T> onChosen;

  Widget _full(Widget child) => ClipRect(
    child: OverflowBox(
      fit: OverflowBoxFit.deferToChild,
      alignment: AlignmentDirectional.centerStart,
      minWidth: width,
      maxWidth: width,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final time = Duration(milliseconds: still ? 0 : 220);
    final sides = EdgeInsets.symmetric(horizontal: padding.left);

    return DefaultTextStyle(
      style: theme.text(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: padding.top),
          if (sidebar.header case final header?)
            Padding(
              padding: sides + const EdgeInsets.only(bottom: 12),
              child: _full(header),
            ),
          Expanded(
            child: ScrollConfiguration(
              // It would cover the icons.
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: open),
              child: SingleChildScrollView(
                padding: sides,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    for (final group in sidebar.groups)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 4,
                        children: [
                          if (group.label case final label?)
                            _label(theme, label, time),
                          for (final item in group.items)
                            _place(theme, item, time),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (sidebar.footer case final footer?)
            Padding(
              padding: sides + const EdgeInsets.only(top: 12),
              child: _full(footer),
            ),
          SizedBox(height: padding.bottom),
        ],
      ),
    );
  }

  Widget _label(SquishThemeData theme, String label, Duration time) =>
      ExcludeSemantics(
        excluding: !open,
        child: ClipRect(
          child: AnimatedAlign(
            alignment: AlignmentDirectional.topStart,
            heightFactor: open ? 1 : 0,
            duration: time,
            curve: Curves.easeOut,
            child: AnimatedOpacity(
              opacity: open ? 1 : 0,
              duration: time,
              child: _full(
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.text(
                      size: 14,
                      lineHeight: 20,
                      weight: FontWeight.w700,
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _place(SquishThemeData theme, SquishNavItem<T> item, Duration time) {
    final colors = theme.colors;
    final chosen = item.value == sidebar.value;
    final radius = BorderRadius.circular(theme.radius * 0.8);
    final badge = item.badge;

    Widget fades(bool shown, Widget child) =>
        AnimatedOpacity(opacity: shown ? 1 : 0, duration: time, child: child);

    return SquishTooltip(
      message: item.label,
      beside: true,
      enabled: !open,
      child: PressDetector(
        onPressed: () => onChosen(item.value),
        button: true,
        selected: chosen,
        semanticLabel: badge == null || badge.isEmpty
            ? item.label
            : '${item.label}, $badge',
        builder: (context, state) => ExcludeSemantics(
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: state.focused
                  ? Border.all(color: colors.ring, width: 3)
                  : null,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                color: chosen || state.down
                    ? colors.secondary.color
                    : state.hovered
                    ? colors.muted
                    : null,
              ),
              child: _full(
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 48,
                        child: Stack(
                          children: [
                            Center(
                              child: IconTheme.merge(
                                data: IconThemeData(
                                  size: 26,
                                  color: chosen
                                      ? colors.primary.color
                                      : colors.mutedForeground,
                                ),
                                child: chosen
                                    ? item.chosenIcon ?? item.icon
                                    : item.icon,
                              ),
                            ),
                            if (badge != null)
                              PositionedDirectional(
                                top: 5,
                                end: 5,
                                child: fades(!open, const CountBadge('')),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: fades(
                          open,
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.text(
                              weight: FontWeight.w700,
                              color: chosen
                                  ? colors.secondary.foreground
                                  : colors.foreground,
                            ),
                          ),
                        ),
                      ),
                      if (badge != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: fades(open, CountBadge(badge)),
                        ),
                    ],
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

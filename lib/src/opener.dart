import 'package:flutter/widgets.dart';

import 'popup.dart';

/// Builds what is on a panel, which is a [sheet] on a phone.
typedef PanelBuilder =
    Widget Function(BuildContext context, {required bool sheet});

/// Opens a panel next to a control, or from the bottom on a phone.
mixin OpensPanel<W extends StatefulWidget> on State<W> {
  PopupPanelRoute<Object?>? _route;

  /// Whether the panel is open.
  bool get isOpen => _route != null;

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
    // Without the control there is nothing left to choose for.
    if (_route case final route?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    super.dispose();
  }

  /// Where the control is in [navigator], or where it was.
  Rect _find(NavigatorState navigator, Offset? at) {
    if (!_active) return _place;
    final control = context.findRenderObject()! as RenderBox;
    final screen = navigator.context.findRenderObject()! as RenderBox;
    if (at != null) return _place = screen.globalToLocal(at) & Size.zero;
    return _place =
        control.localToGlobal(Offset.zero, ancestor: screen) & control.size;
  }

  /// Opens it, and gives what was passed to [Navigator.pop]. The panel is about
  /// [height] high, and at least as wide as the control when [fill] is true. It
  /// opens next to a point on the screen when you give [at].
  Future<R?> openPanel<R>({
    required String? label,
    required double height,
    required bool fill,
    Offset? at,
    required PanelBuilder builder,
  }) async {
    if (isOpen) return null;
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
      label: label,
      anchor: () => _find(navigator, at),
      height: height,
      fill: fill,
      builder: (context) => builder(context, sheet: sheet),
    );
    setState(() => _route = route);
    final result = await navigator.push(route);
    if (mounted) setState(() => _route = null);
    return result;
  }
}

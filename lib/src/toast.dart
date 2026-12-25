import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'colors.dart';
import 'glyph.dart';
import 'nav_bar.dart';
import 'surface.dart';
import 'theme.dart';

/// What a toast is about. Every type has its own icon as well as its own colour.
enum SquishToastType {
  /// No icon.
  plain,

  /// Something went well.
  success,

  /// Something to know.
  info,

  /// Something to be careful with.
  warning,

  /// Something went wrong.
  error,

  /// Something is still going on. It stays until you change or close it.
  loading,
}

/// Shows a short message at the bottom of the screen, above everything else.
///
/// It goes away after [duration], which is 5 seconds unless the [type] is
/// [SquishToastType.loading]. Use [Duration.zero] to let it stay. It waits while
/// someone touches it, and it always stays for people who use a screen reader.
///
/// ```dart
/// showSquishToast(
///   context,
///   title: 'Photo deleted',
///   action: 'Undo',
///   onAction: restore,
/// );
/// ```
///
/// Keep the [SquishToast] that you get to change it later:
///
/// ```dart
/// final toast = showSquishToast(
///   context,
///   title: 'Sending…',
///   type: SquishToastType.loading,
/// );
/// await send();
/// toast.update(title: 'Sent', type: SquishToastType.success);
/// ```
SquishToast showSquishToast(
  BuildContext context, {
  required String title,
  String? description,
  SquishToastType type = SquishToastType.plain,
  String? action,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final overlay = navigator.overlay!;
  final toast =
      SquishToast._(
        InheritedTheme.capture(from: context, to: overlay.context),
        Directionality.of(context),
      )..update(
        title: title,
        description: description,
        type: type,
        action: action,
        onAction: onAction,
        duration: duration,
      );
  (_Host.of[overlay] ??= _Host(overlay))
    ..room = SquishNavBar.heightAtBottom(navigator)
    ..add(toast);
  return toast;
}

/// A message on the screen, from [showSquishToast].
class SquishToast extends ChangeNotifier {
  SquishToast._(this._themes, this._direction);

  final CapturedThemes _themes;
  final TextDirection _direction;

  String _title = '';
  String? _description;
  SquishToastType _type = SquishToastType.plain;
  String? _action;
  VoidCallback? _onAction;
  Duration _duration = Duration.zero;
  bool _open = true;

  /// Whether it is still there.
  bool get isOpen => _open;

  /// Shows something else in the same place, and starts the time again. What you
  /// leave out is gone.
  void update({
    required String title,
    String? description,
    SquishToastType type = SquishToastType.plain,
    String? action,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    if (!_open) return;
    _title = title;
    _description = description;
    _type = type;
    _action = action;
    _onAction = onAction;
    _duration =
        duration ??
        (type == SquishToastType.loading
            ? Duration.zero
            : const Duration(seconds: 5));
    notifyListeners();
  }

  /// Takes it away.
  void close() {
    if (!_open) return;
    _open = false;
    notifyListeners();
  }
}

/// Keeps the toasts of one app.
class _Host {
  _Host(this.overlay);

  static final of = Expando<_Host>();

  final OverlayState overlay;
  final _toasts = <SquishToast>[];
  OverlayEntry? _entry;

  /// The height of the navigation bar below the toasts.
  double room = 0;

  void add(SquishToast toast) {
    _toasts.insert(0, toast);
    if (_entry case final entry?) {
      entry.markNeedsBuild();
      return;
    }
    // The navigator keeps this above the pages and dialogs that open later.
    overlay.insert(
      _entry = OverlayEntry(
        builder: (context) =>
            _Stack(toasts: [..._toasts], room: room, onGone: _remove),
      ),
    );
  }

  void _remove(SquishToast toast) {
    _toasts.remove(toast);
    toast.dispose();
    if (_toasts.isNotEmpty) {
      _entry?.markNeedsBuild();
    } else {
      _entry
        ?..remove()
        ..dispose();
      _entry = null;
    }
  }
}

/// All toasts on top of each other. They spread out when you point at them, or
/// tap them.
class _Stack extends StatefulWidget {
  const _Stack({
    required this.toasts,
    required this.room,
    required this.onGone,
  });

  /// The newest first.
  final List<SquishToast> toasts;
  final double room;
  final ValueChanged<SquishToast> onGone;

  @override
  State<_Stack> createState() => _StackState();
}

class _StackState extends State<_Stack> {
  static const _most = 3;

  final _heights = <SquishToast, double>{};
  bool _hovered = false;
  bool _spread = false;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context);
    final wide = screen.size.width >= 640;
    final open = [
      for (final toast in widget.toasts)
        if (toast.isOpen && _heights.containsKey(toast)) toast,
    ];
    _heights.removeWhere((toast, _) => !widget.toasts.contains(toast));
    if (open.length < 2) _spread = false;
    final spread = open.length > 1 && (_hovered || _spread);

    final front = open.isEmpty ? 0.0 : _heights[open.first]!;
    final poses = <SquishToast, _Pose>{};
    var above = 0.0;
    for (final (index, toast) in open.indexed) {
      final height = _heights[toast]!;
      poses[toast] = spread
          ? _Pose(height: height, lift: above)
          : _Pose(
              height: front,
              lift: math.min(index, _most) * 12.0,
              scale: 1 - math.min(index, _most) * 0.1,
              contents: index == 0 ? 1 : 0,
              opacity: index < _most ? 1 : 0,
            );
      above += height + 12;
    }
    final area = spread
        ? above - 12
        : front + math.min(open.length, _most) * 12;

    // The bar already keeps away from the edge of the screen, and is itself
    // below the keyboard.
    final bottom = math.max(
      widget.room,
      screen.padding.bottom + screen.viewInsets.bottom,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        screen.padding.left + screen.viewInsets.left + 16,
        screen.padding.top + screen.viewInsets.top + 16,
        screen.padding.right + screen.viewInsets.right + 16,
        bottom + 16,
      ),
      child: Align(
        alignment: wide
            ? AlignmentDirectional.bottomEnd
            : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: MouseRegion(
            // Lets you go from one to the next without closing the stack.
            hitTestBehavior: spread
                ? HitTestBehavior.opaque
                : HitTestBehavior.deferToChild,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: SizedBox(
              width: double.infinity,
              height: math.max(area, 1),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final toast in widget.toasts.reversed)
                    Positioned(
                      key: ObjectKey(toast),
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: toast._themes.wrap(
                        Directionality(
                          textDirection: toast._direction,
                          child: _Toast(
                            toast: toast,
                            pose: poses[toast],
                            paused: _hovered,
                            onHeight: (height) =>
                                setState(() => _heights[toast] = height),
                            onTap: () => setState(() => _spread = !_spread),
                            onClosed: () => setState(() {}),
                            onGone: () => widget.onGone(toast),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Where a toast is in the stack.
@immutable
class _Pose {
  const _Pose({
    required this.height,
    this.lift = 0,
    this.scale = 1,
    this.contents = 1,
    this.opacity = 1,
  });

  final double height;
  final double lift;
  final double scale;
  final double contents;
  final double opacity;

  @override
  bool operator ==(Object other) =>
      other is _Pose &&
      other.height == height &&
      other.lift == lift &&
      other.scale == scale &&
      other.contents == contents &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(height, lift, scale, contents, opacity);
}

class _PoseTween extends Tween<_Pose> {
  _PoseTween({super.end});

  @override
  _Pose lerp(double t) {
    final a = begin!;
    final b = end!;
    double mix(double from, double to, [double min = 0, double max = 1e9]) =>
        (from + (to - from) * t).clamp(min, max);
    return _Pose(
      height: mix(a.height, b.height, math.min(a.height, b.height)),
      lift: mix(a.lift, b.lift, -1e9),
      scale: mix(a.scale, b.scale),
      contents: mix(a.contents, b.contents, 0, 1),
      opacity: mix(a.opacity, b.opacity, 0, 1),
    );
  }
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.toast,
    required this.pose,
    required this.paused,
    required this.onHeight,
    required this.onTap,
    required this.onClosed,
    required this.onGone,
  });

  final SquishToast toast;

  /// Null until the height is known, and once it is on its way out.
  final _Pose? pose;
  final bool paused;
  final ValueChanged<double> onHeight;
  final VoidCallback onTap;
  final VoidCallback onClosed;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  static const _bounce = Cubic(0.3, 1.35, 0.6, 1);

  /// From below the screen to its place.
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 200),
  );
  late final _slide = CurvedAnimation(
    parent: _enter,
    curve: _bounce,
    reverseCurve: Curves.easeIn,
  );

  /// Where a finger has moved it.
  late final _drag = AnimationController.unbounded(vsync: this);
  Axis _axis = Axis.horizontal;
  bool _held = false;

  _Pose? _last;
  Timer? _timer;
  bool _closing = false;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    widget.toast.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(_Toast oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused != oldWidget.paused) _restart();
    if (oldWidget.pose == null && widget.pose != null && !_closing) {
      if (_still) {
        _enter.value = 1;
      } else {
        unawaited(_enter.forward());
      }
    }
  }

  @override
  void dispose() {
    widget.toast.removeListener(_onChange);
    _timer?.cancel();
    _slide.dispose();
    _enter.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _restart() {
    _timer?.cancel();
    final duration = widget.toast._duration;
    if (_closing ||
        _held ||
        widget.paused ||
        duration == Duration.zero ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    _timer = Timer(duration, widget.toast.close);
  }

  void _onChange() {
    if (widget.toast.isOpen) {
      setState(() {});
      _restart();
    } else if (!_closing) {
      unawaited(_leave());
    }
  }

  Future<void> _leave() async {
    _closing = true;
    _timer?.cancel();
    // The others move up right away.
    widget.onClosed();
    if (!_still && widget.pose != null) {
      if (_drag.value == 0) {
        await _enter.reverse();
      } else {
        await _drag.animateTo(
          _drag.value.sign * 600,
          duration: const Duration(milliseconds: 200),
        );
      }
    }
    if (mounted) widget.onGone();
  }

  void _hold(Axis axis) {
    _axis = axis;
    _held = true;
    _drag.stop();
    _restart();
  }

  void _letGo([double speed = 0]) {
    if (!_held) return;
    _held = false;
    final away = _drag.value;
    final down = _axis == Axis.horizontal || away > 0;
    if (down && (away.abs() > 80 || (speed.abs() > 500 && speed * away > 0))) {
      widget.toast.close();
      return;
    }
    _restart();
    unawaited(
      _drag.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: _bounce,
      ),
    );
  }

  void _move(double by) => _drag.value += by;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final radius = theme.radius * 1.2;
    final pose = widget.pose ?? _last;
    _last = pose;

    final contents = _Measured(
      onHeight: (height) => widget.onHeight(height + theme.depth),
      child: _Contents(widget.toast),
    );
    // The first frame is only there to measure it.
    if (pose == null) return Opacity(opacity: 0, child: contents);

    return TweenAnimationBuilder(
      tween: _PoseTween(end: pose),
      duration: Duration(milliseconds: _still ? 0 : 420),
      curve: _bounce,
      builder: (context, pose, child) => AnimatedBuilder(
        animation: Listenable.merge([_enter, _drag]),
        builder: (context, child) {
          final drag = _axis == Axis.vertical && _drag.value < 0
              ? -math.sqrt(-_drag.value)
              : _drag.value;
          return Transform.translate(
            offset: Offset(
              _axis == Axis.horizontal ? drag : 0,
              (1 - _slide.value) * (pose.height * 1.5 + 40) -
                  pose.lift +
                  (_axis == Axis.vertical ? drag : 0),
            ),
            child: Transform.scale(
              // From the top, so the ones behind stick out above.
              alignment: Alignment.topCenter,
              scale: pose.scale,
              child: child,
            ),
          );
        },
        child: Opacity(
          opacity: pose.opacity,
          child: IgnorePointer(
            ignoring: pose.opacity == 0 || _closing,
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: widget.onTap,
              onHorizontalDragStart: (_) => _hold(Axis.horizontal),
              onHorizontalDragUpdate: (details) => _move(details.primaryDelta!),
              onHorizontalDragEnd: (details) =>
                  _letGo(details.primaryVelocity!),
              onHorizontalDragCancel: _letGo,
              onVerticalDragStart: (_) => _hold(Axis.vertical),
              onVerticalDragUpdate: (details) => _move(details.primaryDelta!),
              onVerticalDragEnd: (details) => _letGo(details.primaryVelocity!),
              onVerticalDragCancel: _letGo,
              child: SizedBox(
                height: pose.height,
                child: SquishSurface(
                  color: colors.card,
                  borderColor: colors.border,
                  edgeColor: colors.border,
                  radius: radius,
                  depth: theme.depth,
                  child: ClipRect(
                    child: OverflowBox(
                      minHeight: 0,
                      maxHeight: double.infinity,
                      child: Opacity(opacity: pose.contents, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: contents,
    );
  }
}

class _Contents extends StatelessWidget {
  const _Contents(this.toast);

  final SquishToast toast;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;

    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 10, 14),
        child: Row(
          spacing: 12,
          children: [
            if (toast._type != SquishToastType.plain) _Status(toast._type),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    toast._title,
                    style: theme.text(lineHeight: 21, weight: FontWeight.w700),
                  ),
                  if (toast._description case final description?)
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
            if (toast._action case final action?)
              SquishButton(
                size: SquishButtonSize.small,
                variant: SquishButtonVariant.outline,
                onPressed: () {
                  toast._onAction?.call();
                  toast.close();
                },
                child: Text(action),
              ),
            SquishTheme(
              data: theme.copyWith(depth: 0),
              child: SquishButton.icon(
                size: SquishButtonSize.small,
                variant: SquishButtonVariant.ghost,
                onPressed: toast.close,
                icon: GlyphIcon(Glyph.close, color: colors.mutedForeground),
                semanticLabel: theme.words.close,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The icon in a circle.
class _Status extends StatefulWidget {
  const _Status(this.type);

  final SquishToastType type;

  @override
  State<_Status> createState() => _StatusState();
}

class _StatusState extends State<_Status> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  void _update() {
    if (widget.type == SquishToastType.loading &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      if (!_spin.isAnimating) unawaited(_spin.repeat());
    } else {
      _spin
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(_Status oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.type != oldWidget.type) _update();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SquishTheme.of(context).colors;
    final (SquishFill fill, glyph) = switch (widget.type) {
      SquishToastType.success => (colors.success, Glyph.check),
      SquishToastType.info => (colors.pop, Glyph.info),
      SquishToastType.warning => (colors.warning, Glyph.alert),
      SquishToastType.error => (colors.destructive, Glyph.close),
      _ => (colors.secondary, Glyph.loading),
    };
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill.color),
      child: RotationTransition(
        turns: _spin,
        child: GlyphIcon(glyph, size: 20, stroke: 3.5, color: fill.foreground),
      ),
    );
  }
}

/// Says how high the child is, whenever that changes.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasured(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasured).onHeight = onHeight;
  }
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.onHeight);

  ValueChanged<double> onHeight;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    if (_height == size.height) return;
    _height = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeight(size.height);
    });
  }
}

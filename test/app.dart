import 'package:flutter/widgets.dart';
import 'package:squish_ui/squish_ui.dart';

/// The least an app needs: no Material and no Cupertino.
class App extends StatelessWidget {
  const App({
    super.key,
    this.theme,
    this.still = false,
    this.textScale = 1,
    this.direction = TextDirection.ltr,
    required this.child,
  });

  final SquishThemeData? theme;
  final bool still;
  final double textScale;
  final TextDirection direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: squishMango,
      debugShowCheckedModeBanner: false,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: direction,
          child: SquishTheme(
            data: theme ?? SquishThemeData.fromSeed(),
            child: _Child(page: page!, child: child),
          ),
        ),
      ),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: Builder(builder: (context) => Center(child: _Child.of(context))),
    );
  }
}

/// Lets the page follow a new [App.child], which the navigator would not.
class _Child extends InheritedWidget {
  const _Child({required Widget child, required Widget page})
    : content = child,
      super(child: page);

  static Widget of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Child>()!.content;

  final Widget content;

  @override
  bool updateShouldNotify(_Child oldWidget) => content != oldWidget.content;
}

/// Keeps a value, like the state of a screen would.
class Keeps<T> extends StatefulWidget {
  const Keeps(this.start, this.builder, {super.key});

  final T start;
  final Widget Function(T value, ValueChanged<T> onChanged) builder;

  @override
  State<Keeps<T>> createState() => KeepsState<T>();
}

class KeepsState<T> extends State<Keeps<T>> {
  late T value = widget.start;
  int changes = 0;

  @override
  Widget build(BuildContext context) => widget.builder(
    value,
    (next) => setState(() {
      value = next;
      changes++;
    }),
  );
}

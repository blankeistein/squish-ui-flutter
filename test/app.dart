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
      builder: (context, _) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: direction,
          child: SquishTheme(
            data: theme ?? SquishThemeData.fromSeed(),
            child: FocusScope(autofocus: true, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}

# A first screen

```dart
// Before Flutter 3.47 this is package:flutter/material.dart.
import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    // Above the navigator, so dialogs and toasts get the theme too.
    builder: (context, child) => SquishTheme(
      data: SquishThemeData.fromSeed(
        seed: const Color(0xff2f6bff),
        brightness: MediaQuery.platformBrightnessOf(context),
      ),
      child: child!,
    ),
    home: const Goal(),
  );
}

class Goal extends StatefulWidget {
  const Goal({super.key});

  @override
  State<Goal> createState() => _GoalState();
}

class _GoalState extends State<Goal> {
  int books = 9;

  void finish() {
    setState(() => books++);
    showSquishToast(
      context,
      title: 'Well done!',
      type: SquishToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SquishTheme.of(context).colors.background,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SquishCard(
          title: const Text('Reading goal'),
          description: Text('$books of 12 books'),
          footer: SquishButton(
            onPressed: books < 12 ? finish : null,
            child: const Text('Finish a book'),
          ),
          child: SquishProgress(value: books / 12),
        ),
      ),
    ),
  );
}
```

The [gallery app](https://github.com/blankeistein/squish-ui-flutter/tree/main/example/lib)
shows every widget, and is a good place to copy from.

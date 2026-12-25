import 'package:flutter/widgets.dart';

import 'popup.dart';

/// Shows a sheet that comes up from the bottom of the screen. Gives what you pass
/// to [Navigator.pop], or null when it is closed in another way.
///
/// You can drag it down to close it, unless it is not [dismissible]. For a long
/// list give the [builder] a [ListView] instead of a [SquishSheet].
///
/// ```dart
/// showSquishSheet<void>(
///   context,
///   builder: (context) => const SquishSheet(
///     title: 'Opening hours',
///     child: Text('Every day from 8 to 17'),
///   ),
/// );
/// ```
Future<T?> showSquishSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
  String? semanticLabel,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    PopupPanelRoute<T>(
      context: context,
      navigator: navigator,
      place: PopupPlace.bottom,
      dismissible: dismissible,
      label: semanticLabel,
      builder: builder,
    ),
  );
}

/// The contents of a sheet, for [showSquishSheet]. Only the [actions] stay in
/// place when the rest has to scroll.
class SquishSheet extends StatelessWidget {
  /// Creates the contents. Every part is optional.
  const SquishSheet({
    super.key,
    this.title,
    this.description,
    this.actions = const [],
    this.child,
  });

  /// What the sheet is about.
  final String? title;

  /// More about it, below the [title].
  final String? description;

  /// Buttons, with the most important one last. On a phone they go below each
  /// other, with that one on top.
  final List<Widget> actions;

  /// Below the texts.
  final Widget? child;

  @override
  Widget build(BuildContext context) => PopupContents(
    title: title,
    description: description,
    actions: actions,
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
    child: child,
  );
}

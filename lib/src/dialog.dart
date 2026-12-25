import 'package:flutter/widgets.dart';

import 'button.dart';
import 'popup.dart';

/// Shows a dialog in the middle of the screen. Gives what you pass to
/// [Navigator.pop], or null when it is closed in another way.
///
/// A tap next to it closes it when it is [dismissible]. The back button of a
/// phone always does, unless you put a [PopScope] around the contents.
///
/// ```dart
/// final name = await showSquishDialog<String>(
///   context,
///   builder: (context) => SquishDialog(
///     title: 'New list',
///     actions: [
///       SquishButton(
///         onPressed: () => Navigator.pop(context, controller.text),
///         child: const Text('Create'),
///       ),
///     ],
///     child: SquishInput(controller: controller, label: 'Name'),
///   ),
/// );
/// ```
Future<T?> showSquishDialog<T>(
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
      place: PopupPlace.center,
      dismissible: dismissible,
      label: semanticLabel,
      builder: builder,
    ),
  );
}

/// Asks a question that needs an answer. Gives true only when someone presses
/// [confirm].
///
/// ```dart
/// final delete = await showSquishConfirm(
///   context,
///   title: 'Delete this photo?',
///   description: 'You cannot get it back.',
///   confirm: 'Delete',
///   cancel: 'Keep it',
///   destructive: true,
/// );
/// ```
Future<bool> showSquishConfirm(
  BuildContext context, {
  required String title,
  String? description,
  required String confirm,
  required String cancel,
  bool destructive = false,
  Widget? icon,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final answer = await navigator.push(
    PopupPanelRoute<bool>(
      context: context,
      navigator: navigator,
      place: PopupPlace.center,
      dismissible: false,
      alert: true,
      builder: (context) => SquishDialog(
        icon: icon,
        title: title,
        description: description,
        closeButton: false,
        actions: [
          SquishButton(
            variant: SquishButtonVariant.outline,
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          SquishButton(
            variant: destructive
                ? SquishButtonVariant.destructive
                : SquishButtonVariant.primary,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ),
  );
  return answer ?? false;
}

/// The contents of a dialog, for [showSquishDialog]. Only the [actions] stay in
/// place when the rest has to scroll.
class SquishDialog extends StatelessWidget {
  /// Creates the contents. Every part is optional.
  const SquishDialog({
    super.key,
    this.icon,
    this.title,
    this.description,
    this.actions = const [],
    this.closeButton = true,
    this.child,
  });

  /// In a circle above the [title], usually an [Icon].
  final Widget? icon;

  /// What the dialog is about.
  final String? title;

  /// More about it, below the [title].
  final String? description;

  /// Buttons, with the most important one last. On a phone they go below each
  /// other, with that one on top.
  final List<Widget> actions;

  /// Whether there is a cross in the corner.
  final bool closeButton;

  /// Below the texts.
  final Widget? child;

  @override
  Widget build(BuildContext context) => PopupContents(
    icon: icon,
    title: title,
    description: description,
    actions: actions,
    closeButton: closeButton,
    child: child,
  );
}

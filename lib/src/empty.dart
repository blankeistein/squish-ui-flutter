import 'package:flutter/widgets.dart';

import 'dash.dart';
import 'theme.dart';

/// What you see where there is nothing yet, with a way to change that.
///
/// ```dart
/// SquishEmpty(
///   icon: const Icon(Icons.bookmark_rounded),
///   title: 'No saved words yet',
///   description: 'Tap the bookmark next to a word to keep it here.',
///   actions: [SquishButton(onPressed: learn, child: const Text('Learn'))],
/// )
/// ```
class SquishEmpty extends StatelessWidget {
  /// Creates it, as wide as it can be.
  const SquishEmpty({
    super.key,
    this.icon,
    this.image,
    required this.title,
    this.description,
    this.actions = const [],
    this.outline = true,
  }) : assert(icon == null || image == null, 'Give an icon or an image.');

  /// On a coloured tile above the text, usually an [Icon].
  final Widget? icon;

  /// Above the text as it is, such as a drawing.
  final Widget? image;

  /// What is not there.
  final String title;

  /// How something gets there.
  final String? description;

  /// Buttons below the text.
  final List<Widget> actions;

  /// Whether there is a dashed line around it.
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final radius = theme.radius * 1.35;

    return CustomPaint(
      painter: outline ? DashPainter(colors.input, radius, inset: 1.25) : null,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?)
                  Container(
                    width: 72,
                    height: 72,
                    margin: const EdgeInsets.only(bottom: 18),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.secondary.color,
                      borderRadius: BorderRadius.circular(radius),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: colors.secondary.foreground,
                        size: 40,
                      ),
                      child: icon,
                    ),
                  ),
                if (image case final image?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: image,
                  ),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.text(
                    size: 20,
                    lineHeight: 26,
                    weight: FontWeight.w800,
                  ),
                ),
                if (description case final description?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      description,
                      textAlign: TextAlign.center,
                      style: theme.text(color: colors.mutedForeground),
                    ),
                  ),
                if (actions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 16,
                      children: actions,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Whether people use their fingers here, so small controls need more room.
bool get touchFirst => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => true,
  _ => false,
};

/// Puts a label above a control, and a helper or error text below it.
class FieldFrame extends StatelessWidget {
  /// Creates a frame. Every text is optional.
  const FieldFrame({
    super.key,
    this.label,
    this.helper,
    this.error,
    this.onLabelTap,
    this.enabled = true,
    required this.child,
  });

  /// Above the control. The control has to say it to screen readers.
  final String? label;

  /// Below the control.
  final String? helper;

  /// Below the control, instead of [helper].
  final String? error;

  /// Called when the label is tapped.
  final VoidCallback? onLabelTap;

  /// Whether the control can be used.
  final bool enabled;

  /// The control.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (label == null && helper == null && error == null) return child;
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final small = theme.text(size: 14, lineHeight: 21);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (label case final label?)
          ExcludeSemantics(
            child: GestureDetector(
              onTap: enabled ? onLabelTap : null,
              child: Opacity(
                opacity: enabled ? 1 : 0.5,
                child: Text(
                  label,
                  style: theme.text(
                    lineHeight: 22,
                    weight: FontWeight.w700,
                    color: error == null ? null : colors.destructiveText,
                  ),
                ),
              ),
            ),
          ),
        child,
        if (error case final error?)
          Semantics(
            container: true,
            // Says it as soon as it appears.
            liveRegion: true,
            child: Text(
              error,
              style: small.copyWith(
                color: colors.destructiveText,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else if (helper case final helper?)
          Text(helper, style: small.copyWith(color: colors.mutedForeground)),
      ],
    );
  }
}

/// A label, with a value at the other end. Says nothing to screen readers.
class ValueHeader extends StatelessWidget {
  /// Creates a header.
  const ValueHeader({super.key, this.label, this.value});

  /// At the start.
  final String? label;

  /// At the end.
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label ?? '',
              style: theme.text(
                size: 14,
                lineHeight: 20,
                weight: FontWeight.w700,
              ),
            ),
          ),
          if (value case final value?)
            Text(
              value,
              style: theme
                  .text(
                    size: 14,
                    lineHeight: 20,
                    color: theme.colors.mutedForeground,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
        ],
      ),
    );
  }
}

/// The text next to a checkbox or a switch.
class ControlText extends StatelessWidget {
  /// Creates the text.
  const ControlText(this.label, {super.key, this.description});

  /// What the control is for.
  final String label;

  /// Small text below the [label].
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Padding(
      // Lines up the first line with the middle of the control.
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            label,
            style: theme.text(lineHeight: 22, weight: FontWeight.w700),
          ),
          if (description case final description?)
            Text(
              description,
              style: theme.text(
                size: 14,
                lineHeight: 21,
                color: theme.colors.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}

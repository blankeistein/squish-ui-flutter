import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'glyph.dart';
import 'popup.dart';
import 'pressable.dart';
import 'theme.dart';

/// Goes to another page of a long list. It shows as many numbers as fit.
///
/// ```dart
/// SquishPagination(
///   page: page,
///   count: 12,
///   onChanged: (value) => setState(() => page = value),
/// )
/// ```
class SquishPagination extends StatelessWidget {
  /// Creates the keys. They are disabled when [onChanged] is null.
  const SquishPagination({
    super.key,
    required this.page,
    required this.count,
    required this.onChanged,
    this.semanticLabel,
  }) : assert(count > 0),
       assert(page >= 1 && page <= count);

  /// The page you see now, from 1 to [count].
  final int page;

  /// How many pages there are.
  final int count;

  /// Called with the new page.
  final ValueChanged<int>? onChanged;

  /// What a screen reader calls the keys.
  final String? semanticLabel;

  /// The pages that get a key in [room] places. Null is a gap.
  static List<int?> _pages(int page, int count, int room) {
    if (count <= room) return [for (var i = 1; i <= count; i++) i];
    // Without room for a gap at both sides, only the pages nearby.
    if (room < 7) {
      final size = math.max(1, room);
      final first = (page - size ~/ 2).clamp(1, count - size + 1);
      return [for (var i = 0; i < size; i++) first + i];
    }
    final size = room - 4;
    final first = page - size ~/ 2;
    final last = first + size - 1;
    if (first <= 3) {
      return [for (var i = 1; i <= room - 2; i++) i, null, count];
    }
    if (last >= count - 2) {
      return [1, null, for (var i = count - room + 3; i <= count; i++) i];
    }
    return [1, null, for (var i = first; i <= last; i++) i, null, count];
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final words = theme.words;
    final large = !isNarrow(context);
    final size = large ? 56.0 : 48.0;
    final gap = large ? 8.0 : 6.0;

    Widget arrow(int to, String label, {required bool back}) => _Key(
      size: size,
      semanticLabel: label,
      onPressed: to < 1 || to > count || onChanged == null
          ? null
          : () => onChanged!(to),
      child: RotatedBox(
        quarterTurns: back == (Directionality.of(context) == TextDirection.ltr)
            ? 1
            : 3,
        child: const GlyphIcon(Glyph.chevron, size: 26, stroke: 3.25),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: LayoutBuilder(
        builder: (context, box) {
          final room = box.maxWidth.isInfinite
              ? 7
              : ((box.maxWidth + gap) / (size + theme.depth + gap)).floor() - 2;
          // Always as many, so the arrows stay where they are, and an odd number,
          // so the page you see is in the middle.
          final most = math.min(room, 9);
          final pages = _pages(
            page,
            count,
            count <= most || most.isOdd ? most : most - 1,
          );
          return Row(
            mainAxisSize: MainAxisSize.min,
            spacing: gap,
            children: [
              arrow(page - 1, words.previous, back: true),
              for (final number in pages)
                if (number == null)
                  SizedBox(
                    width: size + theme.depth,
                    child: Text(
                      '…',
                      textAlign: TextAlign.center,
                      semanticsLabel: '',
                      style: theme.text(
                        size: 20,
                        weight: FontWeight.w800,
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  )
                else
                  _Key(
                    size: size,
                    chosen: number == page,
                    onPressed: onChanged == null
                        ? null
                        : () {
                            if (number != page) onChanged!(number);
                          },
                    child: Text('$number'),
                  ),
              arrow(page + 1, words.next, back: false),
            ],
          );
        },
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.size,
    this.chosen,
    this.semanticLabel,
    required this.onPressed,
    required this.child,
  });

  final double size;

  /// Null for an arrow.
  final bool? chosen;
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final on = chosen ?? false;
    final color = on ? colors.primary.foreground : colors.foreground;
    return MergeSemantics(
      child: Semantics(
        selected: chosen,
        child: SquishPressable(
          onPressed: onPressed,
          latched: on,
          color: on ? colors.primary.color : colors.card,
          hoverColor: on ? null : colors.muted,
          edgeColor: on ? colors.primary.edge : colors.border,
          borderColor: on ? null : colors.border,
          semanticLabel: semanticLabel,
          child: SizedBox(
            width: size + theme.depth,
            height: size,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: color),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: DefaultTextStyle.merge(
                      style: theme
                          .text(size: 18, weight: FontWeight.w700, color: color)
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                      child: child,
                    ),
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

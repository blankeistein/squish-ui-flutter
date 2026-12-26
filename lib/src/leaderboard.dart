import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'glide.dart';
import 'glyph.dart';
import 'surface.dart';
import 'theme.dart';

const _medals = [
  SquishFill(
    color: Color(0xffffc526),
    foreground: Color(0xff7a4b00),
    edge: Color(0xffd99400),
  ),
  SquishFill(
    color: Color(0xffc3d3e2),
    foreground: Color(0xff3f566d),
    edge: Color(0xff94abc1),
  ),
  SquishFill(
    color: Color(0xfff0a268),
    foreground: Color(0xff6f3408),
    edge: Color(0xffc87437),
  ),
];

/// Someone on a [SquishLeaderboard] or a [SquishPodium].
@immutable
class SquishLeaderboardEntry {
  /// Creates a person.
  const SquishLeaderboardEntry({
    this.id,
    required this.name,
    required this.score,
    this.avatar,
    this.you = false,
    this.change = 0,
  });

  /// Follows someone when the order changes. The [name] by default, so give it
  /// when two people can have the same name.
  final Object? id;

  /// What they are called.
  final String name;

  /// What they have, such as "1,240 XP".
  final String score;

  /// Before the [name], usually a [SquishAvatar].
  final Widget? avatar;

  /// Whether it is the person who looks at it.
  final bool you;

  /// How many places they went up, or down when it is below zero.
  final int change;
}

/// A line between the rows of a [SquishLeaderboard].
@immutable
class SquishLeaderboardZone {
  /// Creates a line below the row of [after].
  const SquishLeaderboardZone({
    required this.after,
    required this.label,
    this.leading,
  });

  /// The last place above the line.
  final int after;

  /// What the line means, such as "On to the next league".
  final String label;

  /// Before the [label], usually an [Icon].
  final Widget? leading;
}

/// Who is first, second and third. Rows glide when their order changes.
///
/// ```dart
/// SquishLeaderboard(
///   zones: const [
///     SquishLeaderboardZone(after: 3, label: 'On to the next league'),
///   ],
///   entries: [
///     for (final player in players)
///       SquishLeaderboardEntry(
///         name: player.name,
///         score: '${player.xp} XP',
///         avatar: SquishAvatar(name: player.name),
///         you: player == me,
///       ),
///   ],
/// )
/// ```
class SquishLeaderboard extends StatelessWidget {
  /// Creates a list. The first of [entries] has the most.
  const SquishLeaderboard({
    super.key,
    required this.entries,
    this.zones = const [],
    this.firstRank = 1,
    this.semanticLabel,
  });

  /// Everyone, in order.
  final List<SquishLeaderboardEntry> entries;

  /// Lines between the rows.
  final List<SquishLeaderboardZone> zones;

  /// The place of the first row, for a list that starts further down.
  final int firstRank;

  /// What a screen reader calls it.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final (i, entry) in entries.indexed) {
      final rank = firstRank + i;
      children.add(
        _Row(key: ValueKey((entry.id ?? entry.name,)), entry, rank: rank),
      );
      for (final zone in zones) {
        if (zone.after == rank) {
          children.add(_Zone(key: ValueKey((#zone, zone.after)), zone));
        }
      }
    }
    final you = children.indexWhere(
      (child) => child is _Row && child.entry.you,
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: GlideColumn(
        spacing: 6,
        raised: you < 0 ? null : you,
        children: children,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.entry, {super.key, required this.rank});

  final SquishLeaderboardEntry entry;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final medal = rank <= _medals.length && rank > 0 ? _medals[rank - 1] : null;
    final change = entry.change;
    final changed = change > 0 ? colors.success.color : colors.destructiveText;

    final number = Text(
      '$rank',
      textScaler: TextScaler.noScaling,
      style: theme
          .text(
            size: rank > 999 ? 14 : 18,
            lineHeight: 22,
            weight: FontWeight.w900,
            color: medal?.foreground ?? colors.mutedForeground,
          )
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );

    return MergeSemantics(
      child: Semantics(
        selected: entry.you ? true : null,
        child: Container(
          // The same height with an arrow below the number and without.
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radius),
            color: entry.you ? colors.card : null,
            border: Border.all(
              width: 2,
              color: colors.primary.color.withValues(alpha: entry.you ? 1 : 0),
            ),
          ),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 36,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    if (medal == null)
                      number
                    else
                      SquishSurface(
                        color: medal.color,
                        edgeColor: medal.edge,
                        radius: 16,
                        depth: 3,
                        child: SizedBox.square(
                          dimension: 32,
                          child: Center(child: number),
                        ),
                      ),
                    if (change != 0)
                      Semantics(
                        label:
                            '${change > 0 ? theme.words.up : theme.words.down} '
                            '${change.abs()}',
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 1,
                          children: [
                            RotatedBox(
                              quarterTurns: change > 0 ? 2 : 0,
                              child: GlyphIcon(
                                Glyph.chevron,
                                size: 14,
                                stroke: 5,
                                color: changed,
                              ),
                            ),
                            Text(
                              '${change.abs()}',
                              textScaler: TextScaler.noScaling,
                              style: theme.text(
                                size: 12,
                                lineHeight: 14,
                                weight: FontWeight.w900,
                                color: changed,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (entry.avatar case final avatar?)
                ExcludeSemantics(child: avatar),
              Expanded(child: _Name(entry.name)),
              _Score(entry),
            ],
          ),
        ),
      ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Text(
    name,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: SquishTheme.of(context).text(weight: FontWeight.w800),
  );
}

class _Score extends StatelessWidget {
  const _Score(this.entry, {this.size = 16});

  final SquishLeaderboardEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Text(
      entry.score,
      maxLines: 1,
      style: theme
          .text(
            size: size,
            lineHeight: size * 1.4,
            weight: FontWeight.w800,
            color: entry.you
                ? theme.colors.primaryText
                : theme.colors.mutedForeground,
          )
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

class _Zone extends StatelessWidget {
  const _Zone(this.zone, {super.key});

  final SquishLeaderboardZone zone;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final line = Expanded(
      child: Container(
        height: 4,
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: colors.secondary.color,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 12,
          children: [
            line,
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.75,
              ),
              child: IconTheme.merge(
                data: IconThemeData(color: colors.primaryText, size: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    ?zone.leading,
                    Flexible(
                      child: Text(
                        zone.label,
                        textAlign: TextAlign.center,
                        style: theme.text(
                          size: 14,
                          lineHeight: 20,
                          weight: FontWeight.w800,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            line,
          ],
        ),
      ),
    );
  }
}

/// The first three on their stands, with a crown for the first.
///
/// ```dart
/// SquishPodium(entries: players.take(3).toList())
/// ```
class SquishPodium extends StatelessWidget {
  /// Creates a podium.
  const SquishPodium({super.key, required this.entries, this.semanticLabel});

  /// From first to third. More than that have no stand.
  final List<SquishLeaderboardEntry> entries;

  /// What a screen reader calls it.
  final String? semanticLabel;

  static const _heights = [128.0, 92.0, 68.0];

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              // The first stands in the middle.
              for (final i in const [1, 0, 2])
                Expanded(
                  child: i < entries.length
                      ? _place(theme, i)
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _place(SquishThemeData theme, int i) {
    final entry = entries[i];
    final medal = _medals[i];
    return MergeSemantics(
      child: Semantics(
        sortKey: OrdinalSortKey(i.toDouble()),
        selected: entry.you ? true : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i == 0)
              Stack(
                children: [
                  GlyphIcon(
                    Glyph.crown,
                    size: 32,
                    stroke: 2.5,
                    filled: true,
                    color: medal.color,
                  ),
                  GlyphIcon(
                    Glyph.crown,
                    size: 32,
                    stroke: 2.5,
                    color: medal.edge,
                  ),
                ],
              ),
            if (entry.avatar case final avatar?)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: ExcludeSemantics(child: avatar),
              ),
            _Name(entry.name),
            _Score(entry, size: 14),
            const SizedBox(height: 10),
            SquishSurface(
              color: medal.color,
              edgeColor: medal.edge,
              radius: theme.radius * 0.8,
              depth: theme.depth,
              child: Container(
                width: double.infinity,
                height: _heights[i],
                padding: const EdgeInsets.only(top: 10),
                alignment: Alignment.topCenter,
                child: Text(
                  '${i + 1}',
                  textScaler: TextScaler.noScaling,
                  style: theme.text(
                    size: 36,
                    lineHeight: 40,
                    weight: FontWeight.w900,
                    color: medal.foreground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'glyph.dart';
import 'popup.dart';
import 'press.dart';
import 'theme.dart';

/// A column of a [SquishTable].
@immutable
class SquishColumn {
  /// Creates a column.
  const SquishColumn(this.label, {this.numeric = false, this.sortable = false});

  /// Its name, at the top.
  final String label;

  /// Whether it has numbers, which line up at the end.
  final bool numeric;

  /// Whether you can press its name to sort by it.
  final bool sortable;
}

/// Rows and columns on a card. It scrolls sideways when it does not fit.
///
/// Sorting is up to you: [onSort] tells which name was pressed.
///
/// ```dart
/// SquishTable(
///   columns: const [
///     SquishColumn('Name', sortable: true),
///     SquishColumn('Points', numeric: true, sortable: true),
///   ],
///   sortColumn: column,
///   ascending: ascending,
///   onSort: (column, ascending) => sort(column, ascending: ascending),
///   rows: [
///     for (final player in players)
///       [Text(player.name), Text('${player.points}')],
///   ],
/// )
/// ```
class SquishTable extends StatelessWidget {
  /// Creates a table. Every row needs as many cells as there are [columns].
  const SquishTable({
    super.key,
    required this.columns,
    required this.rows,
    this.footer,
    this.caption,
    this.selected = const {},
    this.sortColumn,
    this.ascending = true,
    this.onSort,
  });

  /// From start to end.
  final List<SquishColumn> columns;

  /// The cells of each row, usually a [Text].
  final List<List<Widget>> rows;

  /// A last row that stands out, such as a total.
  final List<Widget>? footer;

  /// Small text below the table.
  final String? caption;

  /// The indexes of the rows that stand out.
  final Set<int> selected;

  /// The index of the column that the rows are sorted by.
  final int? sortColumn;

  /// Whether the lowest comes first.
  final bool ascending;

  /// Called with the column whose name was pressed, and whether the lowest should
  /// come first. Pressing the same name again turns the order around.
  final void Function(int column, bool ascending)? onSort;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final side = isNarrow(context) ? 14.0 : 18.0;
    final line = BorderSide(width: 2, color: colors.border);
    final head = theme.text(
      size: 14,
      lineHeight: 20,
      weight: FontWeight.w700,
      color: colors.mutedForeground,
    );

    Widget cell(int column, Widget child) => Align(
      alignment: columns[column].numeric
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: child,
    );

    Widget padded(int column, Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: side, vertical: 12),
      child: cell(column, child),
    );

    TableRow row(
      List<Widget> cells, {
      Color? color,
      TextStyle? style,
      bool ruled = true,
    }) {
      assert(cells.length == columns.length, 'A row needs a cell per column.');
      return TableRow(
        decoration: BoxDecoration(
          color: color,
          border: ruled ? Border(top: line) : null,
        ),
        children: [
          for (final (i, child) in cells.indexed)
            padded(
              i,
              DefaultTextStyle.merge(
                style: style,
                softWrap: false,
                child: child,
              ),
            ),
        ],
      );
    }

    final table = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: colors.muted),
          children: [
            for (final (i, column) in columns.indexed)
              if (column.sortable && onSort != null)
                _SortKey(
                  column,
                  order: sortColumn == i ? ascending : null,
                  side: side,
                  style: head,
                  onPressed: () => onSort!(i, sortColumn != i || !ascending),
                )
              else
                padded(i, Text(column.label, softWrap: false, style: head)),
          ],
        ),
        for (final (i, cells) in rows.indexed)
          row(
            cells,
            color: selected.contains(i) ? colors.secondary.color : null,
          ),
        if (footer case final footer?)
          row(
            footer,
            color: colors.muted,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
      ],
    );

    return PopupPanel(
      radius: theme.radius * 1.2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: table,
              ),
            ),
          ),
          if (caption case final caption?)
            Container(
              padding: EdgeInsets.symmetric(horizontal: side, vertical: 12),
              decoration: BoxDecoration(border: Border(top: line)),
              child: Text(
                caption,
                style: theme.text(
                  size: 14,
                  lineHeight: 20,
                  color: colors.mutedForeground,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The name of a column that you can sort by.
class _SortKey extends StatelessWidget {
  const _SortKey(
    this.column, {
    required this.order,
    required this.side,
    required this.style,
    required this.onPressed,
  });

  final SquishColumn column;

  /// Whether the lowest comes first, or null when it is sorted another way.
  final bool? order;
  final double side;
  final TextStyle style;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final words = theme.words;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return PressDetector(
      onPressed: onPressed,
      button: true,
      semanticValue: switch (order) {
        true => words.ascending,
        false => words.descending,
        null => null,
      },
      builder: (context, state) {
        final color = order == null ? style.color! : colors.primaryText;
        return Container(
          color: state.down || state.focused
              ? colors.secondary.color
              : colors.muted,
          padding: EdgeInsets.symmetric(horizontal: side),
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisAlignment: column.numeric
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text(
                column.label,
                softWrap: false,
                style: style.copyWith(
                  color: state.hovered ? colors.foreground : color,
                ),
              ),
              AnimatedRotation(
                turns: order ?? false ? 0.5 : 0,
                curve: SquishCurves.squish,
                duration: Duration(milliseconds: still ? 0 : 300),
                child: Opacity(
                  opacity: order == null ? 0.45 : 1,
                  child: GlyphIcon(
                    Glyph.chevron,
                    size: 16,
                    stroke: 3.5,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

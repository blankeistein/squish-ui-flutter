import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'curves.dart';
import 'glyph.dart';
import 'opener.dart';
import 'option.dart';
import 'option_list.dart';
import 'press.dart';
import 'theme.dart';

/// Something in a [SquishMenu]: a [SquishMenuItem], [SquishMenuCheck],
/// [SquishMenuChoice], [SquishMenuLabel] or [SquishMenuDivider].
@immutable
sealed class SquishMenuEntry {
  const SquishMenuEntry();
}

/// Does something, and closes the menu.
class SquishMenuItem extends SquishMenuEntry {
  /// Creates an item. It is disabled when [onPressed] is null.
  const SquishMenuItem({
    required this.label,
    required this.onPressed,
    this.leading,
    this.shortcut,
    this.destructive = false,
  });

  /// What it does.
  final String label;

  /// Called after the menu has closed.
  final VoidCallback? onPressed;

  /// Before the [label], usually an [Icon].
  final Widget? leading;

  /// The keys that do the same, such as "⌘D". You handle those yourself.
  final String? shortcut;

  /// Whether it deletes or breaks something.
  final bool destructive;
}

/// Turns something on or off. The menu stays open.
class SquishMenuCheck extends SquishMenuEntry {
  /// Creates a tick. It is disabled when [onChanged] is null.
  const SquishMenuCheck({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// What it is about.
  final String label;

  /// Whether it is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool>? onChanged;
}

/// Something to choose one of. Choosing closes the menu.
class SquishMenuChoice<T> extends SquishMenuEntry {
  /// Creates one row for each of the [options].
  const SquishMenuChoice({
    required this.value,
    required this.onChanged,
    required this.options,
  });

  /// The chosen one.
  final T value;

  /// Called with the new choice, after the menu has closed.
  final ValueChanged<T> onChanged;

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  List<_Row> get _rows => [
    for (final option in options)
      (
        label: option.label,
        leading: option.leading,
        shortcut: null,
        destructive: false,
        mark: _Mark.radio,
        on: option.value == value,
        close: true,
        act: option.enabled
            ? () {
                if (option.value != value) onChanged(option.value);
              }
            : null,
      ),
  ];
}

/// Names the entries below it.
class SquishMenuLabel extends SquishMenuEntry {
  /// Creates a name.
  const SquishMenuLabel(this.text);

  /// The name.
  final String text;
}

/// A line between entries.
class SquishMenuDivider extends SquishMenuEntry {
  /// Creates a line.
  const SquishMenuDivider();
}

/// Builds what opens a [SquishMenu]. Call [show] when it is pressed. [open] tells
/// whether the menu is open.
typedef SquishMenuBuilder =
    Widget Function(BuildContext context, VoidCallback show, bool open);

/// A list of actions behind a button. It comes up from the bottom on a phone, and
/// opens next to the button on a larger screen.
///
/// ```dart
/// SquishMenu(
///   items: [
///     SquishMenuItem(label: 'Rename', onPressed: rename),
///     const SquishMenuDivider(),
///     SquishMenuItem(label: 'Delete', destructive: true, onPressed: delete),
///   ],
///   builder: (context, show, open) => SquishButton.icon(
///     variant: SquishButtonVariant.outline,
///     icon: const Icon(Icons.more_horiz),
///     semanticLabel: 'More',
///     latched: open,
///     onPressed: show,
///   ),
/// )
/// ```
class SquishMenu extends StatelessWidget {
  /// Creates a menu.
  const SquishMenu({
    super.key,
    this.title,
    required this.items,
    required this.builder,
  });

  /// Above the list on a phone, where the button may be out of sight. A screen
  /// reader says it everywhere.
  final String? title;

  /// What is in it, from top to bottom.
  final List<SquishMenuEntry> items;

  /// Builds the button.
  final SquishMenuBuilder builder;

  @override
  Widget build(BuildContext context) =>
      _MenuHost(title: title, items: items, builder: builder);
}

/// Something to press or hold for a list of actions, such as a photo or a
/// message. A finger holds it, and a mouse uses its right button.
///
/// Not everyone finds this, so also offer the actions somewhere else. On the web,
/// call `BrowserContextMenu.disableContextMenu()` when your app starts, or the
/// browser shows its own menu as well.
///
/// ```dart
/// SquishContextMenu(
///   title: 'Photo',
///   items: [
///     SquishMenuItem(label: 'Share', onPressed: share),
///     SquishMenuItem(label: 'Delete', destructive: true, onPressed: delete),
///   ],
///   child: photo,
/// )
/// ```
class SquishContextMenu extends StatelessWidget {
  /// Creates a menu on [child].
  const SquishContextMenu({
    super.key,
    this.title,
    required this.items,
    required this.child,
  });

  /// Above the list on a phone. A screen reader says it everywhere.
  final String? title;

  /// What is in it, from top to bottom.
  final List<SquishMenuEntry> items;

  /// What the menu is about.
  final Widget child;

  @override
  Widget build(BuildContext context) => _MenuHost(
    title: title,
    items: items,
    builder: (context, show, open) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) {
        if (SquishTheme.of(context).haptics) {
          unawaited(HapticFeedback.mediumImpact());
        }
        show(details.globalPosition);
      },
      onSecondaryTapUp: (details) => show(details.globalPosition),
      excludeFromSemantics: true,
      // A screen reader does not point anywhere.
      child: Semantics(container: true, onLongPress: show, child: child),
    ),
  );
}

/// Opens the list, next to a point when one is given.
class _MenuHost extends StatefulWidget {
  const _MenuHost({
    required this.title,
    required this.items,
    required this.builder,
  });

  final String? title;
  final List<SquishMenuEntry> items;
  final Widget Function(
    BuildContext context,
    void Function([Offset? at]) show,
    bool open,
  )
  builder;

  @override
  State<_MenuHost> createState() => _MenuHostState();
}

class _MenuHostState extends State<_MenuHost> with OpensPanel {
  // The panel is not below this widget, so it has to hear about changes.
  late final _items = ValueNotifier(widget.items);

  @override
  void didUpdateWidget(_MenuHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _items.value = widget.items;
    });
  }

  @override
  void dispose() {
    super.dispose();
    // The panel leaves after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _items.dispose());
  }

  Future<void> _show([Offset? at]) async {
    final act = await openPanel<VoidCallback>(
      label: widget.title,
      height: widget.items.length * 44 + 16,
      fill: at == null,
      at: at,
      builder: (context, {required sheet}) => PanelList(
        sheet: sheet,
        title: widget.title,
        child: ValueListenableBuilder(
          valueListenable: _items,
          builder: (context, items, _) => _Entries(items, large: sheet),
        ),
      ),
    );
    act?.call();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _show, isOpen);
}

enum _Mark { none, check, radio }

/// A row that you can press.
typedef _Row = ({
  String label,
  Widget? leading,
  String? shortcut,
  bool destructive,
  _Mark mark,
  bool on,
  bool close,
  VoidCallback? act,
});

class _Entries extends StatelessWidget {
  const _Entries(this.items, {required this.large});

  final List<SquishMenuEntry> items;
  final bool large;

  static List<_Row> _rows(SquishMenuEntry entry) => switch (entry) {
    SquishMenuItem() => [
      (
        label: entry.label,
        leading: entry.leading,
        shortcut: entry.shortcut,
        destructive: entry.destructive,
        mark: _Mark.none,
        on: false,
        close: true,
        act: entry.onPressed,
      ),
    ],
    SquishMenuCheck(:final onChanged) => [
      (
        label: entry.label,
        leading: null,
        shortcut: null,
        destructive: false,
        mark: _Mark.check,
        on: entry.value,
        close: false,
        act: onChanged == null ? null : () => onChanged(!entry.value),
      ),
    ],
    SquishMenuChoice<Object?>() => entry._rows,
    SquishMenuLabel() || SquishMenuDivider() => const [],
  };

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final rows = [for (final entry in items) _rows(entry)];
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: large ? 0 : 208),
      child: OptionList(
        options: [
          for (final row in rows.expand((rows) => rows))
            SquishOption(
              value: null,
              label: row.label,
              enabled: row.act != null,
            ),
        ],
        builder: (nodes) {
          var next = 0;
          return [
            for (final (i, entry) in items.indexed)
              if (entry is SquishMenuLabel)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      entry.text,
                      style: theme.text(
                        size: 14,
                        lineHeight: 20,
                        weight: FontWeight.w700,
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  ),
                )
              else if (entry is SquishMenuDivider)
                Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  color: theme.colors.border,
                )
              else
                for (final row in rows[i]) _row(context, row, nodes[next++]),
          ];
        },
      ),
    );
  }

  Widget _row(BuildContext context, _Row row, FocusNode node) => PressDetector(
    onPressed: row.act == null
        ? null
        : row.close
        ? () => Navigator.pop(context, row.act)
        : row.act,
    focusNode: node,
    button: true,
    checked: row.mark == _Mark.none ? null : row.on,
    exclusive: row.mark == _Mark.radio ? true : null,
    builder: (context, state) {
      final theme = SquishTheme.of(context);
      final colors = theme.colors;
      final lit = state.down || state.hovered || state.focused;
      final fill = row.destructive ? colors.destructive : colors.secondary;
      final color = lit
          ? fill.foreground
          : row.destructive
          ? colors.destructiveText
          : colors.foreground;

      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(theme.radius * 0.8),
          color: lit ? fill.color : null,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: large ? 52 : 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: IconTheme.merge(
              data: IconThemeData(color: color, size: 22),
              child: Row(
                spacing: 12,
                children: [
                  if (row.mark != _Mark.none) _MarkBox(row.mark, on: row.on),
                  ?row.leading,
                  Expanded(
                    child: Text(
                      row.label,
                      style: theme.text(weight: FontWeight.w500, color: color),
                    ),
                  ),
                  if (row.shortcut case final shortcut?)
                    Text(
                      shortcut,
                      // Keeps the order of the keys.
                      textDirection: TextDirection.ltr,
                      style: theme.text(
                        size: 14,
                        lineHeight: 20,
                        weight: FontWeight.w700,
                        color: lit ? color : colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MarkBox extends StatelessWidget {
  const _MarkBox(this.mark, {required this.on});

  final _Mark mark;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final radio = mark == _Mark.radio;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: radio ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: radio
            ? null
            : BorderRadius.circular((theme.radius * 0.45).clamp(0, 8)),
        color: on ? colors.primary.color : colors.card,
        border: Border.all(
          width: 2,
          color: on ? colors.primary.color : colors.input,
        ),
      ),
      child: AnimatedScale(
        scale: on ? 1 : 0,
        duration: Duration(milliseconds: still ? 0 : (on ? 300 : 75)),
        curve: on ? SquishCurves.release : Curves.easeOut,
        child: radio
            ? Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary.foreground,
                ),
              )
            : GlyphIcon(
                Glyph.check,
                size: 16,
                stroke: 3.75,
                color: colors.primary.foreground,
              ),
      ),
    );
  }
}

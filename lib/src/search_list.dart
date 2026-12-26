import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'input.dart';
import 'option.dart';
import 'option_row.dart';
import 'press.dart';
import 'theme.dart';

/// A search field with a list below it. Gives the choice to [Navigator.pop], in a
/// record. With [onPicked] it stays open, and more than one can be chosen.
class SearchList<T> extends StatefulWidget {
  /// Creates a list.
  const SearchList({
    super.key,
    required this.options,
    this.chosen = -1,
    this.placeholder,
    this.nothing,
    required this.large,
    this.height = 300,
    this.picked = const {},
    this.max,
    this.onPicked,
  });

  /// What there is to choose from.
  final List<SquishOption<T>> options;

  /// The index of the one that is chosen already, or -1.
  final int chosen;

  /// In the search field while it is empty.
  final String? placeholder;

  /// Shown when nothing matches.
  final String? nothing;

  /// Whether it is for fingers.
  final bool large;

  /// The height of the list. It stays the same while you search.
  final double height;

  /// The indexes of those that are chosen already, with [onPicked].
  final Set<int> picked;

  /// How many can be chosen, with [onPicked].
  final int? max;

  /// Called for every change, with the indexes of all that are chosen.
  final ValueChanged<Set<int>>? onPicked;

  @override
  State<SearchList<T>> createState() => _SearchListState<T>();
}

class _SearchListState<T> extends State<SearchList<T>> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _litKey = GlobalKey();
  final _focus = FocusNode();
  late final _picked = {...widget.picked};

  bool get _multiple => widget.onPicked != null;

  /// What matches, as indexes in the options.
  late List<int> _found = [for (var i = 0; i < widget.options.length; i++) i];

  /// The place in [_found] that Enter chooses.
  late int _lit = widget.chosen;

  @override
  void initState() {
    super.initState();
    if (_lit < 0) _lit = _nextFrom(0, 1);
    _reveal(0.5);
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _enabled(int place) {
    final i = _found[place];
    final full = _picked.length >= (widget.max ?? widget.options.length);
    return widget.options[i].enabled &&
        (!_multiple || !full || _picked.contains(i));
  }

  /// The first one from [place] that can be chosen, or -1.
  int _nextFrom(int place, int step) {
    for (var i = 0; i < _found.length; i++) {
      final at = (place + i * step) % _found.length;
      if (_enabled(at)) return at;
    }
    return -1;
  }

  /// How well [option] matches: at the start of a word comes first. Null when it
  /// does not.
  static int? _rank(SquishOption<Object?> option, String text) {
    final label = option.label.toLowerCase();
    if (label.startsWith(text)) return 0;
    if (label.contains(' $text')) return 1;
    if (label.contains(text)) return 2;
    // Only whole words of the description, or too much would match.
    final more = ' ${option.description?.toLowerCase() ?? ''}';
    return more.contains(' $text') ? 3 : null;
  }

  void _search(String value) {
    final text = value.trim().toLowerCase();
    final ranks = <int, int>{
      for (final (i, option) in widget.options.indexed) i: ?_rank(option, text),
    };
    setState(() {
      _found = [
        for (var rank = 0; rank < 4; rank++)
          for (final MapEntry(:key, :value) in ranks.entries)
            if (value == rank) key,
      ];
      _lit = _nextFrom(0, 1);
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _choose(int place) {
    // Enter, or a press next to the field, takes the focus away.
    if (_multiple && !widget.large) _focus.requestFocus();
    if (place < 0 || !_enabled(place)) return;
    final i = _found[place];
    if (!_multiple) {
      Navigator.pop(context, (widget.options[i].value,));
      return;
    }
    setState(() {
      if (!_picked.remove(i)) _picked.add(i);
      _lit = place;
    });
    widget.onPicked!({..._picked});
  }

  void _reveal(double? alignment) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _litKey.currentContext;
      if (!mounted || context == null) return;
      if (alignment != null) {
        Scrollable.ensureVisible(context, alignment: alignment);
        return;
      }
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(context, alignmentPolicy: policy);
      }
    });
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || _lit < 0) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    setState(() => _lit = _nextFrom(_lit + step, step));
    _reveal(null);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final side = widget.large ? 12.0 : 6.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(side, side, side, 6),
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _onKey,
            child: SquishInput(
              controller: _text,
              focusNode: _focus,
              autofocus: true,
              autocorrect: false,
              leading: const GlyphIcon(Glyph.search),
              placeholder: widget.placeholder ?? theme.words.search,
              semanticLabel: widget.placeholder ?? theme.words.search,
              textInputAction: TextInputAction.search,
              onChanged: _search,
              onSubmitted: (_) => _choose(_lit),
            ),
          ),
        ),
        Flexible(
          child: SizedBox(
            height: widget.height,
            child: _found.isEmpty
                ? Center(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        widget.nothing ?? theme.words.nothingFound,
                        textAlign: TextAlign.center,
                        style: theme.text(color: theme.colors.mutedForeground),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(side, 0, side, side),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (place, i) in _found.indexed)
                          KeyedSubtree(
                            key: place == _lit ? _litKey : ValueKey(i),
                            child: _row(place, i),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        if (_multiple && widget.large)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: SquishButton(
              onPressed: () => Navigator.pop(context),
              child: Text(theme.words.done),
            ),
          ),
      ],
    );
  }

  Widget _row(int place, int i) {
    final option = widget.options[i];
    final chosen = _multiple ? _picked.contains(i) : i == widget.chosen;
    return PressDetector(
      onPressed: _enabled(place) ? () => _choose(place) : null,
      button: !_multiple,
      selected: _multiple ? null : chosen,
      checked: _multiple ? chosen : null,
      exclusive: _multiple ? null : true,
      builder: (context, state) => OptionRow(
        option,
        chosen: chosen,
        box: _multiple,
        lit: place == _lit || state.down || state.hovered || state.focused,
        large: widget.large,
      ),
    );
  }
}

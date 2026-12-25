import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'colors.dart';
import 'glyph.dart';
import 'press.dart';
import 'surface.dart';
import 'theme.dart';

/// The days from [start] to [end], with both of them included.
@immutable
class SquishDateRange {
  /// Creates a range. Without [end], only the first day is chosen so far.
  const SquishDateRange(this.start, [this.end]);

  /// The first day.
  final DateTime start;

  /// The last day, or null while that is not chosen yet.
  final DateTime? end;

  @override
  bool operator ==(Object other) =>
      other is SquishDateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'SquishDateRange($start, $end)';
}

/// Shows a month to choose a day from. Tap the name of the month to go to
/// another month or year in a few steps.
///
/// Put it in a [SquishCard], or use a [SquishDatePicker] to save room.
///
/// ```dart
/// SquishCalendar(
///   value: day,
///   onChanged: (value) => setState(() => day = value),
/// )
/// ```
class SquishCalendar extends StatefulWidget {
  /// Creates a calendar for one day.
  const SquishCalendar({
    super.key,
    this.value,
    required this.onChanged,
    this.firstDay,
    this.lastDay,
    this.isEnabled,
    this.today,
    this.cellSize,
    this.autofocus = false,
  }) : _range = false,
       range = null,
       onRangeChanged = null;

  /// Creates a calendar for a first and a last day.
  const SquishCalendar.range({
    super.key,
    SquishDateRange? value,
    required ValueChanged<SquishDateRange>? onChanged,
    this.firstDay,
    this.lastDay,
    this.isEnabled,
    this.today,
    this.cellSize,
    this.autofocus = false,
  }) : _range = true,
       range = value,
       onRangeChanged = onChanged,
       value = null,
       onChanged = null;

  final bool _range;

  /// The chosen day.
  final DateTime? value;

  /// Called with the day that someone chooses, at midnight. Without it nothing
  /// can be chosen.
  final ValueChanged<DateTime>? onChanged;

  /// The chosen days of [SquishCalendar.range].
  final SquishDateRange? range;

  /// Called with the days that someone chooses. It comes twice: with only a
  /// start, and then with an end as well.
  final ValueChanged<SquishDateRange>? onRangeChanged;

  /// The first day that can be chosen.
  final DateTime? firstDay;

  /// The last day that can be chosen.
  final DateTime? lastDay;

  /// Whether a day can be chosen, for days off and such.
  final bool Function(DateTime day)? isEnabled;

  /// The day with a dot. It is the date of the device by default.
  final DateTime? today;

  /// The width and height of a day. It follows the width of the screen by
  /// default, up to 44 pixels.
  final double? cellSize;

  /// Whether the chosen day takes the keyboard focus right away.
  final bool autofocus;

  @override
  State<SquishCalendar> createState() => _SquishCalendarState();
}

enum _View { days, months, years }

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _plus(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// The same day in another month, or its last day when that is too short.
DateTime _plusMonths(DateTime day, int months) {
  final last = DateTime(day.year, day.month + months + 1, 0);
  return DateTime(last.year, last.month, math.min(day.day, last.day));
}

class _SquishCalendarState extends State<SquishCalendar>
    with SingleTickerProviderStateMixin {
  static const _rows = 6;

  late DateTime _month;
  _View _view = _View.days;

  /// The day that the arrow keys start from.
  DateTime? _cursor;
  final _nodes = List.generate(_rows * 7, (_) => FocusNode());

  /// Slides the new month in.
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  int _side = 1;

  DateTime get _today => _day(widget.today ?? DateTime.now());
  DateTime? get _start => widget._range ? widget.range?.start : widget.value;
  DateTime? get _end => widget._range ? widget.range?.end : widget.value;
  bool get _usable =>
      widget._range ? widget.onRangeChanged != null : widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    final day = _within(_start ?? _today);
    _month = DateTime(day.year, day.month);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nodes[_indexOf(_home)].requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(SquishCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = widget._range ? oldWidget.range?.start : oldWidget.value;
    final start = _start;
    if (start != null && (old == null || _day(old) != _day(start))) {
      _month = DateTime(start.year, start.month);
      _cursor = null;
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// The closest day to [day] that is not too early or too late.
  DateTime _within(DateTime day) {
    if (widget.firstDay case final first? when day.isBefore(_day(first))) {
      return _day(first);
    }
    if (widget.lastDay case final last? when day.isAfter(_day(last))) {
      return _day(last);
    }
    return _day(day);
  }

  bool _allowed(DateTime day) =>
      _usable && _within(day) == day && (widget.isEnabled?.call(day) ?? true);

  /// Whether there is anything to choose from [from] until just before [to].
  bool _reaches(DateTime from, DateTime to) =>
      !(widget.lastDay?.isBefore(from) ?? false) &&
      (widget.firstDay == null || _day(widget.firstDay!).isBefore(to));

  int get _firstWeekday => SquishTheme.of(context).words.firstWeekday;

  /// The day in the top corner.
  DateTime get _corner =>
      _plus(_month, -((_month.weekday - _firstWeekday) % 7));

  int _indexOf(DateTime day) =>
      // Rounded, because a day can have 23 hours.
      (day.difference(_corner).inHours / 24).round();

  /// The day that the Tab key goes to.
  DateTime get _home {
    bool shown(DateTime? day) =>
        day != null && day.year == _month.year && day.month == _month.month;
    for (final day in [_cursor, _start, _today]) {
      if (shown(day)) return _within(day!);
    }
    return _within(_month);
  }

  void _go(DateTime month, {_View? view}) {
    final next = DateTime(month.year, month.month);
    if (next == _month && (view ?? _view) == _view) return;
    _side = next.isBefore(_month) ? -1 : 1;
    setState(() {
      _month = next;
      _view = view ?? _view;
    });
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      unawaited(_slide.forward(from: 0));
    }
  }

  void _step(int by) {
    final years = switch (_view) {
      _View.days => 0,
      _View.months => by,
      _View.years => by * 12,
    };
    _go(
      DateTime(
        _month.year + years,
        _month.month + (_view == _View.days ? by : 0),
      ),
    );
  }

  /// The first year on the page with years.
  int get _firstYear => _month.year - _month.year % 12;

  bool _canStep(int by) {
    final (from, to) = switch (_view) {
      _View.days => (
        DateTime(_month.year, _month.month + by),
        DateTime(_month.year, _month.month + by + 1),
      ),
      _View.months => (
        DateTime(_month.year + by),
        DateTime(_month.year + by + 1),
      ),
      _View.years => (
        DateTime(_firstYear + by * 12),
        DateTime(_firstYear + by * 12 + 12),
      ),
    };
    return by < 0
        ? widget.firstDay == null || _day(widget.firstDay!).isBefore(to)
        : widget.lastDay == null || !widget.lastDay!.isBefore(from);
  }

  void _choose(DateTime day) {
    _cursor = day;
    if (day.month != _month.month) _go(day);
    if (!widget._range) {
      widget.onChanged!(day);
      return;
    }
    final range = widget.range;
    if (range == null || range.end != null) {
      widget.onRangeChanged!(SquishDateRange(day));
    } else {
      final other = _day(range.start);
      widget.onRangeChanged!(
        day.isBefore(other)
            ? SquishDateRange(day, other)
            : SquishDateRange(other, day),
      );
    }
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final focused = _nodes.indexWhere((node) => node.hasFocus);
    if (focused < 0) return KeyEventResult.ignored;
    final from = _plus(_corner, focused);
    final forward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final column = focused % 7;

    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => _plus(from, forward),
      LogicalKeyboardKey.arrowLeft => _plus(from, -forward),
      LogicalKeyboardKey.arrowDown => _plus(from, 7),
      LogicalKeyboardKey.arrowUp => _plus(from, -7),
      LogicalKeyboardKey.home => _plus(from, -column),
      LogicalKeyboardKey.end => _plus(from, 6 - column),
      LogicalKeyboardKey.pageDown => _plusMonths(from, 1),
      LogicalKeyboardKey.pageUp => _plusMonths(from, -1),
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    final day = _cursor = _within(to);
    if (day.month != _month.month || day.year != _month.year) _go(day);
    setState(() {});
    // The new month gives the nodes to other days.
    _nodes[_indexOf(day)].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final words = theme.words;
    final cell =
        widget.cellSize ??
        math.min(44.0, MediaQuery.sizeOf(context).width * 0.105);

    final title = switch (_view) {
      _View.days => words.month(_month),
      _View.months => '${_month.year}',
      _View.years => '$_firstYear – ${_firstYear + 11}',
    };

    // The days do not grow, so the text cannot grow without end either.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: cell * 7,
          child: GestureDetector(
            excludeFromSemantics: true,
            onHorizontalDragEnd: (details) {
              final speed = details.primaryVelocity ?? 0;
              if (speed.abs() < 200) return;
              final ltr = Directionality.of(context) == TextDirection.ltr;
              final by = (speed < 0) == ltr ? 1 : -1;
              if (_canStep(by)) _step(by);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _arrow(-1, words.previousMonth),
                    Expanded(child: Center(child: _caption(title, theme))),
                    _arrow(1, words.nextMonth),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: _slide,
                  builder: (context, child) {
                    final left =
                        1 - Curves.easeOutCubic.transform(_slide.value);
                    final ltr = Directionality.of(context) == TextDirection.ltr;
                    return Opacity(
                      opacity: 1 - left * 0.8,
                      child: Transform.translate(
                        offset: Offset(left * 28 * (ltr ? _side : -_side), 0),
                        child: child,
                      ),
                    );
                  },
                  child: switch (_view) {
                    _View.days => _days(cell, theme),
                    _View.months => _choices(cell, [
                      for (final (index, name) in words.shortMonths.indexed)
                        (
                          name,
                          words.months[index],
                          DateTime(_month.year, index + 1),
                          DateTime(_month.year, index + 2),
                          index + 1 == _month.month,
                        ),
                    ], _View.days),
                    _View.years => _choices(cell, [
                      for (
                        var year = _firstYear;
                        year < _firstYear + 12;
                        year++
                      )
                        (
                          '$year',
                          '$year',
                          DateTime(year, _month.month),
                          DateTime(year + 1),
                          year == _month.year,
                        ),
                    ], _View.months),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _arrow(int by, String label) {
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return SquishButton.icon(
      size: SquishButtonSize.small,
      variant: SquishButtonVariant.outline,
      onPressed: _canStep(by) ? () => _step(by) : null,
      icon: RotatedBox(
        quarterTurns: (by < 0) == ltr ? 1 : 3,
        child: const GlyphIcon(Glyph.chevron, stroke: 3),
      ),
      semanticLabel: label,
    );
  }

  /// The name of the month, which opens the months and then the years.
  Widget _caption(String title, SquishThemeData theme) {
    final last = _view == _View.years;
    return PressDetector(
      onPressed: () => setState(
        () => _view = switch (_view) {
          _View.days => _View.months,
          _View.months => _View.years,
          _View.years => _View.days,
        },
      ),
      button: true,
      builder: (context, state) => SquishSurface(
        color: state.down || state.hovered
            ? theme.colors.muted
            : theme.colors.muted.withValues(alpha: 0),
        edgeColor: theme.colors.muted.withValues(alpha: 0),
        radius: theme.radius * 0.6,
        depth: 0,
        press: state.press,
        focusColor: state.focused ? theme.colors.ring : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.text(
                    size: 18,
                    lineHeight: 24,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              RotatedBox(
                quarterTurns: last ? 2 : 0,
                child: GlyphIcon(
                  Glyph.chevron,
                  size: 16,
                  stroke: 3.5,
                  color: theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _days(double cell, SquishThemeData theme) {
    final home = _home;
    final corner = _corner;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  SizedBox(
                    width: cell,
                    height: 32,
                    child: Center(
                      child: Text(
                        theme.words.weekdays[(_firstWeekday - 1 + i) % 7],
                        maxLines: 1,
                        style: theme.text(
                          size: 14,
                          lineHeight: 20,
                          weight: FontWeight.w700,
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var row = 0; row < _rows; row++)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  for (var column = 0; column < 7; column++)
                    _cell(
                      _plus(corner, row * 7 + column),
                      _nodes[row * 7 + column],
                      cell,
                      theme,
                      home: home,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(
    DateTime day,
    FocusNode node,
    double size,
    SquishThemeData theme, {
    required DateTime home,
  }) {
    final colors = theme.colors;
    final start = _start == null ? null : _day(_start!);
    final end = _end == null ? null : _day(_end!);
    final chosen = day == start || day == end;
    final between =
        start != null && end != null && day.isAfter(start) && day.isBefore(end);
    final band = start != end && end != null && (chosen || between);
    final allowed = _allowed(day);
    node.skipTraversal = day != home;

    final corner = Radius.circular(theme.radius * 0.75);
    final column = (day.weekday - _firstWeekday) % 7;
    final key = PressDetector(
      onPressed: allowed ? () => _choose(day) : null,
      focusNode: node,
      button: true,
      selected: chosen || between,
      semanticLabel: theme.words.date(day),
      builder: (context, state) => SquishSurface(
        color: chosen
            ? colors.primary.color
            : state.down
            ? colors.secondary.color
            : state.hovered
            ? colors.muted
            : colors.muted.withValues(alpha: 0),
        // The edge only shows once you choose it.
        edgeColor: chosen
            ? colors.primary.edge
            : colors.primary.edge.withValues(alpha: 0),
        radius: theme.radius * 0.75,
        depth: theme.smallDepth,
        press: state.press,
        squash: state.squash,
        focusColor: state.focused ? colors.ring : null,
        child: ExcludeSemantics(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '${day.day}',
                style: theme.text(
                  size: size * 0.37,
                  lineHeight: size * 0.5,
                  weight: FontWeight.w700,
                  color: chosen
                      ? colors.primary.foreground
                      : between
                      ? colors.secondary.foreground
                      : null,
                ),
              ),
              if (day == _today)
                Positioned(
                  bottom: size * 0.07,
                  child: SizedBox.square(
                    dimension: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: chosen
                            ? colors.primary.foreground
                            : colors.primary.color,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Runs behind the days from the first to the last.
          if (band &&
              !(day == start && column == 6) &&
              !(day == end && column == 0))
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: day == start ? size / 2 : 0,
              // Overlaps the next one, or a thin line shows between them.
              end: day == end
                  ? size / 2
                  : column == 6
                  ? 0
                  : -1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.secondary.color,
                  borderRadius: BorderRadiusDirectional.horizontal(
                    start: column == 0 ? corner : Radius.zero,
                    end: column == 6 ? corner : Radius.zero,
                  ),
                ),
              ),
            ),
          if (day.month == _month.month)
            key
          else
            Opacity(opacity: 0.45, child: key),
        ],
      ),
    );
  }

  /// Three columns of months or years, as high as the days.
  Widget _choices(
    double cell,
    List<(String, String, DateTime, DateTime, bool)> choices,
    _View next,
  ) {
    return SizedBox(
      height: 32 + _rows * (cell + 4),
      child: Column(
        children: [
          for (var row = 0; row < 4; row++)
            Expanded(
              child: Row(
                children: [
                  for (final (text, label, from, to, chosen)
                      in choices.skip(row * 3).take(3))
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: _choice(
                          text,
                          label,
                          chosen: chosen,
                          onPressed: _reaches(from, to)
                              ? () => _go(from, view: next)
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _choice(
    String text,
    String label, {
    required bool chosen,
    required VoidCallback? onPressed,
  }) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final fill = chosen
        ? colors.primary
        : SquishFill(
            color: colors.card,
            foreground: colors.foreground,
            edge: colors.border,
          );
    return PressDetector(
      onPressed: onPressed,
      button: true,
      selected: chosen,
      semanticLabel: label,
      builder: (context, state) => SquishSurface(
        color: state.hovered && !chosen ? colors.muted : fill.color,
        borderColor: chosen ? null : colors.border,
        edgeColor: fill.edge,
        radius: theme.radius * 0.75,
        depth: theme.smallDepth,
        press: state.press,
        squash: state.squash,
        focusColor: state.focused ? colors.ring : null,
        child: ExcludeSemantics(
          child: Center(
            child: Text(
              text,
              style: theme.text(
                weight: FontWeight.w700,
                color: fill.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

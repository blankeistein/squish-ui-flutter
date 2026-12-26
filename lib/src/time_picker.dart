import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'picker.dart';
import 'popup.dart';
import 'surface.dart';
import 'theme.dart';

/// An hour and a minute.
@immutable
class SquishTime implements Comparable<SquishTime> {
  /// Creates a time, with an [hour] from 0 to 23.
  const SquishTime(this.hour, [this.minute = 0])
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Takes the time of a date.
  SquishTime.of(DateTime date) : this(date.hour, date.minute);

  /// From 0 to 23.
  final int hour;

  /// From 0 to 59.
  final int minute;

  @override
  int compareTo(SquishTime other) =>
      (hour * 60 + minute).compareTo(other.hour * 60 + other.minute);

  @override
  bool operator ==(Object other) =>
      other is SquishTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  /// Such as 09:30, to save it.
  @override
  String toString() => '${_two(hour)}:${_two(minute)}';
}

String _two(int number) => '$number'.padLeft(2, '0');

/// A field that opens wheels for the hour and the minute. On a phone they come up
/// from the bottom. On a larger screen they open next to the field.
///
/// ```dart
/// SquishTimePicker(
///   label: 'Wake me at',
///   value: alarm,
///   onChanged: (time) => setState(() => alarm = time),
/// )
/// ```
class SquishTimePicker extends StatelessWidget {
  /// Creates a field for a time.
  const SquishTimePicker({
    super.key,
    this.value,
    required this.onChanged,
    this.label,
    this.helper,
    this.error,
    this.placeholder,
    this.semanticLabel,
    this.startAt = const SquishTime(9),
    this.minuteStep = 5,
    this.hour24,
    this.focusNode,
    this.autofocus = false,
  }) : assert(minuteStep > 0 && minuteStep < 60);

  /// The chosen time.
  final SquishTime? value;

  /// Called while the wheels turn. Without it the field is disabled.
  final ValueChanged<SquishTime>? onChanged;

  /// Above the field.
  final String? label;

  /// Below the field.
  final String? helper;

  /// What is wrong. Shown instead of [helper].
  final String? error;

  /// Shown while nothing is chosen.
  final String? placeholder;

  /// What a screen reader calls it, when there is no [label].
  final String? semanticLabel;

  /// Where the wheels stand while there is no [value].
  final SquishTime startAt;

  /// The number of minutes between two places on the wheel.
  final int minuteStep;

  /// Whether to count to 24 instead of using AM and PM. The words of the theme
  /// say so by default.
  final bool? hour24;

  /// Controls the keyboard focus.
  final FocusNode? focusNode;

  /// Whether to take the keyboard focus right away.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final placeholder = this.placeholder ?? theme.words.pickTime;
    return PickerField<void>(
      label: label,
      helper: helper,
      error: error,
      semanticLabel: semanticLabel,
      enabled: onChanged != null,
      focusNode: focusNode,
      autofocus: autofocus,
      leading: GlyphIcon(Glyph.clock, color: theme.colors.mutedForeground),
      text: switch (value) {
        final time? => theme.words.time(time.hour, time.minute, hour24: hour24),
        _ => null,
      },
      placeholder: placeholder,
      fill: false,
      height: 340,
      builder: (context, {required sheet}) =>
          _Choice(this, title: label ?? placeholder, sheet: sheet),
    );
  }
}

/// The wheels that open. They remember the time, because the route does not
/// follow the page below it.
class _Choice extends StatefulWidget {
  const _Choice(this.picker, {required this.title, required this.sheet});

  final SquishTimePicker picker;
  final String title;
  final bool sheet;

  @override
  State<_Choice> createState() => _ChoiceState();
}

class _ChoiceState extends State<_Choice> {
  late SquishTime? _value = widget.picker.value;
  late SquishTime _time = _value ?? widget.picker.startAt;

  // A time between two steps stays as it is until you spin the wheel.
  late final List<int> _minutes = {
    for (var i = 0; i < 60; i += widget.picker.minuteStep) i,
    _time.minute,
  }.toList()..sort();

  void _change(int hour, int minute) {
    final time = SquishTime(hour, minute);
    setState(() => _time = time);
    if (time == _value) return;
    _value = time;
    widget.picker.onChanged?.call(time);
  }

  // Also takes a time that you did not have to change.
  void _finish() {
    _change(_time.hour, _time.minute);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final words = theme.words;
    final hour24 = widget.picker.hour24 ?? words.hour24;
    final row = widget.sheet ? 56.0 : 48.0;
    final half = _time.hour - _time.hour % 12;

    final wheels = Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SizedBox(
          height: row * 5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: theme.depth),
                child: SquishSurface(
                  color: colors.primary.color,
                  edgeColor: colors.primary.edge,
                  radius: theme.radius * 0.8,
                  depth: theme.depth,
                  child: SizedBox(width: double.infinity, height: row),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  _Wheel(
                    label: words.hour,
                    row: row,
                    texts: [
                      for (var i = 0; i < (hour24 ? 24 : 12); i++)
                        hour24 ? _two(i) : '${i == 0 ? 12 : i}',
                    ],
                    index: hour24 ? _time.hour : _time.hour % 12,
                    autofocus: !widget.sheet,
                    onChanged: (index) =>
                        _change(hour24 ? index : half + index, _time.minute),
                  ),
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        words.timeSeparator,
                        style: theme.text(
                          size: 30,
                          lineHeight: 36,
                          weight: FontWeight.w900,
                          color: colors.primary.foreground,
                        ),
                      ),
                    ),
                  ),
                  _Wheel(
                    label: words.minute,
                    row: row,
                    texts: [for (final minute in _minutes) _two(minute)],
                    index: _minutes.indexOf(_time.minute),
                    onChanged: (index) => _change(_time.hour, _minutes[index]),
                  ),
                  if (!hour24)
                    _Wheel(
                      label: '${words.am} / ${words.pm}',
                      row: row,
                      texts: [words.am, words.pm],
                      index: half ~/ 12,
                      onChanged: (index) =>
                          _change(_time.hour % 12 + index * 12, _time.minute),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final done = Text(words.done);
    if (!widget.sheet) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 264,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              wheels,
              SquishButton(onPressed: _finish, child: done),
            ],
          ),
        ),
      );
    }
    return PopupContents(
      title: widget.title,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      actions: [
        SquishButton(
          size: SquishButtonSize.large,
          onPressed: _finish,
          child: done,
        ),
      ],
      child: wheels,
    );
  }
}

/// A column that you spin. The one in the middle is chosen.
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.label,
    required this.row,
    required this.texts,
    required this.index,
    required this.onChanged,
    this.autofocus = false,
  });

  final String label;
  final double row;
  final List<String> texts;
  final int index;
  final ValueChanged<int> onChanged;
  final bool autofocus;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final _scroll = FixedExtentScrollController(initialItem: widget.index);

  /// Two quick keys can come before the next build.
  late int _latest = widget.index;

  /// Where it turns to by itself. What it passes on the way is not chosen.
  int? _heading;

  /// Lets a wheel come to rest that a mouse left between two places.
  Timer? _rest;
  bool _focused = false;

  /// The first wheel has the focus from the start. It only shows that once
  /// someone uses the keyboard.
  late bool _quiet = widget.autofocus;

  String _typed = '';
  DateTime _typedAt = DateTime(0);

  int get _last => widget.texts.length - 1;

  @override
  void didUpdateWidget(_Wheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == _latest) return;
    _latest = widget.index;
    _turn(_latest);
  }

  @override
  void dispose() {
    _rest?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _turn(int to) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _heading = to;
      _scroll.jumpToItem(to);
      _heading = null;
      return;
    }
    _heading = to;
    unawaited(
      _scroll.animateToItem(
        to,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _choose(int to) {
    final next = to.clamp(0, _last);
    _turn(next);
    if (next == _latest) return;
    _latest = next;
    widget.onChanged(next);
  }

  void _onPass(int index) {
    if (_heading != null) {
      if (index == _heading) _heading = null;
      return;
    }
    if (index == _latest) return;
    _latest = index;
    if (SquishTheme.of(context).haptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onChanged(index);
  }

  bool _onScroll(ScrollNotification notification) {
    _rest?.cancel();
    if (notification is ScrollEndNotification) {
      _rest = Timer(const Duration(milliseconds: 140), () {
        final away = _scroll.offset - _scroll.selectedItem * widget.row;
        if (away.abs() > 0.5) _turn(_scroll.selectedItem);
      });
    }
    return true;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => _latest - 1,
      LogicalKeyboardKey.arrowDown => _latest + 1,
      LogicalKeyboardKey.pageUp => _latest - 5,
      LogicalKeyboardKey.pageDown => _latest + 5,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => _last,
      _ => _find(event.character),
    };
    if (to == null) return KeyEventResult.ignored;
    if (_quiet) setState(() => _quiet = false);
    _choose(to);
    return KeyEventResult.handled;
  }

  /// Typing 4 and 5 goes to 45.
  int? _find(String? character) {
    if (character == null || character.trim().isEmpty) return null;
    int search(String typed) => widget.texts.indexWhere(
      (text) =>
          (int.tryParse(typed) != null &&
              int.tryParse(text) == int.parse(typed)) ||
          text.toLowerCase().startsWith(typed),
    );
    final now = DateTime.now();
    final key = character.toLowerCase();
    final recent = now.difference(_typedAt) < const Duration(milliseconds: 900);
    var typed = recent ? _typed + key : key;
    if (search(typed) < 0) typed = key;
    _typed = typed;
    _typedAt = now;
    final found = search(typed);
    return found < 0 ? null : found;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final time = Duration(milliseconds: still ? 0 : 150);
    final texts = widget.texts;
    final index = widget.index;

    return Semantics(
      container: true,
      label: widget.label,
      value: texts[index],
      increasedValue: texts[math.min(index + 1, _last)],
      decreasedValue: texts[math.max(index - 1, 0)],
      onIncrease: () => _choose(_latest + 1),
      onDecrease: () => _choose(_latest - 1),
      child: ExcludeSemantics(
        child: Focus(
          autofocus: widget.autofocus,
          onKeyEvent: _onKey,
          onFocusChange: (value) => setState(() {
            _focused =
                value &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional;
            if (!value) _quiet = false;
          }),
          child: Container(
            width: 72,
            foregroundDecoration: _focused && !_quiet
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(theme.radius * 0.7),
                    border: Border.all(width: 3, color: colors.ring),
                  )
                : null,
            child: Listener(
              onPointerDown: (_) => _heading = null,
              onPointerSignal: (_) => _heading = null,
              child: NotificationListener(
                onNotification: _onScroll,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    scrollbars: false,
                    overscroll: false,
                    dragDevices: PointerDeviceKind.values.toSet(),
                  ),
                  child: ListWheelScrollView(
                    controller: _scroll,
                    physics: const FixedExtentScrollPhysics(),
                    itemExtent: widget.row,
                    // Nearly flat.
                    diameterRatio: 100,
                    onSelectedItemChanged: _onPass,
                    children: [
                      for (final (i, text) in texts.indexed)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _choose(i),
                          child: Center(
                            child: AnimatedScale(
                              duration: time,
                              // Further away is smaller.
                              scale: i == index
                                  ? 1.2
                                  : (i - index).abs() > 1
                                  ? 0.85
                                  : 1,
                              child: AnimatedDefaultTextStyle(
                                duration: time,
                                style: theme
                                    .text(
                                      size: 24,
                                      lineHeight: 32,
                                      weight: i == index
                                          ? FontWeight.w900
                                          : FontWeight.w800,
                                      color: i == index
                                          ? colors.primary.foreground
                                          : colors.mutedForeground,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                child: Text(
                                  text,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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

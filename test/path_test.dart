// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

KeepsState<T> _state<T>(WidgetTester tester) =>
    tester.state<KeepsState<T>>(find.byType(Keeps<T>));

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _phone = Size(390, 844);

Widget _list({ValueChanged<List<String>>? seen}) => SizedBox(
  width: 300,
  child: Keeps(
    const ['A', 'B', 'C', 'D'],
    (value, onChanged) => SquishSortableList(
      value: value,
      label: (item) => item,
      onChanged: (next) {
        seen?.call(next);
        onChanged(next);
      },
    ),
  ),
);

Finder _handle(String name) => find.bySemanticsLabel('Move $name');

SquishTime? _time(WidgetTester tester) => _state<SquishTime?>(tester).value;

Widget _picker(SquishTime? start, {int step = 5, bool? hour24}) => SizedBox(
  width: 300,
  child: Keeps<SquishTime?>(
    start,
    (value, onChanged) => SquishTimePicker(
      label: 'Alarm',
      value: value,
      minuteStep: step,
      hour24: hour24,
      onChanged: onChanged,
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(SquishTimePicker));
  await tester.pumpAndSettle();
}

void main() {
  group('progress ring', () {
    testWidgets('says how far it is and moves there', (tester) async {
      final handle = tester.ensureSemantics();
      Widget ring(double? value) => App(
        child: SquishProgressRing(
          value: value,
          semanticLabel: 'Goal',
          child: const Text('13'),
        ),
      );
      await tester.pumpWidget(ring(0.25));
      expect(
        tester.getSemantics(find.byType(SquishProgressRing)),
        matchesSemantics(label: 'Goal\n13', value: '25%'),
      );
      expect(
        tester.getSize(find.byType(SquishProgressRing)),
        const Size.square(128),
      );
      await tester.pumpWidget(ring(1));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(SquishProgressRing)),
        matchesSemantics(label: 'Goal\n13', value: '100%'),
      );
      await tester.pumpWidget(ring(null));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
      handle.dispose();
    });

    testWidgets('does not turn without animations', (tester) async {
      await tester.pumpWidget(
        const App(still: true, child: SquishProgressRing(value: null)),
      );
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('stepper', () {
    const steps = [
      SquishStep(title: 'Bag'),
      SquishStep(title: 'Address', description: 'Where to'),
      SquishStep(title: 'Pay'),
    ];

    for (final direction in Axis.values) {
      testWidgets('goes back to what is done, ${direction.name}', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          App(
            child: SizedBox(
              width: 340,
              child: Keeps(
                3,
                (value, onChanged) => SquishStepper(
                  value: value,
                  onChanged: onChanged,
                  direction: direction,
                  steps: steps,
                ),
              ),
            ),
          ),
        );
        // Not to what is still to come, or where you are.
        await tester.tap(find.text('3'));
        expect(_state<int>(tester).changes, 0);
        await tester.tap(find.bySemanticsLabel('Bag, Done'));
        await tester.pumpAndSettle();
        expect(_state<int>(tester).value, 1);
        expect(find.text('1'), findsOneWidget);
        expect(find.bySemanticsLabel('Bag, Done'), findsNothing);
        handle.dispose();
      });
    }

    testWidgets('has no keys without onChanged', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SizedBox(
            width: 340,
            child: SquishStepper(value: 4, steps: steps),
          ),
        ),
      );
      expect(find.byType(SquishPressable), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Done\nPay')), findsOneWidget);
      handle.dispose();
    });
  });

  group('lesson path', () {
    testWidgets('swings from side to side', (tester) async {
      for (final direction in TextDirection.values) {
        _size(tester, _phone);
        await tester.pumpWidget(
          App(
            still: true,
            direction: direction,
            child: SingleChildScrollView(
              child: SquishLessonPath(
                children: [
                  for (var i = 0; i < 9; i++)
                    SquishLessonNode(key: ValueKey(i), label: 'Level $i'),
                ],
              ),
            ),
          ),
        );
        double x(int i) => tester.getCenter(find.byKey(ValueKey(i))).dx - 195;
        final side = direction == TextDirection.ltr ? 1 : -1;
        expect(x(0), 0);
        expect(x(2) * side, -52);
        expect(x(6) * side, 52);
        expect(x(8), 0);
      }
    });

    testWidgets('says what a level is', (tester) async {
      final handle = tester.ensureSemantics();
      var pressed = 0;
      await tester.pumpWidget(
        App(
          still: true,
          child: SquishLessonPath(
            children: [
              SquishLessonNode(
                label: 'Hello',
                state: SquishLessonState.done,
                onPressed: () => pressed++,
              ),
              SquishLessonNode(
                label: 'Food',
                state: SquishLessonState.current,
                hint: 'Start',
                progress: 0.5,
                onPressed: () => pressed += 10,
              ),
              const SquishLessonNode(label: 'Family', showLabel: true),
            ],
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Hello, Done'));
      await tester.tap(find.bySemanticsLabel('Food, Up next'));
      expect(pressed, 11);
      expect(find.text('START'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Family, Locked')),
        matchesSemantics(
          label: 'Family, Locked',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });
  });

  group('leaderboard', () {
    Widget board(List<String> names) => App(
      child: SquishLeaderboard(
        zones: const [SquishLeaderboardZone(after: 2, label: 'Next league')],
        entries: [
          for (final name in names)
            SquishLeaderboardEntry(
              name: name,
              score: '10 XP',
              you: name == 'You',
              change: name == 'You' ? 2 : 0,
              avatar: SquishAvatar(name: name),
            ),
        ],
      ),
    );
    double y(WidgetTester tester, String name) =>
        tester.getCenter(find.text(name)).dy;

    testWidgets('rows glide to their new place', (tester) async {
      await tester.pumpWidget(board(['Cleo', 'Finn', 'You']));
      final last = y(tester, 'You');
      final first = y(tester, 'Cleo');
      await tester.pumpWidget(board(['You', 'Cleo', 'Finn']));
      expect(y(tester, 'You'), closeTo(last, 0.1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(y(tester, 'You'), inExclusiveRange(first, last));
      await tester.pumpAndSettle();
      expect(y(tester, 'You'), closeTo(first, 0.1));
      expect(
        y(tester, 'Next league'),
        inExclusiveRange(y(tester, 'Cleo'), last),
      );
    });

    testWidgets('a row is read as one', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(board(['Cleo', 'Finn', 'You']));
      expect(
        find.bySemanticsLabel(RegExp(r'^3\nup 2\nYou\n10 XP$')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('the podium has the first in the middle', (tester) async {
      await tester.pumpWidget(
        const App(
          child: SquishPodium(
            entries: [
              SquishLeaderboardEntry(name: 'One', score: '3'),
              SquishLeaderboardEntry(name: 'Two', score: '2'),
              SquishLeaderboardEntry(name: 'Three', score: '1'),
            ],
          ),
        ),
      );
      double x(String name) => tester.getCenter(find.text(name)).dx;
      expect(x('Two'), lessThan(x('One')));
      expect(x('One'), lessThan(x('Three')));
      expect(y(tester, 'One'), lessThan(y(tester, 'Two')));
      expect(y(tester, 'Two'), lessThan(y(tester, 'Three')));
    });
  });

  group('sortable list', () {
    testWidgets('drags a row to another place', (tester) async {
      final seen = <List<String>>[];
      await tester.pumpWidget(App(child: _list(seen: seen.add)));
      final step =
          tester.getCenter(find.text('B')).dy -
          tester.getCenter(find.text('A')).dy;
      final start = tester.getCenter(find.text('A')).dy;

      final finger = await tester.startGesture(tester.getCenter(_handle('A')));
      await tester.pump();
      await finger.moveBy(Offset(0, step * 1.6));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 1));
      // It follows the finger, and the others make room.
      expect(
        tester.getCenter(find.text('A')).dy,
        closeTo(start + step * 1.6, 3),
      );
      expect(tester.getCenter(find.text('B')).dy, closeTo(start, 0.5));
      expect(seen, isEmpty);
      await finger.up();
      await tester.pumpAndSettle();
      expect(seen.single, ['B', 'C', 'A', 'D']);
      expect(tester.getCenter(find.text('B')).dy, closeTo(start, 0.5));
      expect(
        tester.getCenter(find.text('A')).dy,
        closeTo(start + step * 2, 0.5),
      );
    });

    testWidgets('goes no further than the ends, and Escape puts it back', (
      tester,
    ) async {
      await tester.pumpWidget(App(child: _list()));
      final top = tester.getCenter(find.text('A')).dy;
      final bottom = tester.getCenter(find.text('D')).dy;
      final finger = await tester.startGesture(tester.getCenter(_handle('B')));
      await tester.pump();
      await finger.moveBy(const Offset(0, 900));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getCenter(find.text('B')).dy, closeTo(bottom + 8, 3));
      await finger.moveBy(const Offset(0, -1800));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getCenter(find.text('B')).dy, closeTo(top - 8, 3));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).changes, 0);
      expect(tester.getCenter(find.text('A')).dy, closeTo(top, 0.5));
    });

    testWidgets('takes the finger from a page that scrolls', (tester) async {
      _size(tester, const Size(400, 200));
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        App(
          child: SingleChildScrollView(
            controller: scroll,
            child: Column(children: [_list(), const SizedBox(height: 200)]),
          ),
        ),
      );
      final finger = await tester.startGesture(tester.getCenter(_handle('A')));
      await tester.pump();
      await finger.moveBy(const Offset(0, 100));
      await tester.pump(const Duration(milliseconds: 16));
      expect(scroll.offset, 0);
      // Until it is near the edge.
      await finger.moveTo(const Offset(80, 195));
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(scroll.offset, greaterThan(20));
      await finger.up();
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value.last, 'A');

      // Anywhere else on a row scrolls as usual.
      scroll.jumpTo(0);
      await tester.pump();
      await tester.dragFrom(const Offset(250, 150), const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(40));
      expect(_state<List<String>>(tester).changes, 1);
    });

    testWidgets('works with keys and a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(App(child: _list()));
      List<String> value() => _state<List<String>>(tester).value;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(value(), ['A', 'B', 'C', 'D']);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(value(), ['B', 'C', 'A', 'D']);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(value(), ['A', 'B', 'C', 'D']);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(value(), ['B', 'C', 'D', 'A']);
      expect(tester.getSemantics(_handle('A')).value, '4 / 4');
      handle.dispose();
    });

    testWidgets('does nothing without onChanged', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        App(
          child: SquishSortableList(
            value: const ['A', 'B'],
            label: (item) => item,
            onChanged: null,
          ),
        ),
      );
      await tester.drag(_handle('A'), const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('A')).dy,
        lessThan(tester.getCenter(find.text('B')).dy),
      );
      handle.dispose();
    });
  });

  group('time picker', () {
    for (final size in [_phone, const Size(1000, 800)]) {
      testWidgets('takes a tap and a spin on ${size.width}', (tester) async {
        _size(tester, size);
        await tester.pumpWidget(App(child: _picker(const SquishTime(7, 30))));
        expect(find.text('7:30 AM'), findsOneWidget);
        await _open(tester);

        await tester.tap(find.text('8'));
        await tester.pumpAndSettle();
        expect(_time(tester), const SquishTime(8, 30));
        await tester.tap(find.text('PM'));
        await tester.pumpAndSettle();
        expect(_time(tester), const SquishTime(20, 30));

        final row = size == _phone ? 56.0 : 48.0;
        await tester.timedDrag(
          find.text('30'),
          Offset(0, -row * 3),
          const Duration(seconds: 1),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(_time(tester), const SquishTime(20, 45));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('8:45 PM'), findsOneWidget);
        expect(find.text('Done'), findsNothing);
      });
    }

    testWidgets('takes the time that is already there', (tester) async {
      _size(tester, _phone);
      await tester.pumpWidget(App(child: _picker(null)));
      expect(find.text('Pick a time'), findsOneWidget);
      await _open(tester);
      expect(_time(tester), isNull);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(9));
    });

    testWidgets('keeps a time between two steps', (tester) async {
      _size(tester, _phone);
      await tester.pumpWidget(
        App(
          theme: SquishThemeData.fromSeed(words: SquishWords.indonesian),
          child: _picker(const SquishTime(21, 7), step: 15),
        ),
      );
      expect(find.text('21.07'), findsOneWidget);
      await _open(tester);
      expect(find.text('07'), findsWidgets);
      expect(find.text('15'), findsWidgets);
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(21, 7));
    });

    testWidgets('works with keys', (tester) async {
      _size(tester, const Size(1000, 800));
      await tester.pumpWidget(
        App(child: _picker(const SquishTime(7, 30), hour24: true)),
      );
      await _open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(9, 30));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(14, 30));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(14, 55));
    });

    testWidgets('comes to rest after a mouse wheel', (tester) async {
      _size(tester, const Size(1000, 800));
      await tester.pumpWidget(
        App(child: _picker(const SquishTime(7, 30), hour24: true)),
      );
      await _open(tester);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      final at = tester.getCenter(find.text('30'));
      await tester.sendEventToBinding(mouse.hover(at));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 60)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(_time(tester), const SquishTime(7, 35));
      expect(tester.getCenter(find.text('35')).dy, closeTo(at.dy, 1));
    });

    testWidgets('works with a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      _size(tester, _phone);
      await tester.pumpWidget(App(child: _picker(const SquishTime(7, 30))));
      await _open(tester);
      final node = tester.getSemantics(find.bySemanticsLabel('Minute'));
      expect(node.value, '30');
      expect(node.increasedValue, '35');
      expect(node.decreasedValue, '25');
      handle.dispose();
    });

    test('times compare and print', () {
      expect(const SquishTime(9, 5).toString(), '09:05');
      expect(const SquishTime(9).compareTo(const SquishTime(8, 59)), 1);
      expect(SquishTime.of(DateTime(2026, 1, 2, 23, 1)).toString(), '23:01');
      const words = SquishWords();
      expect(words.time(0, 0), '12:00 AM');
      expect(words.time(12, 5), '12:05 PM');
    });
  });

  group('tour', () {
    late bool? finished;
    final one = GlobalKey();
    final two = GlobalKey();

    Widget page({bool still = false}) => App(
      still: still,
      child: Builder(
        builder: (context) => SingleChildScrollView(
          child: Column(
            children: [
              SquishButton(
                onPressed: () async => finished = await showSquishTour(
                  context,
                  steps: [
                    const SquishTourStep(title: 'Hello'),
                    SquishTourStep(target: one, title: 'First', radius: 0),
                    SquishTourStep(target: two, title: 'Far away'),
                  ],
                ),
                child: const Text('Start'),
              ),
              SizedBox(key: one, width: 100, height: 40),
              const SizedBox(height: 1500),
              SizedBox(key: two, width: 100, height: 40),
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );

    Future<void> start(WidgetTester tester) async {
      _size(tester, _phone);
      finished = null;
      await tester.pumpWidget(page());
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
    }

    testWidgets('goes through all steps and back', (tester) async {
      await start(tester);
      expect(find.text('Back'), findsNothing);
      expect(
        tester.getCenter(find.text('Next')).dy,
        inInclusiveRange(422, 520),
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('First')).dy,
        greaterThan(tester.getBottomLeft(find.byKey(one)).dy + 8),
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      // It scrolled there.
      expect(tester.getCenter(find.byKey(two)).dy, closeTo(422, 2));
      expect(find.text('Next'), findsNothing);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(finished, isTrue);
      expect(find.text('Far away'), findsNothing);
    });

    testWidgets('ends with Escape and the cross, not with a stray tap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await start(tester);
      await tester.tapAt(const Offset(10, 800));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      // Enter still goes on after that.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(finished, isFalse);

      await start(tester);
      await tester.tap(find.bySemanticsLabel('Skip the tour'));
      await tester.pumpAndSettle();
      expect(finished, isFalse);
      handle.dispose();
    });
  });

  group('audio player', () {
    const length = Duration(minutes: 2);

    testWidgets('asks to play, pause and jump', (tester) async {
      final handle = tester.ensureSemantics();
      final asked = <Object>[];
      Widget player({bool playing = false, int at = 60}) => App(
        child: SizedBox(
          width: 340,
          child: SquishAudioPlayer(
            title: 'Song',
            playing: playing,
            position: Duration(seconds: at),
            duration: length,
            onPlayingChanged: asked.add,
            onSeek: asked.add,
            speed: 2,
            onSpeedChanged: asked.add,
            onRepeatChanged: asked.add,
          ),
        ),
      );
      Future<void> tap(String label) async {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pump(const Duration(milliseconds: 400));
      }

      await tester.pumpWidget(player());
      expect(find.text('1:00'), findsOneWidget);
      expect(find.text('2:00'), findsOneWidget);
      await tap('Play');
      await tap('Back 10 seconds');
      await tap('Forward 10 seconds');
      await tap('Speed, 2×');
      await tap('Repeat');
      expect(asked, [
        true,
        const Duration(seconds: 50),
        const Duration(seconds: 70),
        1.0,
        true,
      ]);
      asked.clear();
      await tester.pumpWidget(player(playing: true, at: 118));
      await tap('Pause');
      await tap('Forward 10 seconds');
      expect(asked, [false, length]);
      handle.dispose();
    });

    testWidgets('jumps once, when you let go', (tester) async {
      final asked = <Duration>[];
      Widget player(int at) => App(
        child: SizedBox(
          width: 340,
          child: SquishAudioPlayer.small(
            title: 'Song',
            playing: true,
            position: Duration(seconds: at),
            duration: length,
            onPlayingChanged: (_) {},
            onSeek: asked.add,
          ),
        ),
      );
      await tester.pumpWidget(player(0));
      final slider = tester.getRect(find.byType(SquishSlider));
      final finger = await tester.startGesture(
        slider.centerLeft + const Offset(16, 0),
      );
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await finger.moveBy(Offset(slider.width / 10, 0));
        await tester.pump();
      }
      // Still playing, but the slider stays below the finger.
      await tester.pumpWidget(player(1));
      expect(find.text('0:01'), findsNothing);
      expect(asked, isEmpty);
      await finger.up();
      await tester.pump();
      expect(asked, hasLength(1));
      expect(asked.single.inSeconds, inInclusiveRange(55, 75));
      await tester.pumpWidget(player(90));
      expect(find.text('1:30'), findsOneWidget);
    });

    testWidgets('waits for the sound, and says what went wrong', (
      tester,
    ) async {
      _size(tester, const Size(320, 640));
      Widget player({String? error, bool loading = false}) => App(
        child: SquishAudioPlayer(
          title: 'A song with a name that is much too long for this',
          description: 'Someone',
          playing: loading,
          loading: loading,
          position: Duration.zero,
          duration: null,
          error: error,
          onPlayingChanged: (_) {},
          onSeek: (_) {},
          onSpeedChanged: (_) {},
          onRepeatChanged: (_) {},
        ),
      );
      await tester.pumpWidget(player(loading: true));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.hasRunningAnimations, isTrue);
      expect(
        tester.widget<SquishSlider>(find.byType(SquishSlider)).onChanged,
        isNull,
      );
      await tester.pumpWidget(player(error: 'This could not be played.'));
      await tester.pumpAndSettle();
      expect(find.text('This could not be played.'), findsOneWidget);
    });
  });
}

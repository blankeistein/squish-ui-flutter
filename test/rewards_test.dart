// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';
import 'package:squish_ui/src/svg.dart';

import 'app.dart';

/// One white pixel.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sA'
  'AAAASUVORK5CYII=',
);

final _plus = find.bySemanticsLabel('Increase');
final _minus = find.bySemanticsLabel('Decrease');

KeepsState<T> _state<T>(WidgetTester tester) =>
    tester.state<KeepsState<T>>(find.byType(Keeps<T>));

String _typed(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller.text;

Widget _amount({
  int start = 5,
  int? min = 1,
  int? max = 9,
  String Function(int)? format,
}) => Keeps(
  start,
  (value, onChanged) => SquishNumberField(
    label: 'Cookies',
    value: value,
    min: min,
    max: max,
    format: format,
    onChanged: onChanged,
  ),
);

/// Where a part of a star is, on a rating of five.
Offset _star(WidgetTester tester, double at) {
  final box = tester.getRect(find.byType(FittedBox));
  return Offset(box.left + box.width * at / 5, box.center.dy);
}

Widget _rating({double start = 2, double step = 1, FocusNode? focus}) => Keeps(
  start,
  (value, onChanged) => SquishRating(
    label: 'Pie',
    value: value,
    step: step,
    focusNode: focus,
    onChanged: onChanged,
  ),
);

Widget _chest({
  SquishRewardLook look = SquishRewardLook.chest,
  bool celebrate = true,
}) => Keeps(
  false,
  (open, onChanged) => SquishRewardChest(
    look: look,
    open: open,
    celebrate: celebrate,
    onOpen: () => onChanged(true),
    child: const Column(
      children: [SquishRewardIcon(Text('*')), Text('+50 gems')],
    ),
  ),
);

/// Whether there is confetti on the screen.
bool _party(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .any((paint) => '${paint.painter.runtimeType}' == '_ConfettiPainter');

void main() {
  group('a number field', () {
    testWidgets('goes up and down, and stops at the ends', (tester) async {
      await tester.pumpWidget(App(child: _amount(start: 8)));
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(_typed(tester), '9');
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, 9);
      expect(_state<int>(tester).changes, 1);
      await tester.tap(_minus);
      await tester.tap(_minus);
      await tester.pumpAndSettle();
      expect(_typed(tester), '7');
    });

    testWidgets('runs while a key is held, and not once more after', (
      tester,
    ) async {
      await tester.pumpWidget(App(child: _amount(start: 1, max: 99)));
      final finger = await tester.startGesture(tester.getCenter(_plus));
      await tester.pump(const Duration(milliseconds: 390));
      expect(_state<int>(tester).value, 1);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      final reached = _state<int>(tester).value;
      expect(reached, greaterThan(8));
      await finger.up();
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, reached);
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, reached + 1);
    });

    testWidgets('stops running at the end, and when it becomes a scroll', (
      tester,
    ) async {
      await tester.pumpWidget(App(child: _amount(start: 7)));
      final finger = await tester.startGesture(tester.getCenter(_plus));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 70));
      }
      expect(_state<int>(tester).value, 9);
      await finger.up();
      await tester.pumpAndSettle();

      final other = await tester.startGesture(tester.getCenter(_minus));
      await other.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(seconds: 1));
      expect(_state<int>(tester).value, 9);
      await other.up();
      await tester.pumpAndSettle();
    });

    testWidgets('takes what you type, within its limits', (tester) async {
      await tester.pumpWidget(App(child: _amount(min: 10, max: 40, start: 10)));
      await tester.enterText(find.byType(EditableText), '2');
      // Too low, but there may be more to come.
      expect(_state<int>(tester).value, 10);
      expect(_typed(tester), '2');
      await tester.enterText(find.byType(EditableText), '25');
      await tester.pump();
      expect(_state<int>(tester).value, 25);
      await tester.enterText(find.byType(EditableText), '900');
      expect(_state<int>(tester).value, 25);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, 40);
      expect(_typed(tester), '40');

      await tester.enterText(find.byType(EditableText), '');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(_typed(tester), '40');
    });

    testWidgets('counts on from what you typed', (tester) async {
      await tester.pumpWidget(App(child: _amount(max: 99)));
      await tester.enterText(find.byType(EditableText), '41');
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, 42);
      expect(_typed(tester), '42');
    });

    testWidgets('adds decimals without a rest, and reads a comma', (
      tester,
    ) async {
      await tester.pumpWidget(
        App(
          child: Keeps(
            0.1,
            (value, onChanged) => SquishNumberField(
              semanticLabel: 'Flour',
              value: value,
              // A whole number has to be fine here.
              min: 0,
              step: 0.1,
              onChanged: onChanged,
            ),
          ),
        ),
      );
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 0.3);
      expect(_typed(tester), '0.3');
      await tester.enterText(find.byType(EditableText), '1,5');
      expect(_state<double>(tester).value, 1.5);
      await tester.enterText(find.byType(EditableText), '-3');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 0);
      expect(_typed(tester), '0');
    });

    testWidgets('writes the number your way, until you type', (tester) async {
      await tester.pumpWidget(
        App(child: _amount(format: (value) => '$value cookies')),
      );
      expect(_typed(tester), '5 cookies');
      await tester.showKeyboard(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(_typed(tester), '5');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(_typed(tester), '6');
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(_typed(tester), '6 cookies');
    });

    testWidgets('is as high as its keys in every size', (tester) async {
      for (final (size, height) in [
        (SquishButtonSize.small, 36.0),
        (SquishButtonSize.medium, 48.0),
        (SquishButtonSize.large, 56.0),
      ]) {
        await tester.pumpWidget(
          App(
            child: SquishNumberField(
              value: 3,
              size: size,
              onChanged: (_) {},
              semanticLabel: 'Cookies',
            ),
          ),
        );
        expect(tester.getSize(find.byType(SquishInput)).height, height);
      }
    });

    testWidgets('can be disabled', (tester) async {
      await tester.pumpWidget(
        const App(
          child: SquishNumberField(
            value: 3,
            onChanged: null,
            semanticLabel: 'Cookies',
          ),
        ),
      );
      await tester.tap(_plus, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_typed(tester), '3');
    });
  });

  group('a rating', () {
    testWidgets('takes the star that you tap', (tester) async {
      await tester.pumpWidget(App(child: _rating()));
      await tester.tapAt(_star(tester, 3.5));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 4);
      await tester.tapAt(_star(tester, 0.1));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 1);
    });

    testWidgets('follows a finger, also to none', (tester) async {
      await tester.pumpWidget(App(child: _rating()));
      final finger = await tester.startGesture(_star(tester, 1.5));
      await finger.moveTo(_star(tester, 2.5));
      await finger.moveTo(_star(tester, 4.5));
      await tester.pump();
      expect(_state<double>(tester).value, 5);
      await finger.moveTo(_star(tester, -0.3));
      await tester.pump();
      expect(_state<double>(tester).value, 0);
      await finger.up();
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 0);
    });

    testWidgets('leaves a scroll alone', (tester) async {
      await tester.pumpWidget(
        App(
          child: ListView(
            children: [
              const SizedBox(height: 300),
              _rating(),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      );
      await tester.dragFrom(_star(tester, 4.5), const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 2);
    });

    testWidgets('knows halves, and right to left', (tester) async {
      await tester.pumpWidget(App(child: _rating(step: 0.5)));
      await tester.tapAt(_star(tester, 2.3));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 2.5);

      await tester.pumpWidget(
        App(direction: TextDirection.rtl, child: _rating(step: 0.5)),
      );
      await tester.tapAt(_star(tester, 0.7));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 4.5);
    });

    testWidgets('works with a keyboard', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(App(child: _rating(focus: focus)));
      focus.requestFocus();
      await tester.pump();
      Future<double> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        return _state<double>(tester).value;
      }

      expect(await press(LogicalKeyboardKey.arrowRight), 3);
      expect(await press(LogicalKeyboardKey.arrowDown), 2);
      expect(await press(LogicalKeyboardKey.end), 5);
      expect(await press(LogicalKeyboardKey.arrowUp), 5);
      expect(await press(LogicalKeyboardKey.home), 0);
    });

    testWidgets('is one slider for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(App(child: _rating()));
      final node = tester.getSemantics(find.byType(SquishRating));
      expect(
        node,
        matchesSemantics(
          label: 'Pie',
          value: '2 of 5',
          increasedValue: '3 of 5',
          decreasedValue: '1 of 5',
          isSlider: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      tester.semantics.increase(find.semantics.byLabel('Pie'));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 3);
      handle.dispose();
    });

    testWidgets('can only show a value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        App(
          theme: SquishThemeData.fromSeed(words: SquishWords.indonesian),
          child: const SquishRating.readOnly(
            value: 4.3,
            semanticLabel: 'Average',
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(SquishRating)),
        matchesSemantics(label: 'Average', value: '4.3 dari 5', isImage: true),
      );
      expect(tester.getSize(find.byType(FittedBox)), const Size(140, 28));
      handle.dispose();
    });

    testWidgets('shrinks when there is no room', (tester) async {
      await tester.pumpWidget(
        App(child: SizedBox(width: 120, child: _rating())),
      );
      expect(tester.getSize(find.byType(FittedBox)).width, 120);
      await tester.tapAt(_star(tester, 4.5));
      await tester.pumpAndSettle();
      expect(_state<double>(tester).value, 5);
    });
  });

  group('a streak', () {
    const week = [
      SquishStreakDay(
        label: 'M',
        semanticLabel: 'Monday, done',
        state: SquishStreakState.done,
      ),
      SquishStreakDay(
        label: 'T',
        semanticLabel: 'Tuesday, frozen',
        state: SquishStreakState.frozen,
      ),
      SquishStreakDay(
        label: 'W',
        semanticLabel: 'Wednesday, missed',
        state: SquishStreakState.missed,
      ),
      SquishStreakDay(label: 'T', semanticLabel: 'Thursday', today: true),
      SquishStreakDay(label: 'F', semanticLabel: 'Friday'),
      SquishStreakDay(label: 'S', semanticLabel: 'Saturday'),
      SquishStreakDay(label: 'S', semanticLabel: 'Sunday'),
    ];

    testWidgets('says its number and each day', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SquishStreak(days: 12, label: 'day streak', week: week),
        ),
      );
      expect(find.bySemanticsLabel('12\nday streak'), findsOneWidget);
      for (final day in week) {
        expect(find.bySemanticsLabel(day.semanticLabel), findsOneWidget);
      }
      handle.dispose();
    });

    testWidgets('fits a small phone with large text', (tester) async {
      await tester.pumpWidget(
        const App(
          textScale: 2,
          child: SizedBox(
            width: 288,
            child: SquishStreak(days: 1204, label: 'day streak', week: week),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('burns only when it is lit and things may move', (
      tester,
    ) async {
      await tester.pumpWidget(const App(child: SquishFlame()));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(const App(child: SquishFlame(lit: false)));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const App(still: true, child: SquishFlame()));
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('a reward chest', () {
    testWidgets('opens once, with confetti that goes away', (tester) async {
      for (final look in SquishRewardLook.values) {
        await tester.pumpWidget(
          App(
            key: ValueKey(look),
            child: _chest(look: look),
          ),
        );
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('+50 gems').hitTestable(), findsNothing);

        final chest = find.bySemanticsLabel('Open your reward');
        await tester.tap(chest);
        await tester.pump();
        expect(_party(tester), isTrue);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('+50 gems').hitTestable(), findsOneWidget);

        await tester.pumpAndSettle();
        expect(_party(tester), isFalse);
        expect(_state<bool>(tester).changes, 1);
      }
    });

    testWidgets('tells a screen reader what is inside only when it is open', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(App(child: _chest(celebrate: false)));
      expect(find.semantics.byLabel(RegExp('50 gems')), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Open your reward')),
        matchesSemantics(
          label: 'Open your reward',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Open your reward'));
      await tester.pumpAndSettle();
      expect(_party(tester), isFalse);
      expect(find.semantics.byLabel(RegExp('50 gems')), findsOne);
      expect(find.semantics.byLabel('Open your reward'), findsNothing);
      handle.dispose();
    });

    testWidgets('stands still when it is locked', (tester) async {
      await tester.pumpWidget(
        const App(child: SquishRewardChest(open: false, onOpen: null)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ColorFiltered), findsOneWidget);
      await tester.tap(find.byType(SquishRewardChest), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_party(tester), isFalse);
    });

    testWidgets('opens at once when nothing may move', (tester) async {
      await tester.pumpWidget(
        App(still: true, child: _chest(celebrate: false)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Open your reward'));
      await tester.pump();
      expect(find.text('+50 gems').hitTestable(), findsOneWidget);
    });
  });

  group('confetti', () {
    Widget button({VoidCallback? onTap}) => Builder(
      builder: (context) => SquishButton(
        onPressed: () {
          onTap?.call();
          showSquishConfetti(context);
        },
        child: const Text('Party'),
      ),
    );

    testWidgets('never gets in the way of a touch', (tester) async {
      var taps = 0;
      await tester.pumpWidget(App(child: button(onTap: () => taps++)));
      await tester.tap(find.text('Party'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_party(tester), isTrue);
      await tester.tap(find.text('Party'));
      expect(taps, 2);
      await tester.pumpAndSettle();
      expect(_party(tester), isFalse);
    });

    testWidgets('fades away when nothing may move', (tester) async {
      await tester.pumpWidget(App(still: true, child: button()));
      await tester.tap(find.text('Party'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_party(tester), isTrue);
      await tester.pumpAndSettle();
      expect(_party(tester), isFalse);
    });

    testWidgets('goes when its screen goes', (tester) async {
      await tester.pumpWidget(App(child: button()));
      await tester.tap(find.text('Party'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  group('files', () {
    testWidgets('are picked with a key, which can be disabled', (tester) async {
      var picks = 0;
      Widget key({bool enabled = true}) => App(
        child: SquishFileUpload(
          title: 'Add your recipes',
          description: 'Photos or PDFs',
          onPressed: enabled ? () => picks++ : null,
        ),
      );
      await tester.pumpWidget(key());
      await tester.tap(find.text('Add your recipes'));
      await tester.pumpAndSettle();
      expect(picks, 1);
      await tester.pumpWidget(key(enabled: false));
      await tester.tap(find.text('Add your recipes'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(picks, 1);
    });

    testWidgets('show an error instead of the description', (tester) async {
      await tester.pumpWidget(
        App(
          child: SquishFileUpload(
            title: 'Add your recipes',
            description: 'Photos or PDFs',
            error: 'No more than three',
            over: true,
            onPressed: () {},
          ),
        ),
      );
      expect(find.text('Photos or PDFs'), findsNothing);
      expect(find.text('No more than three'), findsOneWidget);
    });

    testWidgets('show their size, their upload or what went wrong', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var removed = 0;
      Widget file({double? progress, String? error}) => App(
        textScale: 1.6,
        child: SizedBox(
          width: 288,
          child: SquishFileItem(
            name: 'a-very-long-name-of-a-pie-crust.jpg',
            bytes: 1240000,
            image: MemoryImage(_pixel),
            progress: progress,
            error: error,
            onRemove: () => removed++,
          ),
        ),
      );
      await tester.pumpWidget(file());
      expect(find.text('1.2 MB'), findsOneWidget);
      await tester.pumpWidget(file(progress: 0.4));
      expect(find.byType(SquishProgress), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^a-very')), findsOneWidget);
      await tester.pumpWidget(file(progress: 1));
      expect(find.text('1.2 MB'), findsOneWidget);
      await tester.pumpWidget(file(progress: 0.4, error: 'No connection'));
      expect(find.byType(SquishProgress), findsNothing);
      expect(find.text('No connection'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('^Remove a-very')));
      await tester.pumpAndSettle();
      expect(removed, 1);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    test('have a readable size', () {
      expect(SquishFileItem.size(0), '0 B');
      expect(SquishFileItem.size(999), '999 B');
      expect(SquishFileItem.size(1000), '1 KB');
      expect(SquishFileItem.size(48000), '48 KB');
      expect(SquishFileItem.size(5000000), '5.0 MB');
      expect(SquishFileItem.size(3 * 1000 * 1000 * 1000), '3.0 GB');
    });
  });

  test('paths of an SVG', () {
    expect(
      svgPath('M2 3h10v5l-4-2z').getBounds(),
      const Rect.fromLTRB(2, 3, 12, 8),
    );
    expect(
      svgPath('M10 0a5 5 0 0 1 0 10a5 5 0 0 1 0-10z').getBounds(),
      within<Rect>(distance: 0.01, from: const Rect.fromLTRB(5, 0, 15, 10)),
    );
    expect(() => svgPath('M0 0q1 1 2 2'), throwsFormatException);
  });
}

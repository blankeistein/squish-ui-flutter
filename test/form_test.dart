// Flutter 3.32, the oldest version we support, does not have the replacement of
// containsSemantics yet.
// ignore_for_file: deprecated_member_use

import 'package:flutter/semantics.dart' show SemanticsValidationResult;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

const options = [
  SquishOption(value: 1, label: 'One'),
  SquishOption(value: 2, label: 'Two', enabled: false),
  SquishOption(value: 3, label: 'Three', description: 'The third'),
];

void main() {
  T value<T>(WidgetTester tester) =>
      tester.state<KeepsState<T>>(find.byType(Keeps<T>)).value;
  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  group('input', () {
    testWidgets('takes text and shows the placeholder only when empty', (
      tester,
    ) async {
      final changes = <String>[];
      String? sent;
      await tester.pumpWidget(
        App(
          child: SquishInput(
            label: 'Name',
            placeholder: 'Your name',
            onChanged: changes.add,
            onSubmitted: (text) => sent = text,
          ),
        ),
      );
      expect(find.text('Your name'), findsOneWidget);
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(find.byType(EditableText), 'Sari');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Your name'), findsNothing);
      expect(changes, ['Sari']);
      expect(sent, 'Sari');
    });

    testWidgets('is 48 high, and grows with its lines', (tester) async {
      Widget app(int? lines) => App(
        child: SquishInput(
          key: ValueKey(lines),
          maxLines: lines,
          leading: const SizedBox.square(dimension: 20),
        ),
      );
      await tester.pumpWidget(app(1));
      expect(tester.getSize(find.byType(SquishInput)).height, 48);
      await tester.pumpWidget(app(null));
      await tester.enterText(find.byType(EditableText), 'a\nb\nc');
      await tester.pump();
      expect(tester.getSize(find.byType(SquishInput)).height, 24 * 3 + 24);
    });

    testWidgets('keeps its own text when the parent rebuilds', (tester) async {
      Widget app(String? error) => App(child: SquishInput(error: error));
      await tester.pumpWidget(app(null));
      await tester.enterText(find.byType(EditableText), 'hello');
      await tester.pumpWidget(app('Too short'));
      await tester.pump();
      expect(find.text('hello'), findsOneWidget);
      expect(find.text('Too short'), findsOneWidget);
    });

    testWidgets('can be disabled', (tester) async {
      await tester.pumpWidget(
        const App(child: SquishInput(label: 'Name', enabled: false)),
      );
      await tester.tap(find.byType(EditableText), warnIfMissed: false);
      await tester.tap(find.text('Name'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('selects a word and copies it from the menu', (tester) async {
      Object? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied = call.arguments;
          if (call.method == 'Clipboard.hasStrings') return {'value': true};
          return null;
        },
      );
      final controller = TextEditingController(text: 'hello world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(App(child: SquishInput(controller: controller)));
      final start = tester.getTopLeft(find.byType(EditableText));
      await tester.longPressAt(start + const Offset(20, 12));
      await tester.pumpAndSettle();
      expect(controller.selection.textInside(controller.text), 'hello');
      expect(find.text('Paste'), findsOneWidget);
      final ring = SquishColors.fromSeed(squishMango).ring;
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == ring,
        ),
        findsNWidgets(2),
        reason: 'one handle at each end of the word',
      );
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, {'text': 'hello'});
      expect(find.text('Copy'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('tells a screen reader what it is', (tester) async {
      final handle = tester.ensureSemantics();
      Widget app(String? error) => App(
        child: SquishInput(
          label: 'Email',
          placeholder: 'you@example.com',
          error: error,
        ),
      );
      await tester.pumpWidget(app(null));
      final node = tester.getSemantics(find.bySemanticsLabel('Email'));
      expect(
        node,
        containsSemantics(
          label: 'Email',
          hint: 'you@example.com',
          isTextField: true,
          hasTapAction: true,
        ),
      );
      await tester.pumpWidget(app('That is not an email address.'));
      expect(
        node.getSemanticsData().validationResult,
        SemanticsValidationResult.invalid,
      );
      expect(
        tester.getSemantics(find.text('That is not an email address.')),
        containsSemantics(isLiveRegion: true),
      );
      handle.dispose();
    });
  });

  group('checkbox', () {
    testWidgets('toggles by its box and its label', (tester) async {
      await tester.pumpWidget(
        App(
          child: Keeps<bool?>(
            null,
            (value, set) =>
                SquishCheckbox(value: value, onChanged: set, label: 'Terms'),
          ),
        ),
      );
      final box = tester.getTopLeft(find.byType(SquishCheckbox));
      await tester.tap(find.text('Terms'));
      await tester.pumpAndSettle();
      expect(value<bool?>(tester), true);
      await tester.tapAt(box + const Offset(10, 15));
      await tester.pumpAndSettle();
      expect(value<bool?>(tester), false);
    });

    testWidgets('says its state, and is easy to hit', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        App(
          child: SquishCheckbox(
            value: null,
            onChanged: (_) {},
            semanticLabel: 'All',
          ),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('All')),
        containsSemantics(
          hasCheckedState: true,
          isCheckStateMixed: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    }, variant: TargetPlatformVariant.mobile());
  });

  group('switch', () {
    for (final direction in TextDirection.values) {
      testWidgets('can be tapped and slid, $direction', (tester) async {
        await tester.pumpWidget(
          App(
            direction: direction,
            child: Keeps(
              false,
              (value, set) => SquishSwitch(value: value, onChanged: set),
            ),
          ),
        );
        final ltr = direction == TextDirection.ltr;
        final thing = find.byType(SquishSwitch);
        await tester.tap(thing);
        await tester.pumpAndSettle();
        expect(value<bool>(tester), true);
        await tester.drag(thing, Offset(ltr ? 40 : -40, 0));
        await tester.pumpAndSettle();
        expect(value<bool>(tester), true);
        await tester.drag(thing, Offset(ltr ? -40 : 40, 0));
        await tester.pumpAndSettle();
        expect(value<bool>(tester), false);
      });
    }

    testWidgets('says its state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SquishSwitch(value: true, onChanged: null, label: 'Sound'),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Sound')),
        containsSemantics(
          hasToggledState: true,
          isToggled: true,
          isEnabled: false,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });
  });

  group('radio cards', () {
    testWidgets('choose one, by tap and with the arrow keys', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        App(
          child: Keeps<int?>(
            null,
            (value, set) => SquishRadioCards(
              label: 'Plan',
              value: value,
              onChanged: set,
              options: options,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(value<int?>(tester), null);
      await tester.tap(find.text('The third'));
      await tester.pumpAndSettle();
      expect(value<int?>(tester), 3);
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^Three'))),
        containsSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );

      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(value<int?>(tester), 1);
      // Skips the one that is disabled.
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(value<int?>(tester), 3);
      handle.dispose();
    });

    testWidgets('the chosen card stays halfway down', (tester) async {
      await tester.pumpWidget(
        App(
          child: Keeps(
            1,
            (value, set) => SquishRadioCards(
              value: value,
              onChanged: set,
              options: options,
            ),
          ),
        ),
      );
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final (one, three) = (top('One'), top('Three'));
      await tester.tap(find.text('Three'));
      await tester.pumpAndSettle();
      expect(top('One'), moreOrLessEquals(one - 2.5));
      expect(top('Three'), moreOrLessEquals(three + 2.5));
    });
  });

  group('slider', () {
    Widget slider({
      TextDirection direction = TextDirection.ltr,
      ValueChanged<double>? onEnd,
      double? step,
    }) => App(
      direction: direction,
      child: SizedBox(
        width: 332,
        child: Keeps(
          0.5,
          (value, set) => SquishSlider(
            value: value,
            onChanged: set,
            onChangeEnd: onEnd,
            step: step,
            semanticLabel: 'Volume',
          ),
        ),
      ),
    );

    for (final direction in TextDirection.values) {
      testWidgets('follows the finger without a jump, $direction', (
        tester,
      ) async {
        final ends = <double>[];
        await tester.pumpWidget(slider(direction: direction, onEnd: ends.add));
        final sign = direction == TextDirection.ltr ? 1 : -1;
        final middle = tester.getCenter(find.byType(SquishSlider));
        // Not quite the middle of the thumb.
        final finger = await tester.startGesture(middle + const Offset(8, 0));
        await tester.pump();
        expect(value<double>(tester), 0.5);
        await finger.moveBy(Offset(sign * 3, 0));
        await tester.pump();
        expect(value<double>(tester), moreOrLessEquals(0.51));
        await finger.moveBy(Offset(sign * 27, 40));
        await tester.pump();
        expect(value<double>(tester), moreOrLessEquals(0.6));
        expect(ends, isEmpty);
        await finger.moveBy(Offset(sign * 900, 0));
        await finger.up();
        await tester.pumpAndSettle();
        expect(ends, [1.0]);
      });
    }

    testWidgets('goes to where you tap', (tester) async {
      await tester.pumpWidget(slider(step: 0.1));
      final left = tester.getTopLeft(find.byType(SquishSlider));
      await tester.tapAt(left + const Offset(16 + 95, 24));
      await tester.pumpAndSettle();
      expect(value<double>(tester), 0.3);
    });

    testWidgets('lets you scroll past it, unless you hold the thumb', (
      tester,
    ) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        App(
          child: SizedBox(
            width: 332,
            child: ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 300),
                Keeps(
                  0.5,
                  (value, set) => SquishSlider(value: value, onChanged: set),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      final middle = tester.getCenter(find.byType(SquishSlider));
      await tester.dragFrom(middle, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      await tester.dragFrom(
        middle - const Offset(100, 0),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(50));
      expect(value<double>(tester), 0.5);
    });

    testWidgets('works with keys and a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(slider(step: 0.1));
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(value<double>(tester), 0.6);
      await press(tester, LogicalKeyboardKey.home);
      expect(value<double>(tester), 0);
      tester.semantics.increase(find.semantics.byLabel('Volume'));
      await tester.pumpAndSettle();
      expect(value<double>(tester), 0.1);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Volume')),
        containsSemantics(
          isSlider: true,
          value: '10%',
          increasedValue: '20%',
          decreasedValue: '0%',
        ),
      );
      handle.dispose();
    });
  });

  group('tabs', () {
    testWidgets(
      'start at the chosen one, also in a list that keeps its place',
      (tester) async {
        Widget page(int chosen) => App(
          child: SizedBox(
            width: 300,
            height: 400,
            child: ListView(
              key: PageStorageKey(chosen),
              children: [
                const SizedBox(height: 900),
                SquishTabs(
                  value: chosen,
                  onChanged: (_) {},
                  options: [
                    for (var i = 0; i < 9; i++)
                      SquishOption(value: i, label: 'Tab number $i'),
                  ],
                ),
              ],
            ),
          ),
        );
        for (final chosen in [0, 6]) {
          await tester.pumpWidget(page(chosen));
          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pumpAndSettle();
          final tabs = tester.getRect(find.byType(SquishTabs<int>));
          final tab = tester.getRect(find.text('Tab number $chosen'));
          expect(tab.left, greaterThan(tabs.left));
          expect(tab.right, lessThan(tabs.right));
        }
      },
    );

    for (final variant in SquishTabsVariant.values) {
      testWidgets('switch by tap and with the arrow keys, $variant', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          App(
            child: Keeps(
              1,
              (value, set) => SquishTabs(
                value: value,
                onChanged: set,
                options: options,
                variant: variant,
              ),
            ),
          ),
        );
        await tester.tap(find.text('Three'));
        await tester.pumpAndSettle();
        expect(value<int>(tester), 3);
        await press(tester, LogicalKeyboardKey.tab);
        await press(tester, LogicalKeyboardKey.arrowLeft);
        expect(value<int>(tester), 1);
        expect(
          tester.getSemantics(find.bySemanticsLabel('One')),
          containsSemantics(isSelected: true, isFocused: true),
        );
        handle.dispose();
      });
    }

    testWidgets('scroll to the chosen tab when they do not fit', (
      tester,
    ) async {
      await tester.pumpWidget(
        App(
          child: SizedBox(
            width: 200,
            child: Keeps(
              0,
              (value, set) => SquishTabs(
                value: value,
                onChanged: set,
                options: [
                  for (var i = 0; i < 9; i++)
                    SquishOption(value: i, label: 'Tab $i'),
                ],
              ),
            ),
          ),
        ),
      );
      final before = tester.getCenter(find.text('Tab 1')).dx;
      await tester.tap(find.text('Tab 1'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Tab 1')).dx, lessThan(before));
      expect(tester.getSize(find.byType(SquishTabs<int>)).width, 200);
    });

    testWidgets('share the width when they expand', (tester) async {
      await tester.pumpWidget(
        App(
          child: SquishTabs(
            value: 1,
            onChanged: (_) {},
            options: options,
            expand: true,
          ),
        ),
      );
      expect(tester.getSize(find.byType(SquishTabs<int>)).width, 800);
      expect(tester.getCenter(find.text('Two')).dx, moreOrLessEquals(400));
    });
  });

  group('select', () {
    Widget select({
      Size? size,
      int count = 3,
      Alignment at = Alignment.center,
    }) => App(
      child: Align(
        alignment: at,
        child: SizedBox(
          width: 300,
          child: Keeps<int?>(
            null,
            (value, set) => SquishSelect(
              label: 'Number',
              placeholder: 'Choose',
              value: value,
              onChanged: set,
              options: count == 3
                  ? options
                  : [
                      for (var i = 0; i < count; i++)
                        SquishOption(value: i, label: 'Number $i'),
                    ],
            ),
          ),
        ),
      ),
    );
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('opens at the bottom of a phone', (tester) async {
      phone(tester);
      await tester.pumpWidget(select());
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Three')).dy, greaterThan(700));
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(find.text('Three'), findsOneWidget);
      await tester.tap(find.text('Three'));
      await tester.pumpAndSettle();
      expect(value<int?>(tester), 3);
      expect(find.text('One'), findsNothing);
    });

    testWidgets('can be dragged away, or tapped away', (tester) async {
      phone(tester);
      await tester.pumpWidget(select());
      for (final away in [
        () => tester.fling(find.text('Three'), const Offset(0, 200), 1500),
        () => tester.tapAt(const Offset(200, 60)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await tester.tap(find.text('Choose'));
        await tester.pumpAndSettle();
        expect(find.text('Three'), findsOneWidget);
        await tester.drag(find.text('Three'), const Offset(0, 40));
        await tester.pumpAndSettle();
        expect(find.text('Three'), findsOneWidget);
        await away();
        await tester.pumpAndSettle();
        expect(find.text('Three'), findsNothing);
      }
      expect(value<int?>(tester), null);
    });

    testWidgets('a long list stays on the screen', (tester) async {
      phone(tester);
      await tester.pumpWidget(select(count: 40));
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Number').last).dy, greaterThan(40));
      await tester.drag(find.text('Number 5'), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Number 39')).dy, lessThan(830));
    });

    testWidgets('opens next to the button on a large screen', (tester) async {
      await tester.pumpWidget(select(at: Alignment.topCenter));
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      final button = tester.getRect(
        find.byWidgetPredicate((w) => w is SquishSelect),
      );
      expect(
        tester.getTopLeft(find.text('One')).dy,
        greaterThan(button.bottom),
      );

      // The list goes away together with its button.
      await tester.pumpWidget(const App(child: SizedBox()));
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);

      await tester.pumpWidget(select(at: Alignment.bottomCenter));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Three')).dy,
        lessThan(
          tester.getRect(find.byWidgetPredicate((w) => w is SquishSelect)).top,
        ),
      );
    });

    testWidgets('works with only the keyboard', (tester) async {
      await tester.pumpWidget(select());
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('One'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(value<int?>(tester), 3);

      // The focus is back on the button.
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('One'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyO, character: 'o');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);
      expect(value<int?>(tester), 1);

      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Three'), findsNothing);
    });

    testWidgets('says what is chosen', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(select());
      expect(
        tester.getSemantics(find.bySemanticsLabel('Number')),
        containsSemantics(
          isButton: true,
          value: 'Choose',
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('everything fits with large text on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const long = 'A label that is really too long for a small phone';
    const many = [
      SquishOption(value: 1, label: long, description: long),
      SquishOption(value: 2, label: long),
    ];
    await tester.pumpWidget(
      App(
        textScale: 2,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SquishInput(label: long, placeholder: long, error: long),
              SquishCheckbox(
                value: true,
                onChanged: (_) {},
                label: long,
                description: long,
              ),
              SquishSwitch(value: true, onChanged: (_) {}, label: long),
              SquishRadioCards(value: 1, onChanged: (_) {}, options: many),
              SquishSlider(
                value: 0,
                onChanged: (_) {},
                label: long,
                showValue: true,
              ),
              SquishTabs(value: 1, onChanged: (_) {}, options: many),
              SquishTabs(
                value: 1,
                onChanged: (_) {},
                options: many,
                expand: true,
              ),
              SquishSelect(value: 1, onChanged: (_) {}, options: many),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:ui' show PointerDeviceKind, SemanticsAction, SemanticsFlag;

import 'package:flutter/gestures.dart' show kSecondaryButton;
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
const _desktop = Size(1000, 800);

const _cities = [
  SquishOption(value: 'plg', label: 'Palembang', description: 'Sumatra'),
  SquishOption(value: 'mlg', label: 'Malang', description: 'East Java'),
  SquishOption(value: 'mks', label: 'Makassar', enabled: false),
  SquishOption(value: 'mdn', label: 'Medan', description: 'Sumatra'),
];

void main() {
  testWidgets('toggle goes on and off', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      App(
        child: Keeps(
          false,
          (value, onChanged) =>
              SquishToggle(value: value, onChanged: onChanged, label: 'Bold'),
        ),
      ),
    );
    await tester.tap(find.text('Bold'));
    await tester.pumpAndSettle();
    expect(_state<bool>(tester).value, isTrue);
    expect(
      tester.getSemantics(find.text('Bold')),
      matchesSemantics(
        label: 'Bold',
        hasToggledState: true,
        isToggled: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  group('toggle group', () {
    Widget group({
      Set<String> start = const {},
      bool multiple = false,
      bool required = false,
      bool joined = false,
    }) => App(
      child: Keeps(
        start,
        (values, onChanged) => SquishToggleGroup(
          values: values,
          onChanged: onChanged,
          multiple: multiple,
          required: required,
          joined: joined,
          options: const [
            SquishOption(value: 'a', label: 'A'),
            SquishOption(value: 'b', label: 'B'),
            SquishOption(value: 'c', label: 'C', enabled: false),
          ],
        ),
      ),
    );
    Future<Set<String>> press(WidgetTester tester, String key) async {
      await tester.tap(find.text(key), warnIfMissed: false);
      await tester.pumpAndSettle();
      return _state<Set<String>>(tester).value;
    }

    testWidgets('has one on', (tester) async {
      await tester.pumpWidget(group());
      expect(await press(tester, 'A'), {'a'});
      expect(await press(tester, 'B'), {'b'});
      expect(await press(tester, 'C'), {'b'});
      expect(await press(tester, 'B'), <String>{});
    });

    testWidgets('has a few on', (tester) async {
      await tester.pumpWidget(group(multiple: true));
      await press(tester, 'A');
      expect(await press(tester, 'B'), {'a', 'b'});
      expect(await press(tester, 'A'), {'b'});
    });

    testWidgets('keeps the last one on when it is required', (tester) async {
      await tester.pumpWidget(group(start: {'a'}, required: true));
      expect(await press(tester, 'A'), {'a'});
      expect(await press(tester, 'B'), {'b'});
    });

    testWidgets('keys stay as high when they are on', (tester) async {
      await tester.pumpWidget(group(joined: true));
      final before = tester.getTopLeft(find.text('A'));
      await press(tester, 'A');
      expect(tester.getTopLeft(find.text('A')), before);
    });

    testWidgets('is one stop for Tab', (tester) async {
      await tester.pumpWidget(group());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(_state<Set<String>>(tester).value, {'b'});
    });
  });

  testWidgets('button group joins buttons, and each one works', (tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(
      App(
        child: SquishButtonGroup(
          children: [
            for (final name in ['Save', 'Send'])
              SquishButton(
                onPressed: () => pressed.add(name),
                child: Text(name),
              ),
          ],
        ),
      ),
    );
    final [first, second] = [
      for (final name in ['Save', 'Send'])
        tester.getRect(
          find.ancestor(
            of: find.text(name),
            matching: find.byType(SquishButton),
          ),
        ),
    ];
    expect(second.left - first.right, 2);
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(pressed, ['Save', 'Send']);
  });

  testWidgets('radio group chooses with a tap or the arrow keys', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      App(
        child: Keeps<String?>(
          null,
          (value, onChanged) => SquishRadioGroup(
            label: 'City',
            value: value,
            onChanged: onChanged,
            options: _cities,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Malang'));
    await tester.pumpAndSettle();
    expect(_state<String?>(tester).value, 'mlg');
    expect(
      tester.getSemantics(find.text('Malang')),
      matchesSemantics(
        label: 'Malang\nEast Java',
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_state<String?>(tester).value, 'mdn', reason: 'Skips Makassar');
    handle.dispose();
  });

  group('code', () {
    testWidgets('fills the boxes, and tells when it is complete', (
      tester,
    ) async {
      final done = <String>[];
      final changes = <String>[];
      await tester.pumpWidget(
        App(
          child: SquishInputOtp(
            length: 4,
            onChanged: changes.add,
            onCompleted: done.add,
          ),
        ),
      );
      await tester.tap(find.byType(SquishInputOtp));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '12');
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(done, isEmpty);
      // A pasted code with spaces and too many digits.
      await tester.enterText(find.byType(EditableText), '12 34 56');
      await tester.pump();
      expect(changes.last, '1234');
      expect(done, ['1234']);
    });

    testWidgets('can hide the code, and take letters', (tester) async {
      await tester.pumpWidget(
        const App(
          child: SquishInputOtp(
            length: 3,
            digitsOnly: false,
            obscureText: true,
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), 'a1');
      await tester.pump();
      expect(find.text('•'), findsNWidgets(2));
      expect(find.text('a'), findsNothing);
    });

    testWidgets('is a text field for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SquishInputOtp(label: 'Code', error: 'Wrong'),
        ),
      );
      await tester.enterText(find.byType(EditableText), '123');
      await tester.pump();
      final node = tester.getSemantics(find.byType(EditableText));
      expect(node.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(node.value, '123');
      expect(find.bySemanticsLabel('Code'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('fits a small phone', (tester) async {
      _size(tester, const Size(280, 600));
      await tester.pumpWidget(const App(child: SquishInputOtp(groups: [3, 3])));
      expect(tester.takeException(), isNull);
    });
  });

  group('combobox', () {
    Widget box({String? start}) => App(
      child: Keeps<String?>(
        start,
        (value, onChanged) => SquishCombobox(
          value: value,
          onChanged: onChanged,
          placeholder: 'City',
          options: _cities,
        ),
      ),
    );

    for (final (name, size) in [('phone', _phone), ('desktop', _desktop)]) {
      testWidgets('finds and chooses on a $name', (tester) async {
        _size(tester, size);
        await tester.pumpWidget(box());
        await tester.tap(find.text('City'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(EditableText), 'ma');
        await tester.pumpAndSettle();
        // At the start of the name first, then in the description.
        final found = [
          for (final city in ['Makassar', 'Malang', 'Medan', 'Palembang'])
            if (find.text(city).evaluate().isNotEmpty) city,
        ];
        expect(found, ['Makassar', 'Malang']);
        await tester.tap(find.text('Malang'));
        await tester.pumpAndSettle();
        expect(_state<String?>(tester).value, 'mlg');
        expect(find.byType(EditableText), findsNothing);
      });
    }

    testWidgets('looks in the description too', (tester) async {
      await tester.pumpWidget(box());
      await tester.tap(find.text('City'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'java');
      await tester.pumpAndSettle();
      expect(find.text('Malang'), findsOneWidget);
      expect(find.text('Medan'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'xyz');
      await tester.pumpAndSettle();
      expect(find.text('Nothing found'), findsOneWidget);
    });

    testWidgets('works with only the keyboard', (tester) async {
      _size(tester, _desktop);
      await tester.pumpWidget(box(start: 'mlg'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      // From the chosen one past the one that is disabled.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(_state<String?>(tester).value, 'mdn');
    });
  });

  testWidgets('search gives the choice, or null', (tester) async {
    for (final size in [_phone, _desktop]) {
      _size(tester, size);
      final answers = <String?>[];
      await tester.pumpWidget(
        App(
          child: Builder(
            builder: (context) => SquishButton(
              onPressed: () async => answers.add(
                await showSquishSearch(context: context, options: _cities),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Medan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(answers, ['mdn', null]);
    }
  });

  group('tooltip', () {
    Widget tip({VoidCallback? onPressed}) => App(
      child: SquishTooltip(
        message: 'Save',
        child: SquishButton(
          onPressed: onPressed ?? () {},
          child: const Text('S'),
        ),
      ),
    );

    testWidgets('comes up for a mouse, and leaves', (tester) async {
      await tester.pumpWidget(tip());
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('S')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Save'), findsNothing);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Save')).dy,
        lessThan(tester.getTopLeft(find.byType(SquishButton)).dy),
      );
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsNothing);
    });

    testWidgets('comes up for a finger that holds, without pressing', (
      tester,
    ) async {
      var presses = 0;
      await tester.pumpWidget(tip(onPressed: () => presses++));
      await tester.longPress(find.text('S'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Save'), findsOneWidget);
      expect(presses, 0);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsNothing);
      await tester.tap(find.text('S'));
      await tester.pumpAndSettle();
      expect(presses, 1);
    });

    testWidgets('comes up for the keyboard', (tester) async {
      await tester.pumpWidget(tip());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsOneWidget);
    });
  });

  testWidgets('popover opens next to its button, or as a sheet', (
    tester,
  ) async {
    for (final size in [_desktop, _phone]) {
      _size(tester, size);
      await tester.pumpWidget(
        App(
          child: SquishPopover(
            title: 'Goal',
            content: (context) => SquishButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
            builder: (context, show, open) => SquishButton(
              onPressed: show,
              child: Text(open ? 'Opened' : 'Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Opened'), findsOneWidget);
      final gap =
          tester.getTopLeft(find.text('Goal')).dy -
          tester.getBottomLeft(find.byType(SquishButton).first).dy;
      expect(gap, size == _desktop ? lessThan(60) : greaterThan(100));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Goal'), findsNothing);
    }
  });

  testWidgets('context menu opens where you point, or as a sheet', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var shared = 0;
    final menu = App(
      child: SquishContextMenu(
        title: 'Photo',
        items: [SquishMenuItem(label: 'Share', onPressed: () => shared++)],
        child: const SizedBox(width: 300, height: 300, child: Text('Photo!')),
      ),
    );

    _size(tester, _desktop);
    await tester.pumpWidget(menu);
    const point = Offset(480, 350);
    await tester.tapAt(
      point,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    final place = tester.getTopLeft(find.text('Share'));
    expect(place.dx, inInclusiveRange(point.dx, point.dx + 40));
    expect(place.dy, inInclusiveRange(point.dy, point.dy + 50));
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(shared, 1);

    _size(tester, _phone);
    await tester.pumpWidget(menu);
    await tester.longPress(find.text('Photo!'));
    await tester.pumpAndSettle();
    expect(find.text('Photo'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(shared, 2);

    expect(
      tester
          .getSemantics(find.text('Photo!'))
          .getSemanticsData()
          .hasAction(SemanticsAction.longPress),
      isTrue,
    );
    handle.dispose();
  });
}

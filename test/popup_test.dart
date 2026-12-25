// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';
import 'package:squish_ui/src/surface.dart';

import 'app.dart';

const _phone = Size(390, 800);
const _desk = Size(1200, 900);

void _screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A button that calls [onPressed] with a context below the navigator.
Widget _opener(void Function(BuildContext context) onPressed) => Builder(
  builder: (context) => SquishButton(
    onPressed: () => onPressed(context),
    child: const Text('Open'),
  ),
);

Finder _day(int day, {String month = 'December', int year = 2026}) =>
    find.bySemanticsLabel('$month $day, $year');

void main() {
  group('dialog', () {
    testWidgets('gives what you pop', (tester) async {
      String? got = 'nothing';
      await tester.pumpWidget(
        App(
          child: _opener((context) async {
            got = await showSquishDialog<String>(
              context,
              builder: (context) => SquishDialog(
                title: 'New list',
                actions: [
                  SquishButton(
                    onPressed: () => Navigator.pop(context, 'Groceries'),
                    child: const Text('Create'),
                  ),
                ],
              ),
            );
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('New list'), findsOneWidget);
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('New list'), findsNothing);
      expect(got, 'Groceries');

      for (final close in [
        () => tester.tap(find.bySemanticsLabel('Close').last),
        () => tester.tapAt(const Offset(5, 5)),
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      ]) {
        got = 'nothing';
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await close();
        await tester.pumpAndSettle();
        expect(find.text('New list'), findsNothing);
        expect(got, isNull);
      }
    });

    testWidgets('a question waits for an answer', (tester) async {
      final handle = tester.ensureSemantics();
      final answers = <bool>[];
      await tester.pumpWidget(
        App(
          child: _opener((context) async {
            answers.add(
              await showSquishConfirm(
                context,
                title: 'Delete it?',
                confirm: 'Delete',
                cancel: 'Keep',
                destructive: true,
              ),
            );
          }),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Delete it?')),
        containsSemantics(isHeader: true, namesRoute: true),
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Delete it?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(answers, [true, false, false]);
      handle.dispose();
    });

    testWidgets('stays above the keyboard and scrolls', (tester) async {
      _screen(tester, _phone);
      tester.view.viewInsets = const FakeViewPadding(bottom: 350);
      await tester.pumpWidget(
        App(
          child: _opener(
            (context) => showSquishDialog<void>(
              context,
              builder: (context) => SquishDialog(
                title: 'Long',
                actions: [
                  SquishButton(onPressed: () {}, child: const Text('Send')),
                ],
                child: const SizedBox(height: 900),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Send')).bottom, lessThan(450));
    });

    testWidgets('keeps the theme of where it was opened', (tester) async {
      late Color primary;
      await tester.pumpWidget(
        App(
          child: SquishTheme(
            data: SquishThemeData.fromSeed(seed: const Color(0xff2f6bff)),
            child: _opener(
              (context) => showSquishDialog<void>(
                context,
                builder: (context) {
                  primary = SquishTheme.of(context).colors.primary.color;
                  return const SquishDialog(title: 'Blue');
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(primary, const Color(0xff2f6bff));
    });
  });

  group('sheet', () {
    Widget app({bool dismissible = true, required WidgetBuilder builder}) =>
        App(
          child: _opener(
            (context) => showSquishSheet<void>(
              context,
              dismissible: dismissible,
              builder: builder,
            ),
          ),
        );

    testWidgets('can be dragged away', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(
        app(
          builder: (context) =>
              const SquishSheet(title: 'Coffee', child: SizedBox(height: 200)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final place = tester.getCenter(find.text('Coffee'));
      await tester.timedDrag(
        find.text('Coffee'),
        const Offset(0, 50),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Coffee')), place);
      await tester.drag(find.text('Coffee'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.text('Coffee'), findsNothing);
    });

    testWidgets('stays when it is not dismissible', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(
        app(
          dismissible: false,
          builder: (context) => const SquishSheet(title: 'Coffee'),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Coffee'), const Offset(0, 300));
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
      expect(find.text('Coffee'), findsOneWidget);
    });

    testWidgets('a long list scrolls first', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(
        app(
          builder: (context) => ListView(
            shrinkWrap: true,
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 40, child: Text('Song $i')),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final list = find.byType(ListView);
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Song 0'), findsNothing);
      await tester.drag(list, const Offset(0, 250));
      await tester.pumpAndSettle();
      expect(list, findsOneWidget);
      await tester.drag(list, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(list, findsNothing);
    });
  });

  group('toast', () {
    late BuildContext page;
    Future<void> start(WidgetTester tester, {Size size = _phone}) async {
      _screen(tester, size);
      await tester.pumpWidget(
        App(
          child: Builder(
            builder: (context) {
              page = context;
              return const SizedBox.expand();
            },
          ),
        ),
      );
    }

    testWidgets('comes and goes', (tester) async {
      await start(tester);
      final toast = showSquishToast(page, title: 'Saved');
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      final box = tester.getRect(find.byType(SquishSurface).first);
      expect(box.bottom, closeTo(800 - 16, 0.5));
      expect(box.left, 16);
      await tester.pump(const Duration(seconds: 4));
      expect(toast.isOpen, isTrue);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(toast.isOpen, isFalse);
      expect(find.text('Saved'), findsNothing);
      // Closing it again does nothing.
      toast
        ..close()
        ..update(title: 'Too late');
      await tester.pumpAndSettle();
      expect(find.text('Too late'), findsNothing);
    });

    testWidgets('can change while it is there', (tester) async {
      await start(tester);
      final toast = showSquishToast(
        page,
        title: 'Sending',
        type: SquishToastType.loading,
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Sending'), findsOneWidget);
      toast.update(
        title: 'Sent',
        description: 'Sari can read it now.',
        type: SquishToastType.success,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sending'), findsNothing);
      expect(find.text('Sari can read it now.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(toast.isOpen, isFalse);
    });

    testWidgets('has an action and a close button', (tester) async {
      await start(tester);
      var undone = 0;
      showSquishToast(
        page,
        title: 'Deleted',
        action: 'Undo',
        onAction: () => undone++,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Deleted'), findsNothing);

      showSquishToast(page, title: 'Again');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Again'), findsNothing);
    });

    for (final (name, by, gone) in const [
      ('left', Offset(-150, 0), true),
      ('right', Offset(150, 0), true),
      ('down', Offset(0, 120), true),
      ('up', Offset(0, -120), false),
    ]) {
      testWidgets('swipe $name', (tester) async {
        await start(tester);
        showSquishToast(page, title: 'Saved');
        await tester.pumpAndSettle();
        await tester.timedDrag(
          find.text('Saved'),
          by,
          const Duration(milliseconds: 600),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(find.text('Saved'), gone ? findsNothing : findsOneWidget);
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      });
    }

    testWidgets('stack up, and spread on a tap', (tester) async {
      await start(tester);
      for (var i = 0; i < 4; i++) {
        showSquishToast(page, title: 'Toast $i', duration: Duration.zero);
        await tester.pumpAndSettle();
      }
      double top(int i) => tester
          .getRect(
            find.ancestor(
              of: find.text('Toast $i'),
              matching: find.byType(SquishSurface),
            ),
          )
          .top;
      expect(top(3) - top(2), closeTo(12, 0.5));
      expect(top(2) - top(1), closeTo(12, 0.5));
      await tester.tap(find.text('Toast 3'));
      await tester.pumpAndSettle();
      expect(top(3) - top(2), greaterThan(50));
      expect(top(1) - top(0), greaterThan(50));
      // Now the oldest one can be closed.
      await tester.tap(find.bySemanticsLabel('Close').first);
      await tester.pumpAndSettle();
      expect(find.text('Toast 0'), findsNothing);
      expect(find.text('Toast 3'), findsOneWidget);
    });

    testWidgets('waits under the mouse, in the corner', (tester) async {
      await start(tester, size: _desk);
      showSquishToast(page, title: 'Saved');
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(SquishSurface).first).right,
        closeTo(1200 - 16, 0.5),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(find.text('Saved')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 20));
      expect(find.text('Saved'), findsOneWidget);
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('stays above a dialog that opens later', (tester) async {
      await start(tester);
      var undone = 0;
      showSquishToast(
        page,
        title: 'Deleted',
        action: 'Undo',
        onAction: () => undone++,
      );
      showSquishDialog<void>(
        page,
        builder: (context) => const SquishDialog(title: 'Hello'),
      ).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('is read out', (tester) async {
      final handle = tester.ensureSemantics();
      await start(tester);
      showSquishToast(page, title: 'Saved');
      await tester.pumpAndSettle();
      final live = find.byWidgetPredicate(
        (w) => w is Semantics && (w.properties.liveRegion ?? false),
      );
      expect(tester.getSemantics(live), containsSemantics(isLiveRegion: true));
      handle.dispose();
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });

    testWidgets('goes with its app', (tester) async {
      await start(tester);
      showSquishToast(page, title: 'Saved');
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  });

  group('calendar', () {
    final today = DateTime(2026, 12, 25);
    Widget calendar({
      DateTime? value,
      DateTime? first,
      DateTime? last,
      bool Function(DateTime)? isEnabled,
      bool autofocus = false,
      TextDirection direction = TextDirection.ltr,
      SquishWords words = const SquishWords(),
    }) => App(
      direction: direction,
      theme: SquishThemeData.fromSeed(words: words),
      child: Keeps<DateTime?>(
        value,
        (value, onChanged) => SquishCalendar(
          value: value,
          onChanged: onChanged,
          today: today,
          firstDay: first,
          lastDay: last,
          isEnabled: isEnabled,
          autofocus: autofocus,
        ),
      ),
    );
    DateTime? value(WidgetTester tester) => tester
        .state<KeepsState<DateTime?>>(find.byType(Keeps<DateTime?>))
        .value;

    testWidgets('chooses a day', (tester) async {
      await tester.pumpWidget(calendar());
      expect(find.text('December 2026'), findsOneWidget);
      await tester.tap(_day(9));
      await tester.pumpAndSettle();
      expect(value(tester), DateTime(2026, 12, 9));
      // A day of the next month goes there.
      await tester.tap(_day(3, month: 'January', year: 2027));
      await tester.pumpAndSettle();
      expect(value(tester), DateTime(2027, 1, 3));
      expect(find.text('January 2027'), findsOneWidget);
    });

    testWidgets('goes through months and years', (tester) async {
      await tester.pumpWidget(calendar());
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('January 2027'), findsOneWidget);
      await tester.fling(
        _day(12, month: 'January', year: 2027),
        const Offset(200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);
      expect(value(tester), isNull);

      await tester.tap(find.text('December 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2008'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Feb'));
      await tester.pumpAndSettle();
      expect(find.text('February 2008'), findsOneWidget);
      expect(_day(29, month: 'February', year: 2008), findsOneWidget);
    });

    testWidgets('keeps to the days that you allow', (tester) async {
      await tester.pumpWidget(
        calendar(
          first: DateTime(2026, 12, 5, 13),
          last: DateTime(2026, 12, 20, 8),
          isEnabled: (day) => day.weekday != DateTime.sunday,
        ),
      );
      for (final day in [4, 21, 13]) {
        await tester.tap(_day(day), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(value(tester), isNull, reason: '$day');
      }
      for (final label in ['Previous month', 'Next month']) {
        await tester.tap(find.bySemanticsLabel(label), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text('December 2026'), findsOneWidget);
      }
      for (final day in [5, 19]) {
        await tester.tap(_day(day));
        await tester.pumpAndSettle();
        expect(value(tester)?.day, day);
      }
    });

    testWidgets('works with the arrow keys', (tester) async {
      await tester.pumpWidget(
        calendar(value: DateTime(2026, 12, 30), autofocus: true),
      );
      await tester.pumpAndSettle();
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.arrowDown);
      expect(find.text('January 2027'), findsOneWidget);
      await press(LogicalKeyboardKey.enter);
      expect(value(tester), DateTime(2027, 1, 7));
      await press(LogicalKeyboardKey.arrowUp);
      await press(LogicalKeyboardKey.enter);
      expect(value(tester), DateTime(2026, 12, 31));
      await press(LogicalKeyboardKey.pageDown);
      await press(LogicalKeyboardKey.pageDown);
      await press(LogicalKeyboardKey.enter);
      expect(value(tester), DateTime(2027, 2, 28));
      await press(LogicalKeyboardKey.end);
      await press(LogicalKeyboardKey.enter);
      expect(value(tester), DateTime(2027, 3, 6));
    });

    testWidgets('turns around from right to left', (tester) async {
      await tester.pumpWidget(
        calendar(
          value: DateTime(2026, 12, 9),
          autofocus: true,
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(_day(10)).dx,
        lessThan(tester.getCenter(_day(9)).dx),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value(tester), DateTime(2026, 12, 10));
    });

    testWidgets('chooses a range, in any order', (tester) async {
      final got = <SquishDateRange?>[];
      await tester.pumpWidget(
        App(
          child: Keeps<SquishDateRange?>(null, (value, onChanged) {
            got.add(value);
            return SquishCalendar.range(
              value: value,
              onChanged: onChanged,
              today: today,
            );
          }),
        ),
      );
      for (final day in [20, 11, 3, 3]) {
        await tester.tap(_day(day));
        await tester.pumpAndSettle();
      }
      expect(got, [
        null,
        SquishDateRange(DateTime(2026, 12, 20)),
        SquishDateRange(DateTime(2026, 12, 11), DateTime(2026, 12, 20)),
        SquishDateRange(DateTime(2026, 12, 3)),
        SquishDateRange(DateTime(2026, 12, 3), DateTime(2026, 12, 3)),
      ]);
    });

    testWidgets('speaks Indonesian', (tester) async {
      await tester.pumpWidget(calendar(words: SquishWords.indonesian));
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('25 Desember 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('Bulan berikutnya'), findsOneWidget);
    });

    testWidgets('puts every day of 30 years in the right column', (
      tester,
    ) async {
      // Counting in hours goes wrong when the clock changes.
      for (var month = 0; month < 360; month += 7) {
        final first = DateTime(2010, 1 + month);
        await tester.pumpWidget(
          App(
            key: ValueKey(month),
            still: true,
            child: SquishCalendar(value: first, onChanged: (_) {}),
          ),
        );
        final words = const SquishWords();
        final last = DateTime(first.year, first.month + 1, 0);
        final sunday = tester.getCenter(find.text('Su')).dx;
        for (final day in [first, last]) {
          expect(
            tester.getCenter(find.bySemanticsLabel(words.date(day))).dx,
            closeTo(sunday + (day.weekday % 7) * 44, 0.1),
            reason: '$day',
          );
        }
      }
    });
  });

  group('date picker', () {
    Widget picker(DateTime? value) => App(
      child: Keeps<DateTime?>(
        value,
        (value, onChanged) => SizedBox(
          width: 340,
          child: SquishDatePicker(
            label: 'Birthday',
            value: value,
            onChanged: onChanged,
          ),
        ),
      ),
    );

    testWidgets('is a sheet with a button on a phone', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(picker(DateTime(2026, 12, 25)));
      await tester.tap(find.text('December 25, 2026'));
      await tester.pumpAndSettle();
      await tester.tap(_day(9));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(tester.getSize(_day(9)).width, greaterThan(44));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
      expect(find.text('December 9, 2026'), findsOneWidget);
    });

    testWidgets('closes by itself on a large screen', (tester) async {
      _screen(tester, _desk);
      await tester.pumpWidget(picker(DateTime(2026, 12, 25)));
      await tester.tap(find.text('December 25, 2026'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(SquishCalendar), findsNothing);
      expect(find.text('December 26, 2026'), findsOneWidget);
    });

    testWidgets('waits for both days of a range', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(
        App(
          child: Keeps<SquishDateRange?>(
            SquishDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 2)),
            (value, onChanged) => SizedBox(
              width: 340,
              child: SquishDatePicker.range(value: value, onChanged: onChanged),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Dec 1 – 2, 2026'));
      await tester.pumpAndSettle();
      await tester.tap(_day(8));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Dec 1 – 2, 2026'), findsOneWidget);
      await tester.tap(_day(12));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Dec 8 – 12, 2026'), findsOneWidget);
    });
  });

  test('words write ranges as short as they can', () {
    const en = SquishWords();
    const id = SquishWords.indonesian;
    final a = DateTime(2026, 12, 25);
    for (final (end, english, indonesian) in [
      (a, 'Dec 25, 2026', '25 Des 2026'),
      (DateTime(2026, 12, 28), 'Dec 25 – 28, 2026', '25 – 28 Des 2026'),
      (
        DateTime(2027, 1, 2),
        'Dec 25, 2026 – Jan 2, 2027',
        '25 Des 2026 – 2 Jan 2027',
      ),
    ]) {
      expect(en.range(a, end), english);
      expect(id.range(a, end), indonesian);
    }
    expect(en.range(DateTime(2026, 11, 3), a), 'Nov 3 – Dec 25, 2026');
    expect(id.range(DateTime(2026, 11, 3), a), '3 Nov – 25 Des 2026');
  });
}

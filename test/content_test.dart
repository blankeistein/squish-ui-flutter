// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:ui' show SemanticsFlag;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('alert is said as soon as it appears', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const App(
        child: SquishAlert(title: 'Offline', description: 'Try again later.'),
      ),
    );
    expect(
      tester.getSemantics(find.byType(SquishAlert)),
      matchesSemantics(isLiveRegion: true, label: 'Offline\nTry again later.'),
    );
    handle.dispose();
  });

  testWidgets('alert has its action below the text on a phone', (tester) async {
    const alert = App(
      child: SquishAlert(title: 'Offline', action: Text('Retry')),
    );
    double below() =>
        tester.getTopLeft(find.text('Retry')).dy -
        tester.getBottomLeft(find.text('Offline')).dy;

    _size(tester, const Size(390, 800));
    await tester.pumpWidget(alert);
    expect(below(), greaterThan(0));
    _size(tester, const Size(900, 800));
    await tester.pump();
    expect(below(), lessThan(0));
  });

  for (final variant in SquishItemVariant.values) {
    testWidgets('${variant.name} item is a button with onPressed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var presses = 0;
      Widget item({VoidCallback? onPressed}) => App(
        child: SquishItem(
          variant: variant,
          title: 'Reminders',
          description: 'Every day',
          onPressed: onPressed,
        ),
      );
      await tester.pumpWidget(item());
      expect(find.bySemanticsLabel(RegExp('Reminders')), findsOneWidget);
      expect(
        tester
            .getSemantics(find.text('Reminders'))
            .hasFlag(SemanticsFlag.isButton),
        isFalse,
      );

      await tester.pumpWidget(item(onPressed: () => presses++));
      expect(
        tester
            .getSemantics(find.text('Reminders'))
            .hasFlag(SemanticsFlag.isButton),
        isTrue,
      );
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(presses, 1);
      handle.dispose();
    });
  }

  testWidgets('a switch in a pressable item does not press the item', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      App(
        child: Keeps(
          false,
          (value, onChanged) => SquishItem(
            title: 'Sounds',
            trailing: SquishSwitch(value: value, onChanged: onChanged),
            onPressed: () => presses++,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SquishSwitch));
    await tester.pumpAndSettle();
    expect(
      tester.state<KeepsState<bool>>(find.byType(Keeps<bool>)).value,
      isTrue,
    );
    expect(presses, 0);
  });

  testWidgets('spinner says what it does, and stands still when asked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const App(child: SquishSpinner()));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(
      App(
        still: true,
        theme: SquishThemeData.fromSeed(words: SquishWords.indonesian),
        child: const Column(
          children: [SquishSpinner(), SquishSkeleton.text(lines: 2)],
        ),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    handle.dispose();
  });

  testWidgets('separator has as much line at both ends', (tester) async {
    await tester.pumpWidget(const App(child: SquishSeparator(label: 'or')));
    expect(
      tester.getCenter(find.text('or')).dx,
      moreOrLessEquals(400, epsilon: 0.5),
    );
  });

  group('table', () {
    Widget table({
      ValueChanged<(int, bool)>? onSort,
      int? column,
      bool ascending = true,
    }) => App(
      child: SquishTable(
        columns: const [
          SquishColumn('Name', sortable: true),
          SquishColumn('Points', numeric: true, sortable: true),
          SquishColumn('City'),
        ],
        rows: const [
          [Text('Sari'), Text('12'), Text('Malang')],
          [Text('Budi'), Text('1240'), Text('Medan')],
        ],
        sortColumn: column,
        ascending: ascending,
        onSort: onSort == null ? null : (a, b) => onSort((a, b)),
      ),
    );

    testWidgets('numbers line up at the end', (tester) async {
      await tester.pumpWidget(table());
      expect(
        tester.getTopRight(find.text('12')).dx,
        moreOrLessEquals(
          tester.getTopRight(find.text('1240')).dx,
          epsilon: 0.5,
        ),
      );
      expect(
        tester.getTopLeft(find.text('Sari')).dx,
        tester.getTopLeft(find.text('Budi')).dx,
      );
    });

    testWidgets('asks for another order', (tester) async {
      final handle = tester.ensureSemantics();
      final asked = <(int, bool)>[];
      await tester.pumpWidget(table(onSort: asked.add));
      await tester.tap(find.text('Points'));
      await tester.pumpWidget(table(onSort: asked.add, column: 1));
      expect(tester.getSemantics(find.text('Points')).value, 'lowest first');
      await tester.tap(find.text('Points'));
      await tester.pumpWidget(
        table(onSort: asked.add, column: 1, ascending: false),
      );
      expect(tester.getSemantics(find.text('Points')).value, 'highest first');
      await tester.tap(find.text('Points'));
      await tester.tap(find.text('Name'));
      await tester.tap(find.text('City'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(asked, [(1, true), (1, false), (1, true), (0, true)]);
      handle.dispose();
    });

    testWidgets('scrolls sideways when it does not fit', (tester) async {
      _size(tester, const Size(200, 600));
      await tester.pumpWidget(table());
      expect(tester.takeException(), isNull);
      final before = tester.getTopLeft(find.text('Malang')).dx;
      await tester.drag(find.text('Sari'), const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Malang')).dx, lessThan(before));
    });
  });

  group('pagination', () {
    Widget pages(int page, {int count = 12, ValueChanged<int>? onChanged}) =>
        App(
          child: SquishPagination(
            page: page,
            count: count,
            onChanged: onChanged ?? (_) {},
          ),
        );
    List<String> shown(WidgetTester tester) => [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
    ];

    for (final (width, page, expected) in [
      (320.0, 1, '1 2 3'),
      (320.0, 6, '5 6 7'),
      (320.0, 12, '10 11 12'),
      (700.0, 1, '1 2 3 4 5 … 12'),
      (700.0, 6, '1 … 5 6 7 … 12'),
      (700.0, 12, '1 … 8 9 10 11 12'),
    ]) {
      testWidgets('shows $expected on page $page, $width wide', (tester) async {
        _size(tester, Size(width, 600));
        await tester.pumpWidget(pages(page));
        expect(tester.takeException(), isNull);
        expect(shown(tester).join(' '), expected);
      });
    }

    testWidgets('every page has a key when they fit', (tester) async {
      await tester.pumpWidget(pages(2, count: 4));
      expect(shown(tester), ['1', '2', '3', '4']);
    });

    testWidgets('goes to a page, and not past the ends', (tester) async {
      final handle = tester.ensureSemantics();
      final asked = <int>[];
      await tester.pumpWidget(pages(1, onChanged: asked.add));
      await tester.tap(find.bySemanticsLabel('Back'), warnIfMissed: false);
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.tap(find.text('3'));
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      expect(asked, [2, 3]);
      expect(
        tester.getSemantics(find.text('1')),
        matchesSemantics(
          label: '1',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('breadcrumb puts the middle in a menu', (tester) async {
    _size(tester, const Size(900, 600));
    final went = <String>[];
    await tester.pumpWidget(
      App(
        child: SquishBreadcrumb(
          max: 2,
          items: [
            for (final name in ['Home', 'Languages', 'Food'])
              SquishCrumb(name, onPressed: () => went.add(name)),
            const SquishCrumb('Lesson 4'),
          ],
        ),
      ),
    );
    expect(find.text('Languages'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.tap(find.text('…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Languages'));
    await tester.pumpAndSettle();
    expect(went, ['Home', 'Languages']);
  });

  group('carousel', () {
    Widget slides({
      List<int>? seen,
      bool still = false,
      TextDirection direction = TextDirection.ltr,
      double inView = 1,
    }) => App(
      still: still,
      direction: direction,
      child: SquishCarousel(
        height: 100,
        inView: inView,
        onChanged: seen?.add,
        children: [for (var i = 1; i <= 3; i++) Center(child: Text('Tip $i'))],
      ),
    );

    testWidgets('goes on with a swipe, a key, a dot and the keyboard', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final seen = <int>[];
      await tester.pumpWidget(slides(seen: seen));
      await tester.fling(find.text('Tip 1'), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(seen.last, 1);
      await tester.tap(find.bySemanticsLabel('Next'));
      await tester.pumpAndSettle();
      expect(seen.last, 2);
      await tester.tap(find.bySemanticsLabel('Slide 1'));
      await tester.pumpAndSettle();
      expect(seen.last, 0);
      expect(find.text('Tip 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(seen.last, 1);
      handle.dispose();
    });

    testWidgets('goes the other way from right to left', (tester) async {
      final seen = <int>[];
      await tester.pumpWidget(
        slides(seen: seen, still: true, direction: TextDirection.rtl),
      );
      await tester.fling(find.text('Tip 1'), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(seen, [1]);
    });

    testWidgets('stops when the last slide is in view', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(slides(inView: 2));
      expect(find.bySemanticsLabel('Slide 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Slide 3'), findsNothing);
      handle.dispose();
    });
  });

  group('chart', () {
    Widget bars(List<double> values, {bool stacked = false}) => App(
      child: SizedBox(
        width: 400,
        child: SquishBarChart(
          semanticLabel: 'Minutes',
          stacked: stacked,
          format: (value) => '${value.round()} min',
          labels: const ['Mon', 'Tue'],
          series: [
            SquishSeries('Reading', values),
            const SquishSeries('Listening', [5, 10]),
          ],
        ),
      ),
    );

    testWidgets('says every value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bars(const [20, 35]));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(
          'Minutes. Mon: Reading 20 min, Listening 5 min. '
          'Tue: Reading 35 min, Listening 10 min',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('shows a value where you tap, and with the arrow keys', (
      tester,
    ) async {
      await tester.pumpWidget(bars(const [20, 35]));
      await tester.pumpAndSettle();
      expect(find.text('35 min'), findsNothing);
      final box = tester.getRect(find.byType(SquishBarChart));
      await tester.tapAt(box.topLeft + Offset(box.width * 0.8, 60));
      await tester.pump();
      expect(find.text('35 min'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(find.text('20 min'), findsOneWidget);
    });

    testWidgets('takes odd numbers', (tester) async {
      for (final values in const [
        [0.0, 0.0],
        [-20.0, 35.0],
        [-3.0, -7.5],
        [0.0001, 0.0002],
        [3e9, 1.0],
      ]) {
        await tester.pumpWidget(bars(values));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$values');
      }
      await tester.pumpWidget(bars(const [1, 2], stacked: true));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        const App(
          child: Column(
            children: [
              SquishLineChart(
                height: 100,
                labels: ['Mon'],
                series: [
                  SquishSeries('A', [4]),
                ],
              ),
              SquishLineChart(
                height: 100,
                labels: [],
                series: [SquishSeries('A', [])],
              ),
              SquishDonutChart(parts: [SquishPart('Nothing', 0)]),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('donut says its parts', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SquishDonutChart(
            parts: [SquishPart('Sleep', 8), SquishPart('Work', 7.5)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Sleep 8. Work 7.5'), findsOneWidget);
      handle.dispose();
    });
  });

  group('chat', () {
    testWidgets('bubbles are on the side of who says them', (tester) async {
      await tester.pumpWidget(
        const App(
          child: Column(
            children: [
              SquishMessage(
                name: 'Budi',
                children: [SquishBubble(child: Text('Hi'))],
              ),
              SquishMessage(
                mine: true,
                children: [SquishBubble(child: Text('Hello'))],
              ),
            ],
          ),
        ),
      );
      expect(tester.getCenter(find.text('Hi')).dx, lessThan(200));
      expect(tester.getCenter(find.text('Hello')).dx, greaterThan(600));
    });

    testWidgets('an answer to choose is a button', (tester) async {
      final handle = tester.ensureSemantics();
      var chosen = 0;
      await tester.pumpWidget(
        App(
          child: SquishBubble(
            mine: true,
            onPressed: () => chosen++,
            child: const Text('Coming!'),
          ),
        ),
      );
      expect(
        tester
            .getSemantics(find.text('Coming!'))
            .hasFlag(SemanticsFlag.isButton),
        isTrue,
      );
      await tester.tap(find.text('Coming!'));
      await tester.pumpAndSettle();
      expect(chosen, 1);
      handle.dispose();
    });

    testWidgets('typing is said', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(child: SquishMessage(children: [SquishTypingBubble()])),
      );
      expect(find.bySemanticsLabel('Is typing'), findsOneWidget);
      handle.dispose();
    });
  });
}

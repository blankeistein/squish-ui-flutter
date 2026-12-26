// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:ui' show SemanticsFlag;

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

const _foods = [
  SquishOption(value: 'nuts', label: 'Nuts'),
  SquishOption(value: 'milk', label: 'Milk'),
  SquishOption(value: 'eggs', label: 'Eggs'),
  SquishOption(value: 'soy', label: 'Soy', enabled: false),
];

Widget _foodSelect({List<String> start = const [], int? max}) => App(
  child: SizedBox(
    width: 340,
    child: Keeps<List<String>>(
      start,
      (values, onChanged) => SquishMultiSelect(
        label: 'Foods',
        placeholder: 'Choose',
        max: max,
        values: values,
        onChanged: onChanged,
        options: _foods,
      ),
    ),
  ),
);

const _questions = [
  SquishQuestion(
    id: 'one',
    title: 'Pick one',
    options: [
      SquishOption(value: 'a', label: 'Apple'),
      SquishOption(value: 'b', label: 'Banana'),
    ],
  ),
  SquishQuestion(
    id: 'few',
    title: 'Pick a few',
    multiple: true,
    required: false,
    options: [
      SquishOption(value: 'c', label: 'Cherry'),
      SquishOption(value: 'd', label: 'Date'),
    ],
  ),
  SquishQuestion.text(id: 'name', title: 'Your name'),
];

/// A message of 50 pixels high.
Widget _row(int id) =>
    SizedBox(key: ValueKey(id), height: 50, child: Text('Message $id'));

class _Chat extends StatefulWidget {
  const _Chat({
    super.key,
    required this.first,
    required this.last,
    this.controller,
    this.onStart,
  });

  final int first;
  final int last;
  final SquishMessageListController? controller;
  final VoidCallback? onStart;

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  late int first = widget.first;
  late int last = widget.last;
  double lastHeight = 50;

  void change(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    height: 400,
    child: SquishMessageList(
      controller: widget.controller,
      onStart: widget.onStart,
      spacing: 10,
      children: [
        for (var i = first; i < last; i++) _row(i),
        if (last > first)
          SizedBox(
            key: ValueKey(last),
            height: lastHeight,
            child: Text('Message $last'),
          ),
      ],
    ),
  );
}

const _items = [
  SquishSidebarGroup(
    label: 'Cooking',
    items: [
      SquishNavItem(value: 1, label: 'Recipes', icon: SizedBox()),
      SquishNavItem(value: 2, label: 'List', icon: SizedBox(), badge: '4'),
    ],
  ),
];

Widget _sidebar({bool floating = false, ValueChanged<bool>? onOpenChanged}) =>
    App(
      child: Keeps(
        1,
        (value, onChanged) => SquishSidebar(
          value: value,
          onChanged: onChanged,
          floating: floating,
          onOpenChanged: onOpenChanged,
          header: const Text('Kitchen'),
          groups: _items,
          child: const Align(
            alignment: Alignment.topLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [SquishSidebarTrigger(), _Counter()],
            ),
          ),
        ),
      ),
    );

/// Loses its number when the page starts over.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => SquishButton(
    onPressed: () => setState(() => _count++),
    child: Text('Count $_count'),
  );
}

void main() {
  group('multi-select', () {
    testWidgets('stays open on a phone until you are done', (tester) async {
      _size(tester, _phone);
      await tester.pumpWidget(_foodSelect());
      expect(find.text('Choose'), findsOneWidget);
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Milk').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuts').last);
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['milk', 'nuts']);
      await tester.tap(find.text('Soy').last);
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['milk', 'nuts']);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Eggs'), findsNothing);
      expect(find.text('Milk'), findsOneWidget);
    });

    testWidgets('takes one off without opening', (tester) async {
      _size(tester, _phone);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_foodSelect(start: ['milk', 'nuts']));
      await tester.tap(find.bySemanticsLabel('Remove Milk'));
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['nuts']);
      expect(find.text('Done'), findsNothing);
      handle.dispose();
    });

    testWidgets('stops at the most you can choose', (tester) async {
      _size(tester, _desktop);
      await tester.pumpWidget(_foodSelect(start: ['milk'], max: 2));
      await tester.tap(find.text('Milk'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
      await tester.tap(find.text('Eggs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuts'));
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['milk', 'eggs']);
      // One off makes room again.
      await tester.tap(find.text('Milk').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuts'));
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['eggs', 'nuts']);
    });

    testWidgets('works with only the keyboard', (tester) async {
      _size(tester, _desktop);
      await tester.pumpWidget(_foodSelect());
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'egg');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(_state<List<String>>(tester).value, ['eggs']);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).focusNode,
        isA<FocusNode>().having((node) => node.hasFocus, 'focus', isTrue),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
    });
  });

  group('questionnaire', () {
    testWidgets('goes from the first to the last question', (tester) async {
      _size(tester, _phone);
      SquishAnswers? done;
      await tester.pumpWidget(
        App(
          child: SquishQuestionnaire(
            questions: _questions,
            onDone: (answers) => done = answers,
          ),
        ),
      );
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('Skip'), findsNothing);

      // Not without an answer.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an answer first.'), findsOneWidget);
      await tester.tap(find.text('Banana'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an answer first.'), findsNothing);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Pick a few'), findsOneWidget);
      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cherry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Next'), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Write an answer first.'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), ' Sari ');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(done, {
        'one': ['b'],
        'few': ['c', 'd'],
        'name': ['Sari'],
      });
    });

    testWidgets('goes back with the answers still there', (tester) async {
      _size(tester, _phone);
      final handle = tester.ensureSemantics();
      SquishAnswers? now;
      await tester.pumpWidget(
        App(
          child: SquishQuestionnaire(
            questions: _questions,
            answers: const {
              'one': ['a'],
              'few': ['d'],
            },
            onChanged: (answers) => now = answers,
            onDone: (_) {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('Back'), findsNothing);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(now!['few'], isEmpty);
      expect(find.text('Your name'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.text('Apple'))
            .hasFlag(SemanticsFlag.isChecked),
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('says what is wrong with an answer', (tester) async {
      _size(tester, _phone);
      var done = 0;
      await tester.pumpWidget(
        App(
          child: SquishQuestionnaire(
            doneLabel: 'Check',
            questions: [
              SquishQuestion(
                id: 'sum',
                title: '2 + 2',
                options: const [
                  SquishOption(value: '4', label: 'Four'),
                  SquishOption(value: '5', label: 'Five'),
                ],
                check: (answer) => answer.first == '4' ? null : 'Not quite.',
              ),
            ],
            onDone: (_) => done++,
          ),
        ),
      );
      await tester.tap(find.text('Five'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('Not quite.'), findsOneWidget);
      expect(done, 0);
      await tester.tap(find.text('Four'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(done, 1);
    });

    testWidgets('keeps the buttons at the bottom with expand', (tester) async {
      _size(tester, const Size(320, 420));
      await tester.pumpWidget(
        App(
          textScale: 1.6,
          child: SquishQuestionnaire(
            expand: true,
            questions: _questions,
            onDone: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getBottomLeft(find.byType(SquishButton)).dy, 420);
    });
  });

  group('message list', () {
    final key = GlobalKey<_ChatState>();
    double top(WidgetTester tester, int id) =>
        tester.getTopLeft(find.text('Message $id')).dy;
    double bottom(WidgetTester tester) =>
        tester.getBottomLeft(find.byType(SquishMessageList)).dy - 16;

    Future<void> show(WidgetTester tester, Widget child) async {
      _size(tester, _phone);
      await tester.pumpWidget(App(child: child));
      await tester.pumpAndSettle();
    }

    testWidgets('starts at the end and follows new messages', (tester) async {
      await show(tester, _Chat(key: key, first: 0, last: 40));
      expect(top(tester, 40) + 50, bottom(tester));
      expect(find.text('Message 0'), findsNothing);

      key.currentState!.change(() => key.currentState!.last = 42);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // It slides, and does not jump.
      expect(top(tester, 41) + 50, greaterThan(bottom(tester) - 50));
      await tester.pumpAndSettle();
      expect(top(tester, 42) + 50, moreOrLessEquals(bottom(tester)));
    });

    testWidgets('follows a message that grows', (tester) async {
      await show(tester, _Chat(key: key, first: 0, last: 40));
      key.currentState!.change(() => key.currentState!.last = 41);
      await tester.pumpAndSettle();
      for (final height in [80.0, 160.0, 90.0]) {
        key.currentState!.change(() => key.currentState!.lastHeight = height);
        await tester.pump();
        expect(top(tester, 41) + height, moreOrLessEquals(bottom(tester)));
      }
    });

    testWidgets('leaves someone who reads in peace', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, _Chat(key: key, first: 0, last: 40));
      expect(find.bySemanticsLabel('Newest messages'), findsNothing);
      await tester.drag(find.text('Message 38'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Newest messages'), findsOneWidget);

      final place = top(tester, 35);
      key.currentState!.change(() => key.currentState!.last = 43);
      await tester.pumpAndSettle();
      expect(top(tester, 35), place);
      expect(find.text('3'), findsOneWidget);

      // Older ones do not move it either.
      key.currentState!.change(() => key.currentState!.first = -20);
      await tester.pumpAndSettle();
      expect(top(tester, 35), place);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Newest messages, 3 new'));
      await tester.pumpAndSettle();
      expect(top(tester, 43) + 50, moreOrLessEquals(bottom(tester)));
      expect(find.text('3'), findsNothing);
      handle.dispose();
    });

    testWidgets('can be dragged a little', (tester) async {
      await show(tester, _Chat(key: key, first: 0, last: 40));
      final place = top(tester, 40);
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Message 39')),
      );
      for (var i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(0, 8));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(top(tester, 40), greaterThan(place + 10));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('goes to the end when you say so', (tester) async {
      final list = SquishMessageListController();
      await show(tester, _Chat(key: key, controller: list, first: 0, last: 90));
      await tester.fling(find.text('Message 88'), const Offset(0, 300), 4000);
      await tester.pumpAndSettle();
      expect(list.isAtEnd, isFalse);
      key.currentState!.change(() => key.currentState!.last = 91);
      list.toEnd();
      await tester.pumpAndSettle();
      expect(list.isAtEnd, isTrue);
      expect(top(tester, 91) + 50, moreOrLessEquals(bottom(tester)));
    });

    testWidgets('a short one stays where it is', (tester) async {
      await show(tester, _Chat(key: key, first: 0, last: 1));
      expect(top(tester, 1) + 50, bottom(tester));
      key.currentState!.change(() => key.currentState!.last = 2);
      await tester.pumpAndSettle();
      expect(top(tester, 2) + 50, moreOrLessEquals(bottom(tester)));
      await tester.drag(find.text('Message 1'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(top(tester, 2) + 50, moreOrLessEquals(bottom(tester)));

      // The first one comes in sight once there are too many.
      key.currentState!.change(() => key.currentState!.last = 12);
      await tester.pumpAndSettle();
      await tester.drag(find.text('Message 10'), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(
        top(tester, 0),
        tester.getTopLeft(find.byType(SquishMessageList)).dy + 16,
      );
    });

    testWidgets('asks for older ones once', (tester) async {
      var asked = 0;
      await show(
        tester,
        _Chat(key: key, first: 0, last: 30, onStart: () => asked++),
      );
      expect(asked, 0);
      await tester.fling(find.text('Message 28'), const Offset(0, 300), 9000);
      await tester.pumpAndSettle();
      expect(asked, 1);
      await tester.drag(find.byType(SquishMessageList), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(asked, 1);
      key.currentState!.change(() => key.currentState!.first = -30);
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(SquishMessageList),
        const Offset(0, 300),
        9000,
      );
      await tester.pumpAndSettle();
      expect(asked, 2);
    });

    testWidgets('can be empty first', (tester) async {
      await show(tester, _Chat(key: key, first: 0, last: 0));
      key.currentState!.change(() => key.currentState!.last = 40);
      await tester.pumpAndSettle();
      expect(top(tester, 40) + 50, moreOrLessEquals(bottom(tester)));
    });
  });

  group('sidebar', () {
    testWidgets('is a drawer on a phone', (tester) async {
      _size(tester, _phone);
      await tester.pumpWidget(_sidebar());
      expect(find.text('List'), findsNothing);
      await tester.tap(find.byType(SquishSidebarTrigger));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(_state<int>(tester).value, 2);
      expect(find.text('List'), findsNothing);

      // It can be dragged away.
      await tester.tap(find.byType(SquishSidebarTrigger));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Cooking'), const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(find.text('List'), findsNothing);
      expect(_state<int>(tester).value, 2);
    });

    testWidgets('keeps the icons on a large screen', (tester) async {
      _size(tester, _desktop);
      final handle = tester.ensureSemantics();
      final opens = <bool>[];
      for (final floating in [false, true]) {
        await tester.pumpWidget(
          _sidebar(floating: floating, onOpenChanged: opens.add),
        );
        await tester.pumpAndSettle();
        final wide = tester.getTopLeft(find.byType(_Counter)).dx;
        await tester.tap(find.byType(SquishSidebarTrigger));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(_Counter)).dx, wide - 200);
        await tester.tap(
          find.bySemanticsLabel(floating ? 'Recipes' : 'List, 4'),
        );
        await tester.pumpAndSettle();
        expect(_state<int>(tester).value, floating ? 1 : 2);
        await tester.tap(find.byType(SquishSidebarTrigger));
        await tester.pumpAndSettle();
      }
      expect(opens, [false, true, false, true]);
      handle.dispose();
    });

    testWidgets('keeps the page when the screen turns', (tester) async {
      _size(tester, _phone);
      await tester.pumpWidget(_sidebar());
      await tester.tap(find.text('Count 0'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SquishSidebarTrigger));
      await tester.pumpAndSettle();
      tester.view.physicalSize = _desktop;
      await tester.pumpAndSettle();
      expect(find.text('Count 1'), findsOneWidget);
      // Not in a drawer as well.
      expect(find.text('List'), findsOneWidget);
      tester.view.physicalSize = _phone;
      await tester.pumpAndSettle();
      expect(find.text('Count 1'), findsOneWidget);
    });

    testWidgets('fits with large text, and from right to left', (tester) async {
      _size(tester, const Size(800, 320));
      await tester.pumpWidget(
        App(
          textScale: 2,
          direction: TextDirection.rtl,
          child: SquishSidebar(
            value: 1,
            onChanged: (_) {},
            groups: _items,
            footer: const Text('Sari'),
            child: const Center(child: SquishSidebarTrigger()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Sari')).dx, greaterThan(528));
      await tester.tap(find.byType(SquishSidebarTrigger));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

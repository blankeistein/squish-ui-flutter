import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

/// How far the label of a button is from where it rests.
double drop(WidgetTester tester, double rest) =>
    tester.getCenter(find.text('Go')).dy - rest;

void main() {
  late int taps;
  setUp(() => taps = 0);
  Widget button({bool on = true}) => SquishButton(
    onPressed: on ? () => taps++ : null,
    child: const Text('Go'),
  );

  testWidgets('drops at once, and springs back past its rest', (tester) async {
    await tester.pumpWidget(App(child: button()));
    final rest = tester.getCenter(find.text('Go')).dy;

    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    // One frame, without any time passing.
    await tester.pump();
    expect(drop(tester, rest), moreOrLessEquals(5, epsilon: 0.1));
    await tester.pump(const Duration(seconds: 1));
    expect(drop(tester, rest), moreOrLessEquals(5, epsilon: 0.1));
    expect(taps, 0);

    await finger.up();
    expect(taps, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 102));
    expect(drop(tester, rest), lessThan(-1));
    await tester.pumpAndSettle();
    expect(drop(tester, rest), 0);
  });

  testWidgets('drops at once inside a list too', (tester) async {
    await tester.pumpWidget(App(child: ListView(children: [button()])));
    final rest = tester.getCenter(find.text('Go')).dy;
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    expect(drop(tester, rest), moreOrLessEquals(5, epsilon: 0.1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('a quick tap still shows the press', (tester) async {
    await tester.pumpWidget(App(child: button()));
    final rest = tester.getCenter(find.text('Go')).dy;
    await tester.tap(find.text('Go'));
    await tester.pump(const Duration(milliseconds: 1));
    expect(drop(tester, rest), moreOrLessEquals(5, epsilon: 0.1));
    await tester.pumpAndSettle();
    expect(drop(tester, rest), 0);
    expect(taps, 1);
  });

  testWidgets('lets go when the finger scrolls', (tester) async {
    await tester.pumpWidget(
      App(child: ListView(children: [button(), const SizedBox(height: 2000)])),
    );
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump(const Duration(milliseconds: 100));
    await finger.moveBy(const Offset(0, -15));
    await finger.moveBy(const Offset(0, -15));
    await tester.pumpAndSettle();
    final gap =
        tester.getCenter(find.text('Go')).dy -
        tester.getTopLeft(find.byType(SquishButton)).dy;
    expect(gap, moreOrLessEquals(24, epsilon: 0.6));
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('a disabled button stays up', (tester) async {
    await tester.pumpWidget(App(child: button(on: false)));
    final rest = tester.getCenter(find.text('Go')).dy;
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(drop(tester, rest), 0);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('springs back when it is disabled while pressed', (tester) async {
    await tester.pumpWidget(App(child: button()));
    final rest = tester.getCenter(find.text('Go')).dy;
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    await tester.pumpWidget(App(child: button(on: false)));
    await tester.pumpAndSettle();
    expect(drop(tester, rest), 0);
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 0);

    await tester.pumpWidget(App(child: button()));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('can go away while pressed', (tester) async {
    await tester.pumpWidget(App(child: button()));
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    await tester.pumpWidget(const App(child: SizedBox()));
    await finger.up();
    await tester.pumpAndSettle();

    await tester.pumpWidget(App(child: button()));
    await tester.tap(find.text('Go'));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pumpWidget(const App(child: SizedBox()));
    await tester.pumpAndSettle();
  });

  testWidgets('a second finger or another mouse button does nothing', (
    tester,
  ) async {
    await tester.pumpWidget(App(child: button()));
    final rest = tester.getCenter(find.text('Go')).dy;
    final right = await tester.startGesture(
      tester.getCenter(find.text('Go')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pump();
    expect(drop(tester, rest), 0);
    await right.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('moves without a spring when animations are off', (tester) async {
    await tester.pumpWidget(App(still: true, child: button()));
    final rest = tester.getCenter(find.text('Go')).dy;
    await tester.tap(find.text('Go'));
    await tester.pump();
    expect(drop(tester, rest), 5);
    await tester.pump(const Duration(milliseconds: 91));
    expect(drop(tester, rest), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('works with the keyboard and shows a focus ring', (tester) async {
    await tester.pumpWidget(App(child: button()));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      find.byType(SquishButton),
      paints..rrect(color: SquishColors.fromSeed(squishMango).ring),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(taps, 2);
  });

  testWidgets('a button inside a pressable card does not press the card', (
    tester,
  ) async {
    var cards = 0;
    await tester.pumpWidget(
      App(
        child: SquishCard(
          title: const Text('Card'),
          onPressed: () => cards++,
          child: button(),
        ),
      ),
    );
    final title = tester.getCenter(find.text('Card')).dy;
    final finger = await tester.startGesture(tester.getCenter(find.text('Go')));
    await tester.pump();
    expect(tester.getCenter(find.text('Card')).dy, title);
    await finger.up();
    await tester.pumpAndSettle();
    expect((taps, cards), (1, 0));

    await tester.tap(find.text('Card'));
    await tester.pumpAndSettle();
    expect((taps, cards), (1, 1));
  });

  testWidgets('gives a vibration for a tap, unless turned off', (tester) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
        return null;
      },
    );
    await tester.pumpWidget(App(child: button()));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));

    await tester.pumpWidget(
      App(theme: SquishThemeData.fromSeed(haptics: false), child: button()),
    );
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
  });
}

// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

const _mint = Color(0xff1fbf8f);
const _pure = Color(0xff00ffb3);
const _black = Color(0xff000000);

void _screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The colours that you drag through. The hue slider is below it.
Rect _area(WidgetTester tester) {
  final panel = tester.getRect(find.byType(SquishColorPanel));
  final height = tester
      .widget<SquishColorPanel>(find.byType(SquishColorPanel))
      .areaHeight;
  return Rect.fromLTWH(panel.left, panel.top, panel.width, height);
}

String _typed(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller.text;

Widget _panel(
  Color start, {
  ValueChanged<Color>? onChangeEnd,
  TextDirection direction = TextDirection.ltr,
}) => App(
  direction: direction,
  child: Keeps<Color>(
    start,
    (value, onChanged) => SizedBox(
      width: 300,
      child: SquishColorPanel(
        value: value,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    ),
  ),
);

void main() {
  Color value(WidgetTester tester) =>
      tester.state<KeepsState<Color>>(find.byType(Keeps<Color>)).value;

  testWidgets('follows the finger, and black remembers the hue', (
    tester,
  ) async {
    final ends = <Color>[];
    await tester.pumpWidget(_panel(_mint, onChangeEnd: ends.add));
    expect(_typed(tester), '#1FBF8F');

    final area = _area(tester);
    final finger = await tester.startGesture(area.center);
    await tester.pump();
    expect(value(tester), isNot(_mint));
    await finger.moveTo(area.topRight + const Offset(30, -20));
    await tester.pump();
    expect(value(tester), _pure);
    expect(_typed(tester), '#00FFB3');
    await finger.moveTo(area.bottomCenter + const Offset(0, 20));
    await tester.pump();
    expect(value(tester), _black);
    await finger.moveTo(area.topRight);
    await tester.pump();
    expect(value(tester), _pure);
    expect(ends, isEmpty);
    await finger.up();
    await tester.pumpAndSettle();
    expect(ends, [_pure]);
  });

  testWidgets('has a rainbow that never turns around', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(_panel(_pure, direction: direction));
      final slider = tester.getRect(find.byType(SquishSlider));
      await tester.tapAt(slider.centerLeft + const Offset(2, 0));
      await tester.pumpAndSettle();
      expect(value(tester), const Color(0xffff0000));
      await tester.tapAt(slider.center);
      await tester.pumpAndSettle();
      expect(value(tester), const Color(0xff00ffff));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('keeps every colour that it is given', (tester) async {
    for (var i = 0; i < 0x1000000; i += 104729) {
      final color = Color(0xff000000 | i);
      await tester.pumpWidget(
        App(
          child: SquishColorPanel(
            value: color,
            onChanged: (_) => fail('Nobody touched it'),
          ),
        ),
      );
      expect(
        _typed(tester),
        '#${i.toRadixString(16).padLeft(6, '0')}'.toUpperCase(),
      );
    }
  });

  testWidgets('reads hex codes', (tester) async {
    await tester.pumpWidget(_panel(_mint));
    await tester.enterText(find.byType(EditableText), '#0f8');
    expect(value(tester), const Color(0xff00ff88));
    await tester.enterText(find.byType(EditableText), 'ff6b2c');
    expect(value(tester), const Color(0xffff6b2c));
    expect(_typed(tester), 'FF6B2C');
    await tester.enterText(find.byType(EditableText), '#12');
    expect(value(tester), const Color(0xffff6b2c));
    // Half a code goes away again.
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(_typed(tester), '#FF6B2C');
  });

  testWidgets('works with the keyboard', (tester) async {
    await tester.pumpWidget(_panel(const Color(0xffff0000)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pumpAndSettle();
    expect(_typed(tester), '#E61717');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(HSVColor.fromColor(value(tester)).hue, closeTo(5, 0.5));
  });

  testWidgets('tells a screen reader what is what', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_panel(_mint));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Saturation')),
      matchesSemantics(
        label: 'Saturation',
        value: '84%',
        increasedValue: '89%',
        decreasedValue: '79%',
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    final brightness = tester.getSemantics(find.bySemanticsLabel('Brightness'));
    tester.binding.pipelineOwner.semanticsOwner!.performAction(
      brightness.id,
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(HSVColor.fromColor(value(tester)).value, closeTo(0.8, 0.01));

    await tester.tap(find.bySemanticsLabel('Grape'));
    await tester.pumpAndSettle();
    expect(value(tester), const Color(0xff8b4dff));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Grape')),
      matchesSemantics(
        label: 'Grape',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  Widget picker({bool swatch = false}) => App(
    child: Keeps<Color?>(
      null,
      (value, onChanged) => SizedBox(
        width: 340,
        child: swatch
            ? Center(
                child: SquishColorPicker.swatch(
                  semanticLabel: 'Wall',
                  value: value,
                  onChanged: onChanged,
                ),
              )
            : SquishColorPicker(
                label: 'Wall',
                value: value,
                onChanged: onChanged,
              ),
      ),
    ),
  );

  testWidgets('is a sheet on a phone, which stays put while you drag', (
    tester,
  ) async {
    _screen(tester, const Size(390, 844));
    await tester.pumpWidget(picker());
    await tester.tap(find.text('Pick a colour'));
    await tester.pumpAndSettle();
    final area = _area(tester);
    expect(area.height, 240);
    final finger = await tester.startGesture(
      area.topRight + const Offset(-4, 4),
    );
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, 22));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(_area(tester), area);
    await tester.tap(find.bySemanticsLabel('Mint'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(SquishColorPanel), findsNothing);
    expect(find.text('#1FBF8F'), findsOneWidget);
  });

  testWidgets('opens next to its key on a large screen', (tester) async {
    _screen(tester, const Size(1200, 900));
    await tester.pumpWidget(picker(swatch: true));
    await tester.tap(find.byType(SquishColorPicker));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
    final key = tester.getRect(find.byType(SquishColorPicker));
    final area = _area(tester);
    expect(area.top, greaterThan(key.bottom));
    expect(area.width, lessThan(320));
    await tester.tap(find.bySemanticsLabel('Grape'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SquishColorPanel), findsNothing);
    expect(
      tester.state<KeepsState<Color?>>(find.byType(Keeps<Color?>)).value,
      const Color(0xff8b4dff),
    );
  });
}

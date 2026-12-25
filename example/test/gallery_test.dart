import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';
import 'package:squish_ui_example/main.dart';

void main() {
  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 640), 1.0),
    ('a phone with large text', const Size(390, 844), 1.6),
    ('a tablet', const Size(1024, 768), 1.0),
  ]) {
    testWidgets('fits on $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(const Gallery());
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable), const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('Shape'), findsOneWidget);
    });
  }

  testWidgets('changes colour and mode', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const Gallery());
    SquishColors colors() =>
        SquishTheme.of(tester.element(find.text('Press me'))).colors;

    await tester.tap(find.bySemanticsLabel('Use Blueberry'));
    await tester.pump(const Duration(seconds: 1));
    expect(colors().primary.color, const Color(0xff2f6bff));
    await tester.tap(find.bySemanticsLabel('Use dark mode'));
    await tester.pump(const Duration(seconds: 1));
    expect(colors().brightness, Brightness.dark);
    handle.dispose();
  });
}

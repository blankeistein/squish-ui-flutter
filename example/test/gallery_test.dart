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
      for (final page in ['Form', 'Pop-ups', 'Play', 'Theme', 'Basics']) {
        await tester.tap(find.text(page).first);
        await tester.pump(const Duration(seconds: 1));
        for (var i = 0; i < 14; i++) {
          await tester.dragFrom(
            Offset(4, size.height - 20),
            const Offset(0, -300),
          );
          await tester.pump(const Duration(milliseconds: 400));
        }
        for (var i = 0; i < 3; i++) {
          await tester.dragFrom(const Offset(4, 40), const Offset(0, 3000));
          await tester.pump(const Duration(seconds: 1));
        }
      }
      expect(find.text('Press me'), findsOneWidget);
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

    // A second colour of your own, and automatic again.
    final automatic = colors().pop;
    await tester.tap(find.text('Theme').first);
    await tester.pump(const Duration(seconds: 1));
    final secondary = find.byType(SquishColorPicker).last;
    await tester.ensureVisible(secondary);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(secondary) + const Offset(100, 50));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Grape'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    SquishColors now() =>
        SquishTheme.of(tester.element(find.text('Make secondary automatic')))
            .colors;
    expect(now().pop.color, const Color(0xff8b4dff));
    await tester.tap(find.text('Make secondary automatic'));
    await tester.pump(const Duration(seconds: 1));
    expect(now().pop, automatic);
    handle.dispose();
  });
}

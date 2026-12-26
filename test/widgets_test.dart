// Flutter 3.32, the oldest version we support, does not have the replacement of
// containsSemantics yet.
// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';

import 'app.dart';

void nothing() {}

void main() {
  group('button', () {
    testWidgets('has the size of its face and its edge', (tester) async {
      for (final (size, height) in [
        (SquishButtonSize.medium, 53.0),
        (SquishButtonSize.large, 61.0),
      ]) {
        await tester.pumpWidget(
          App(
            child: SquishButton(
              onPressed: nothing,
              size: size,
              child: const Text('Go'),
            ),
          ),
        );
        expect(tester.getSize(find.byType(SquishButton)).height, height);
        await tester.pumpWidget(
          App(
            child: SquishButton.icon(
              onPressed: nothing,
              size: size,
              icon: const SizedBox.square(dimension: 20),
              semanticLabel: 'Go',
            ),
          ),
        );
        expect(tester.getSize(find.byType(SquishButton)), Size.square(height));
      }
    });

    testWidgets('small buttons are easy to hit on a phone', (tester) async {
      Widget app() => App(
        child: SquishButton(
          key: UniqueKey(),
          onPressed: nothing,
          size: SquishButtonSize.small,
          child: const Text('Go'),
        ),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(app());
      final phone = tester.getSize(find.byType(SquishButton)).height;
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      await tester.pumpWidget(app());
      final computer = tester.getSize(find.byType(SquishButton)).height;
      debugDefaultTargetPlatformOverride = null;
      expect((phone, computer), (48, 41));
    });

    testWidgets('fills the width it is given', (tester) async {
      await tester.pumpWidget(
        const App(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [SquishButton(onPressed: nothing, child: Text('Go'))],
          ),
        ),
      );
      expect(tester.getSize(find.byType(SquishButton)).width, 800);
      expect(tester.getCenter(find.text('Go')).dx, 400);
    });

    testWidgets('grows with large text and wraps a long label', (tester) async {
      await tester.pumpWidget(
        const App(
          textScale: 2,
          child: SizedBox(
            width: 200,
            child: SquishButton(
              onPressed: nothing,
              leading: SizedBox.square(dimension: 20),
              child: Text('A label that is far too long'),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SquishButton)).height, greaterThan(90));
    });

    testWidgets('tells a screen reader what it is', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        App(
          child: SquishButton.icon(
            onPressed: () => taps++,
            icon: const SizedBox.square(dimension: 20),
            semanticLabel: 'Like',
          ),
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Like'));
      expect(
        node,
        containsSemantics(
          label: 'Like',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Like'));
      await tester.pumpAndSettle();
      expect(taps, 1);

      await tester.pumpWidget(
        const App(child: SquishButton(onPressed: null, child: Text('Off'))),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Off')),
        containsSemantics(
          label: 'Off',
          isButton: true,
          isEnabled: false,
          hasEnabledState: true,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('a card puts its parts in order', (tester) async {
    await tester.pumpWidget(
      const App(
        child: SizedBox(
          width: 300,
          child: SquishCard(
            title: Text('Title'),
            description: Text('Description'),
            action: Text('Action'),
            footer: Text('Footer'),
            child: Text('Child'),
          ),
        ),
      ),
    );
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Title'), lessThan(top('Description')));
    expect(top('Description'), lessThan(top('Child')));
    expect(top('Child'), lessThan(top('Footer')));
    expect(tester.getTopRight(find.text('Action')).dx, 800 / 2 + 150 - 24);
  });

  testWidgets('a card fits in an IntrinsicHeight row', (tester) async {
    await tester.pumpWidget(
      const App(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: SquishCard(child: Text('One'))),
              Expanded(child: SquishCard(child: Text('One\ntwo\nthree'))),
            ],
          ),
        ),
      ),
    );
    final sizes = tester.widgetList(find.byType(SquishCard)).map((card) {
      return tester.getSize(find.byWidget(card)).height;
    }).toSet();
    expect(sizes, {24 * 3 + 48 + 5.0});
  });

  group('progress', () {
    testWidgets('says how far it is', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const App(
          child: SquishProgress(
            value: 0.754,
            label: 'This year',
            showValue: true,
          ),
        ),
      );
      expect(find.text('75%'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SquishProgress)),
        containsSemantics(label: 'This year', value: '75%'),
      );
      handle.dispose();
    });

    testWidgets('moves to a new value and then rests', (tester) async {
      Widget at(double? value, {bool still = false}) => App(
        still: still,
        child: SquishProgress(value: value),
      );
      await tester.pumpWidget(at(0.2));
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(at(0.8));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await tester.pumpWidget(at(null));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(at(1));
      await tester.pumpAndSettle();
      await tester.pumpWidget(at(null, still: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('theme', () {
    testWidgets('follows the phone without a SquishTheme', (tester) async {
      late SquishThemeData theme;
      Widget app(Brightness brightness) => MediaQuery(
        data: MediaQueryData(platformBrightness: brightness),
        child: Builder(
          builder: (context) {
            theme = SquishTheme.of(context);
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(app(Brightness.light));
      expect(theme.colors.brightness, Brightness.light);
      await tester.pumpWidget(app(Brightness.dark));
      expect(theme.colors.brightness, Brightness.dark);
    });

    test('has the colours of the web version', () {
      final colors = SquishColors.fromSeed(squishMango);
      expect(colors.primary.color, const Color(0xffffb01f));
      expect(colors.primary.edge, const Color(0xffc88703));
      expect(colors.background, const Color(0xffebf5fe));
      expect(SquishColors.fromSeed(squishMango), same(colors));

      const grape = Color(0xff8b4dff);
      final two = SquishColors.fromSeed(squishMango, secondary: grape);
      expect(two.pop.color, grape);
      expect(two.primary, colors.primary);
      expect(two.secondary, isNot(colors.secondary));
      expect(two, isNot(colors));
    });
  });
}

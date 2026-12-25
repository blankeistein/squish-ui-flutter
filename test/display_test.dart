// `isSemantics` does not exist in the oldest Flutter that we support.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/squish_ui.dart';
import 'package:squish_ui/src/surface.dart';

import 'app.dart';

/// One white pixel.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sA'
  'AAAASUVORK5CYII=',
);

const _phone = Size(390, 800);
const _desk = Size(1200, 900);

void _screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _items = [
  SquishAccordionItem(title: 'First', child: Text('One')),
  SquishAccordionItem(title: 'Second', child: Text('Two')),
  SquishAccordionItem(title: 'Third', enabled: false, child: Text('Three')),
];

Widget _bar(int value, ValueChanged<int> onChanged) => SquishNavBar(
  value: value,
  onChanged: onChanged,
  semanticLabel: 'Pages',
  items: const [
    SquishNavItem(value: 0, label: 'Home', icon: Text('h')),
    SquishNavItem(
      value: 1,
      label: 'Chat',
      icon: Text('c'),
      chosenIcon: Text('C'),
      badge: '3',
    ),
    SquishNavItem(value: 2, label: 'You', icon: Text('y'), badge: ''),
  ],
);

/// A page with the bar at the bottom.
Widget _page(Widget child) => Column(
  children: [
    Expanded(child: Center(child: child)),
    Keeps(0, _bar),
  ],
);

void main() {
  testWidgets('a badge fits its text, and a single number is a circle', (
    tester,
  ) async {
    await tester.pumpWidget(const App(child: SquishBadge('3')));
    expect(tester.getSize(find.byType(SquishBadge)), const Size(28, 28));
    await tester.pumpWidget(
      const App(child: SizedBox(width: 90, child: SquishBadge('Far too long'))),
    );
    expect(tester.getSize(find.byType(SquishBadge)).width, 90);
    expect(tester.takeException(), isNull);
  });

  group('avatar', () {
    testWidgets('shows initials', (tester) async {
      final handle = tester.ensureSemantics();
      for (final (name, initials) in [
        ('Ada Lovelace', 'AL'),
        ('ada maria de lovelace', 'AL'),
        ('Cleo', 'C'),
        ('  Émile  Zola ', 'ÉZ'),
        ('👩‍🚀 Sally', '👩‍🚀S'),
        ('', ''),
      ]) {
        await tester.pumpWidget(App(child: SquishAvatar(name: name)));
        expect(find.text(initials), findsOneWidget, reason: name);
      }
      await tester.pumpWidget(const App(child: SquishAvatar(name: 'Cleo')));
      expect(
        tester.getSemantics(find.byType(SquishAvatar)),
        containsSemantics(label: 'Cleo', isImage: true),
      );
      handle.dispose();
    });

    testWidgets('shows the picture once it is there', (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          App(
            child: SquishAvatar(name: 'Cleo', image: MemoryImage(_pixel)),
          ),
        );
        expect(find.text('C'), findsOneWidget);
        await precacheImage(
          MemoryImage(_pixel),
          tester.element(find.byType(SquishAvatar)),
        );
      });
      await tester.pump();
      expect(find.text('C'), findsNothing);

      // Not a picture at all.
      await tester.runAsync(() async {
        await tester.pumpWidget(
          App(
            child: SquishAvatar(
              name: 'Finn',
              image: MemoryImage(Uint8List.fromList([1, 2, 3])),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      expect(find.text('F'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a group overlaps and counts the rest', (tester) async {
      const people = [
        SquishAvatar(name: 'Ada'),
        SquishAvatar(name: 'Budi'),
        SquishAvatar(name: 'Cleo'),
        SquishAvatar(name: 'Dewi'),
      ];
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          App(
            direction: direction,
            child: const SquishAvatarGroup(avatars: people, max: 2),
          ),
        );
        expect(find.byType(SquishAvatar), findsNWidgets(2));
        expect(find.text('+2'), findsOneWidget);
        final step =
            tester.getCenter(find.text('B')).dx -
            tester.getCenter(find.text('A')).dx;
        final sign = direction == TextDirection.ltr ? 1 : -1;
        expect(step, moreOrLessEquals(sign * 48 * 0.8, epsilon: 0.6));
      }
      await tester.pumpWidget(
        const App(child: SquishAvatarGroup(avatars: people, max: 4)),
      );
      expect(find.byType(SquishAvatar), findsNWidgets(4));
      expect(find.textContaining('+'), findsNothing);
    });
  });

  group('accordion', () {
    testWidgets('opens one at a time', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <Set<int>>[];
      await tester.pumpWidget(
        App(
          child: SquishAccordion(
            initiallyOpen: const {0},
            onChanged: changes.add,
            items: _items,
          ),
        ),
      );
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsNothing);
      final title = find.bySemanticsLabel('First');
      expect(
        tester.getSemantics(title),
        containsSemantics(isButton: true, isExpanded: true),
      );

      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsOneWidget);
      expect(tester.getSemantics(title), containsSemantics(isExpanded: false));

      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsNothing);
      await tester.tap(find.text('Third'));
      await tester.pumpAndSettle();
      expect(find.text('Three'), findsNothing);
      expect(changes, [
        {1},
        <int>{},
      ]);
      handle.dispose();
    });

    testWidgets('can have several open', (tester) async {
      final changes = <Set<int>>[];
      await tester.pumpWidget(
        App(
          still: true,
          child: SquishAccordion(
            multiple: true,
            onChanged: changes.add,
            items: _items,
          ),
        ),
      );
      for (final title in ['First', 'Second', 'First']) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
      expect(changes, [
        {0},
        {0, 1},
        {1},
      ]);
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsOneWidget);
    });

    testWidgets('the title presses the whole card, its contents do not', (
      tester,
    ) async {
      await tester.pumpWidget(
        const App(
          child: SquishAccordion(initiallyOpen: {0}, items: _items),
        ),
      );
      double press() => tester
          .widget<SquishSurface>(find.byType(SquishSurface).first)
          .press
          .value;
      expect(press(), 0.5);
      final inside = await tester.startGesture(
        tester.getCenter(find.text('One')),
      );
      await tester.pump();
      expect(press(), 0.5);
      await inside.up();
      await tester.pumpAndSettle();
      expect(find.text('One'), findsOneWidget);

      final title = await tester.startGesture(
        tester.getCenter(find.text('First')),
      );
      await tester.pump();
      expect(press(), 1);
      await title.up();
      await tester.pumpAndSettle();
      expect(press(), 0);
    });

    testWidgets('works with the keyboard', (tester) async {
      await tester.pumpWidget(const App(child: SquishAccordion(items: _items)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOneWidget);
    });
  });

  group('menu', () {
    late List<String> done;
    setUp(() => done = []);

    Widget menu({bool names = false, ValueChanged<bool>? onNames}) =>
        SquishMenu(
          title: 'Photos',
          items: [
            SquishMenuItem(label: 'Share', onPressed: () => done.add('share')),
            const SquishMenuItem(label: 'Print', onPressed: null),
            const SquishMenuDivider(),
            const SquishMenuLabel('Sort'),
            SquishMenuChoice(
              value: 'new',
              onChanged: done.add,
              options: const [
                SquishOption(value: 'new', label: 'Newest'),
                SquishOption(value: 'old', label: 'Oldest'),
              ],
            ),
            SquishMenuCheck(label: 'Names', value: names, onChanged: onNames),
            SquishMenuItem(
              label: 'Delete',
              destructive: true,
              onPressed: () => done.add('delete'),
            ),
          ],
          builder: (context, show, open) => SquishButton(
            latched: open,
            onPressed: show,
            child: const Text('More'),
          ),
        );

    testWidgets('is a sheet on a phone and next to the button elsewhere', (
      tester,
    ) async {
      _screen(tester, _phone);
      await tester.pumpWidget(App(child: menu()));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      bool latched() =>
          tester.widget<SquishButton>(find.byType(SquishButton)).latched;
      expect(latched(), isTrue);
      expect(find.text('Photos'), findsOneWidget);
      expect(tester.getBottomLeft(find.text('Delete')).dy, greaterThan(740));
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Share'), findsNothing);
      expect(latched(), isFalse);

      _screen(tester, _desk);
      await tester.pumpWidget(App(child: menu()));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('Photos'), findsNothing);
      final button = tester.getRect(find.byType(SquishButton));
      final panel = tester.getRect(find.byType(SquishSurface).last);
      expect(panel.top, button.bottom + 8);
      expect(panel.left, button.left);
    });

    testWidgets('lines up with the end of a button near the edge', (
      tester,
    ) async {
      _screen(tester, _desk);
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          App(
            direction: direction,
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(padding: const EdgeInsets.all(40), child: menu()),
            ),
          ),
        );
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        final button = tester.getRect(find.byType(SquishButton));
        final panel = tester.getRect(find.byType(SquishSurface).last);
        if (direction == TextDirection.ltr) {
          expect(panel.right, moreOrLessEquals(button.right));
        } else {
          expect(panel.left, moreOrLessEquals(button.left));
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('acts after it has closed', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(App(child: menu()));
      for (final label in ['Share', 'Delete', 'Oldest', 'Newest']) {
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text('Share'), findsNothing, reason: label);
      }
      // The newest were chosen already.
      expect(done, ['share', 'delete', 'old']);

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(find.text('Print'), findsOneWidget);
    });

    testWidgets('stays open for a tick, and shows it', (tester) async {
      final handle = tester.ensureSemantics();
      _screen(tester, _phone);
      await tester.pumpWidget(
        App(
          child: Keeps(
            false,
            (names, onNames) => menu(names: names, onNames: onNames),
          ),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      final row = find.bySemanticsLabel('Names');
      expect(
        tester.getSemantics(row),
        containsSemantics(hasCheckedState: true, isChecked: false),
      );
      await tester.tap(find.text('Names'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(row), containsSemantics(isChecked: true));
      handle.dispose();
    });

    testWidgets('works with the keyboard', (tester) async {
      _screen(tester, _desk);
      await tester.pumpWidget(App(child: menu()));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      // Skips what is disabled, and stops at every row.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(done, ['old']);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD, character: 'd');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(done, ['old', 'delete']);
    });

    testWidgets('leaves together with its button', (tester) async {
      await tester.pumpWidget(App(child: menu()));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const App(child: Text('Gone')));
      await tester.pumpAndSettle();
      expect(find.text('Share'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('navigation bar', () {
    testWidgets('goes to another place', (tester) async {
      final handle = tester.ensureSemantics();
      final asked = <int>[];
      await tester.pumpWidget(
        App(
          child: Keeps(
            0,
            (value, onChanged) => _bar(value, (next) {
              asked.add(next);
              onChanged(next);
            }),
          ),
        ),
      );
      expect(find.text('c'), findsOneWidget);
      await tester.tap(find.text('Chat'));
      await tester.pumpAndSettle();
      expect(find.text('C'), findsOneWidget);
      Color? colour(String text) =>
          IconTheme.of(tester.element(find.text(text))).color;
      final colors = SquishThemeData.fromSeed().colors;
      expect(colour('C'), colors.primary.color);
      expect(colour('y'), colors.mutedForeground);
      // Pressing it again scrolls to the top in many apps.
      await tester.tap(find.text('Chat'));
      await tester.pumpAndSettle();
      expect(asked, [1, 1]);
      expect(
        tester.getSemantics(find.text('Chat')),
        containsSemantics(label: 'C\n3\nChat', isSelected: true),
      );
      handle.dispose();
    });

    testWidgets('is one stop for Tab, and arrows go along', (tester) async {
      await tester.pumpWidget(App(child: Keeps(1, _bar)));
      final state = tester.state<KeepsState<int>>(find.byType(Keeps<int>));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(state.value, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(state.value, 2);
    });

    testWidgets('keeps away from the edge of the screen', (tester) async {
      _screen(tester, _phone);
      await tester.pumpWidget(App(child: _page(const Text('Hi'))));
      final height = tester.getSize(find.byType(SquishNavBar<int>)).height;
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(SquishNavBar<int>)).height,
        height + 34,
      );
      expect(tester.getBottomLeft(find.text('Home')).dy, lessThan(800 - 34));
    });

    testWidgets('has toasts above it, but only on its own page', (
      tester,
    ) async {
      _screen(tester, _phone);
      late BuildContext page;
      await tester.pumpWidget(
        App(
          child: _page(
            Builder(
              builder: (context) {
                page = context;
                return const Text('Hi');
              },
            ),
          ),
        ),
      );
      Future<double> bottom() async {
        final toast = showSquishToast(page, title: 'Saved');
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        final y = tester
            .getBottomLeft(
              find.ancestor(
                of: find.text('Saved'),
                matching: find.byType(SquishSurface),
              ),
            )
            .dy;
        toast.close();
        await tester.pumpAndSettle();
        return y;
      }

      final bar = tester.getTopLeft(find.byType(SquishNavBar<int>)).dy;
      expect(await bottom(), moreOrLessEquals(bar - 16));

      unawaited(
        Navigator.push(
          page,
          PageRouteBuilder<void>(
            pageBuilder: (context, _, _) => const Text('Another page'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(await bottom(), moreOrLessEquals(800 - 16));
    });
  });
}

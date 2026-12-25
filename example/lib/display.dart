import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Things to look at, and a few to open.
const displayParts = [
  PageTitle('Badge'),
  _Badges(),
  PageTitle('Avatar'),
  _Avatars(),
  PageTitle('Accordion'),
  _Questions(),
  PageTitle('Navigation bar'),
  _Bar(),
];

class _Badges extends StatelessWidget {
  const _Badges();

  @override
  Widget build(BuildContext context) => const Wrap(
    spacing: 8,
    runSpacing: 10,
    children: [
      SquishBadge('New'),
      SquishBadge('Beta', variant: SquishBadgeVariant.pop),
      SquishBadge('Draft', variant: SquishBadgeVariant.secondary),
      SquishBadge(
        'Paid',
        variant: SquishBadgeVariant.success,
        leading: Icon(Icons.check_rounded),
      ),
      SquishBadge('Low stock', variant: SquishBadgeVariant.warning),
      SquishBadge('Overdue', variant: SquishBadgeVariant.destructive),
      SquishBadge('Vegan', variant: SquishBadgeVariant.outline),
      SquishBadge(
        '3',
        variant: SquishBadgeVariant.destructive,
        semanticLabel: '3 messages',
      ),
    ],
  );
}

class _Avatars extends StatelessWidget {
  const _Avatars();

  static const _friends = [
    SquishAvatar(name: 'Cleo', image: AssetImage('assets/cat.png')),
    SquishAvatar(name: 'Finn', image: AssetImage('assets/frog.png')),
    SquishAvatar(name: 'Bruno', image: AssetImage('assets/bear.png')),
    SquishAvatar(name: 'Ada Lovelace'),
    SquishAvatar(name: 'Budi Santoso'),
    SquishAvatar(name: 'Grace Hopper'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = SquishTheme.of(context).colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SquishAvatar(
              name: 'Cleo',
              semanticLabel: 'Cleo, online',
              image: const AssetImage('assets/cat.png'),
              size: SquishAvatarSize.large,
              status: colors.success.color,
            ),
            SquishAvatar(
              name: 'Ada Lovelace',
              semanticLabel: 'Ada Lovelace, away',
              fill: colors.pop,
              status: colors.warning.color,
            ),
            SquishAvatar(name: 'Budi Santoso', fill: colors.primary),
            const SquishAvatar(name: 'Guest', icon: Icon(Icons.person_rounded)),
            const SquishAvatar(
              name: 'Finn',
              image: AssetImage('assets/frog.png'),
              size: SquishAvatarSize.small,
            ),
          ],
        ),
        const SquishAvatarGroup(
          semanticLabel: 'Going to the lake',
          avatars: _friends,
          max: 4,
        ),
      ],
    );
  }
}

class _Questions extends StatelessWidget {
  const _Questions();

  @override
  Widget build(BuildContext context) => const SquishAccordion(
    initiallyOpen: {0},
    items: [
      SquishAccordionItem(
        title: 'When does my order arrive?',
        leading: Icon(Icons.local_shipping_rounded),
        child: Text('Within two days. You get a message when it leaves.'),
      ),
      SquishAccordionItem(
        title: 'Can I send it back?',
        leading: Icon(Icons.undo_rounded),
        child: Text('Yes, for 30 days. The label is in the box.'),
      ),
      SquishAccordionItem(
        title: 'How do I water a cactus?',
        leading: Icon(Icons.water_drop_rounded),
        child: Text('Hardly ever. Once a month is plenty, and less in winter.'),
      ),
    ],
  );
}

class _Bar extends StatefulWidget {
  const _Bar();

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  String _place = 'home';

  @override
  Widget build(BuildContext context) => SquishCard(
    // Inside the outline.
    padding: const EdgeInsets.fromLTRB(2, 20, 2, 2),
    child: Column(
      spacing: 16,
      children: [
        const Text('It is also at the bottom of this app.'),
        ClipRRect(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(
              (SquishTheme.of(context).radius * 1.35 - 2).clamp(0, 100),
            ),
          ),
          child: SquishNavBar(
            value: _place,
            onChanged: (place) => setState(() => _place = place),
            semanticLabel: 'Example',
            items: const [
              SquishNavItem(
                value: 'home',
                label: 'Home',
                icon: Icon(Icons.home_outlined),
                chosenIcon: Icon(Icons.home_rounded),
              ),
              SquishNavItem(
                value: 'chat',
                label: 'Chat',
                icon: Icon(Icons.forum_outlined),
                chosenIcon: Icon(Icons.forum_rounded),
                badge: '3',
              ),
              SquishNavItem(
                value: 'news',
                label: 'News',
                icon: Icon(Icons.notifications_outlined),
                chosenIcon: Icon(Icons.notifications_rounded),
                badge: '',
              ),
              SquishNavItem(
                value: 'you',
                label: 'You',
                icon: Icon(Icons.person_outline_rounded),
                chosenIcon: Icon(Icons.person_rounded),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

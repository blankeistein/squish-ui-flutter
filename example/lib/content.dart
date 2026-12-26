import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Messages, rows and everything for when there is nothing to show yet.
const contentParts = [
  PageTitle('Alert'),
  _Alerts(),
  PageTitle('Item'),
  _Items(),
  PageTitle('Empty'),
  SquishEmpty(
    icon: Icon(Icons.bookmark_rounded),
    title: 'No saved words yet',
    description: 'Tap the bookmark next to a word to keep it here.',
    actions: [SquishButton(onPressed: _nothing, child: Text('Find words'))],
  ),
  PageTitle('Loading'),
  _Loading(),
  PageTitle('Separator and keys'),
  _Lines(),
];

void _nothing() {}

class _Alerts extends StatelessWidget {
  const _Alerts();

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      const SquishAlert(
        title: 'New stories every Monday',
        description: 'The next ones are about food and travelling.',
      ),
      const SquishAlert(
        type: SquishAlertType.success,
        title: 'Your answers are saved',
      ),
      SquishAlert(
        type: SquishAlertType.warning,
        title: 'You are offline',
        description: 'We save your answers until you are back.',
        action: SquishButton(
          size: SquishButtonSize.small,
          variant: SquishButtonVariant.outline,
          onPressed: () {},
          child: const Text('Try again'),
        ),
      ),
      const SquishAlert(
        type: SquishAlertType.error,
        title: 'Your payment did not go through',
        description: 'Check the number of your card.',
      ),
    ],
  );
}

class _Items extends StatefulWidget {
  const _Items();

  @override
  State<_Items> createState() => _ItemsState();
}

class _ItemsState extends State<_Items> {
  bool _sounds = true;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      SquishItemGroup(
        title: 'Settings',
        children: [
          SquishItem(
            icon: const Icon(Icons.notifications_rounded),
            title: 'Reminders',
            description: 'Every day at 19:00',
            trailing: const Icon(Icons.chevron_right_rounded),
            onPressed: () {},
          ),
          SquishItem(
            icon: const Icon(Icons.volume_up_rounded),
            title: 'Sounds',
            trailing: SquishSwitch(
              value: _sounds,
              onChanged: (value) => setState(() => _sounds = value),
              semanticLabel: 'Sounds',
            ),
          ),
          SquishItem(
            icon: const Icon(Icons.language_rounded),
            title: 'Language',
            trailing: const Text('English'),
            onPressed: () {},
          ),
        ],
      ),
      SquishItem(
        variant: SquishItemVariant.outline,
        leading: const SquishAvatar(name: 'Sari Dewi'),
        title: 'Sari Dewi',
        description: 'Wants to learn with you',
        trailing: const SquishBadge('New'),
        onPressed: () {},
      ),
      const SquishItem(
        variant: SquishItemVariant.muted,
        icon: Icon(Icons.download_rounded),
        title: 'Stories for on the road',
        description: '12 of 20 saved',
        footer: SquishProgress(value: 0.6),
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        const Row(
          spacing: 16,
          children: [
            SquishSkeleton.circle(size: 56),
            Expanded(child: SquishSkeleton.text(lines: 2)),
          ],
        ),
        const SquishSkeleton(height: 120),
        Row(
          spacing: 24,
          children: [
            SquishSpinner(
              size: 40,
              color: SquishTheme.of(context).colors.primary.color,
            ),
            const Flexible(
              child: SquishButton(
                onPressed: null,
                leading: SquishSpinner(),
                child: Text('Saving'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Lines extends StatelessWidget {
  const _Lines();

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SquishButton(onPressed: () {}, child: const Text('Log in')),
        const SquishSeparator(label: 'or'),
        SquishButton(
          variant: SquishButtonVariant.outline,
          onPressed: () {},
          child: const Text('Make an account'),
        ),
        const SquishSeparator(),
        const Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text('Search with'),
            SquishKeys(['Ctrl', 'K']),
          ],
        ),
      ],
    ),
  );
}

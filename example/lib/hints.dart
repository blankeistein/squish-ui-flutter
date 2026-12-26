import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Small things that open next to something else.
const hintParts = [
  PageTitle('Tooltip'),
  _Tips(),
  PageTitle('Popover'),
  _Goal(),
  PageTitle('Context menu'),
  _Photo(),
  PageTitle('Search'),
  _Search(),
];

class _Tips extends StatelessWidget {
  const _Tips();

  @override
  Widget build(BuildContext context) => SquishCard(
    description: const Text('Hold a button, or rest on it with a mouse.'),
    child: Row(
      spacing: 12,
      children: [
        for (final (icon, name) in [
          (Icons.bookmark_rounded, 'Save for later'),
          (Icons.share_rounded, 'Share'),
          (Icons.flag_rounded, 'Something is wrong'),
        ])
          SquishTooltip(
            message: name,
            child: SquishButton.icon(
              variant: SquishButtonVariant.outline,
              onPressed: () {},
              icon: Icon(icon),
              semanticLabel: name,
            ),
          ),
      ],
    ),
  );
}

class _Goal extends StatefulWidget {
  const _Goal();

  @override
  State<_Goal> createState() => _GoalState();
}

class _GoalState extends State<_Goal> {
  double _minutes = 20;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: SquishPopover(
        title: 'Daily goal',
        description: 'How long do you want to read?',
        height: 220,
        content: (context) => _Minutes(
          start: _minutes,
          onChanged: (value) => setState(() => _minutes = value),
        ),
        builder: (context, show, open) => SquishButton(
          variant: SquishButtonVariant.outline,
          latched: open,
          onPressed: show,
          leading: const Icon(Icons.timer_rounded),
          child: Text('${_minutes.round()} minutes'),
        ),
      ),
    ),
  );
}

class _Minutes extends StatefulWidget {
  const _Minutes({required this.start, required this.onChanged});

  final double start;
  final ValueChanged<double> onChanged;

  @override
  State<_Minutes> createState() => _MinutesState();
}

class _MinutesState extends State<_Minutes> {
  late double _value = widget.start;

  @override
  Widget build(BuildContext context) => SquishSlider(
    label: 'Minutes',
    value: _value,
    min: 5,
    max: 60,
    step: 5,
    showValue: true,
    format: (minutes) => '${minutes.round()} min',
    onChanged: (value) {
      setState(() => _value = value);
      widget.onChanged(value);
    },
  );
}

class _Photo extends StatelessWidget {
  const _Photo();

  @override
  Widget build(BuildContext context) {
    void say(String text) => showSquishToast(context, title: text);
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return SquishContextMenu(
      title: 'Photo',
      items: [
        SquishMenuItem(
          label: 'Share',
          leading: const Icon(Icons.share_rounded),
          onPressed: () => say('Shared'),
        ),
        SquishMenuItem(
          label: 'Make a copy',
          leading: const Icon(Icons.copy_rounded),
          onPressed: () => say('Copied'),
        ),
        const SquishMenuDivider(),
        SquishMenuItem(
          label: 'Delete',
          leading: const Icon(Icons.delete_rounded),
          destructive: true,
          onPressed: () => say('Deleted'),
        ),
      ],
      child: Container(
        height: 160,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.secondary.color,
          borderRadius: BorderRadius.circular(theme.radius * 1.35),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(
              Icons.photo_rounded,
              size: 48,
              color: colors.secondary.foreground,
            ),
            Text(
              'Hold here, or right-click',
              style: theme.text(
                weight: FontWeight.w700,
                color: colors.secondary.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Search extends StatelessWidget {
  const _Search();

  @override
  Widget build(BuildContext context) => SquishCard(
    child: SquishButton(
      variant: SquishButtonVariant.secondary,
      leading: const Icon(Icons.search_rounded),
      onPressed: () async {
        final page = await showSquishSearch(
          context: context,
          placeholder: 'Where do you want to go?',
          options: const [
            SquishOption(
              value: 'Profile',
              label: 'Profile',
              leading: Icon(Icons.person_rounded),
            ),
            SquishOption(
              value: 'Friends',
              label: 'Friends',
              leading: Icon(Icons.group_rounded),
            ),
            SquishOption(
              value: 'Lessons',
              label: 'Lessons',
              description: 'Words, stories and sounds',
              leading: Icon(Icons.school_rounded),
            ),
            SquishOption(
              value: 'Settings',
              label: 'Settings',
              description: 'Reminders and language',
              leading: Icon(Icons.settings_rounded),
            ),
          ],
        );
        if (page != null && context.mounted) {
          showSquishToast(context, title: 'Off to $page');
        }
      },
      child: const Text('Search'),
    ),
  );
}

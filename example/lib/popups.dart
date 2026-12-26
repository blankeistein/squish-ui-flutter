import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';
import 'hints.dart';

/// Everything that opens above the page.
const popupsPage = [
  PageTitle('Dialog'),
  _Dialogs(),
  PageTitle('Dropdown menu'),
  _Menus(),
  PageTitle('Bottom sheet'),
  _Sheets(),
  ...hintParts,
  PageTitle('Toast'),
  _Toasts(),
  PageTitle('Tour'),
  _Around(),
  PageTitle('Date picker'),
  _Dates(),
  PageTitle('Time picker'),
  _Times(),
  PageTitle('Calendar'),
  _Month(),
];

class _Dialogs extends StatefulWidget {
  const _Dialogs();

  @override
  State<_Dialogs> createState() => _DialogsState();
}

class _DialogsState extends State<_Dialogs> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    _name.clear();
    final name = await showSquishDialog<String>(
      context,
      builder: (context) => SquishDialog(
        title: 'New list',
        description: 'Give it a name that you will recognise later.',
        actions: [
          SquishButton(
            variant: SquishButtonVariant.outline,
            onPressed: () => Navigator.pop(context),
            child: const Text('Not now'),
          ),
          SquishButton(
            onPressed: () => Navigator.pop(context, _name.text.trim()),
            child: const Text('Create'),
          ),
        ],
        child: SquishInput(
          label: 'Name',
          placeholder: 'Groceries',
          controller: _name,
          autofocus: true,
          onSubmitted: (text) => Navigator.pop(context, text.trim()),
        ),
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    showSquishToast(
      context,
      title: 'List created',
      description: name,
      type: SquishToastType.success,
    );
  }

  Future<void> _delete() async {
    final sure = await showSquishConfirm(
      context,
      icon: const Icon(Icons.delete_rounded),
      title: 'Delete this photo?',
      description: 'It also disappears from your albums.',
      confirm: 'Delete',
      cancel: 'Keep it',
      destructive: true,
    );
    if (!sure || !mounted) return;
    showSquishToast(
      context,
      title: 'Photo deleted',
      action: 'Undo',
      onAction: () {},
    );
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      SquishButton(onPressed: _create, child: const Text('New list')),
      SquishButton(
        variant: SquishButtonVariant.destructive,
        onPressed: _delete,
        child: const Text('Delete photo'),
      ),
    ],
  );
}

class _Menus extends StatefulWidget {
  const _Menus();

  @override
  State<_Menus> createState() => _MenusState();
}

class _MenusState extends State<_Menus> {
  String _sort = 'new';
  bool _names = true;
  bool _places = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('Holiday photos'),
    description: Text(
      [
        _sort == 'new' ? 'Newest first' : 'Oldest first',
        if (_names) 'with names',
        if (_places) 'with places',
      ].join(', '),
    ),
    action: SquishMenu(
      title: 'Holiday photos',
      items: [
        SquishMenuItem(
          label: 'Share',
          leading: const Icon(Icons.ios_share_rounded),
          onPressed: () => showSquishToast(context, title: 'Link copied'),
        ),
        SquishMenuItem(
          label: 'Rename',
          leading: const Icon(Icons.edit_rounded),
          onPressed: () => showSquishToast(context, title: 'Renamed'),
        ),
        const SquishMenuItem(
          label: 'Download',
          leading: Icon(Icons.download_rounded),
          onPressed: null,
        ),
        const SquishMenuDivider(),
        SquishMenuItem(
          label: 'Delete',
          leading: const Icon(Icons.delete_rounded),
          destructive: true,
          onPressed: () => showSquishToast(
            context,
            title: 'Photos deleted',
            action: 'Undo',
            onAction: () {},
          ),
        ),
      ],
      builder: (context, show, open) => SquishButton.icon(
        size: SquishButtonSize.small,
        variant: SquishButtonVariant.outline,
        icon: const Icon(Icons.more_horiz_rounded),
        semanticLabel: 'More',
        latched: open,
        onPressed: show,
      ),
    ),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: SquishMenu(
        title: 'View',
        items: [
          const SquishMenuLabel('Sort'),
          SquishMenuChoice(
            value: _sort,
            onChanged: (sort) => setState(() => _sort = sort),
            options: const [
              SquishOption(value: 'new', label: 'Newest first'),
              SquishOption(value: 'old', label: 'Oldest first'),
            ],
          ),
          const SquishMenuDivider(),
          const SquishMenuLabel('Show'),
          SquishMenuCheck(
            label: 'Names',
            value: _names,
            onChanged: (names) => setState(() => _names = names),
          ),
          SquishMenuCheck(
            label: 'Places',
            value: _places,
            onChanged: (places) => setState(() => _places = places),
          ),
        ],
        builder: (context, show, open) => SquishButton(
          variant: SquishButtonVariant.secondary,
          trailing: const Icon(Icons.expand_more_rounded),
          latched: open,
          onPressed: show,
          child: const Text('View'),
        ),
      ),
    ),
  );
}

class _Sheets extends StatelessWidget {
  const _Sheets();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      SquishButton(
        variant: SquishButtonVariant.pop,
        onPressed: () => showSquishSheet<void>(
          context,
          builder: (context) => SquishSheet(
            title: 'Oat latte',
            description: 'Ready in 6 minutes at Jalan Braga 12.',
            actions: [
              SquishButton(
                size: SquishButtonSize.large,
                onPressed: () => Navigator.pop(context),
                child: const Text('Order for Rp38.000'),
              ),
            ],
            child: const _Extras(),
          ),
        ),
        child: const Text('Order coffee'),
      ),
      SquishButton(
        variant: SquishButtonVariant.outline,
        onPressed: () => showSquishSheet<void>(
          context,
          semanticLabel: 'Songs',
          builder: (context) => ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
            itemCount: 40,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Song ${index + 1}',
                style: SquishTheme.of(context).text(weight: FontWeight.w700),
              ),
            ),
          ),
        ),
        child: const Text('Long list'),
      ),
    ],
  );
}

class _Extras extends StatefulWidget {
  const _Extras();

  @override
  State<_Extras> createState() => _ExtrasState();
}

class _ExtrasState extends State<_Extras> {
  String _size = 'medium';
  bool _sugar = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 20,
    children: [
      SquishTabs(
        value: _size,
        onChanged: (size) => setState(() => _size = size),
        expand: true,
        semanticLabel: 'Size',
        options: const [
          SquishOption(value: 'small', label: 'Small'),
          SquishOption(value: 'medium', label: 'Medium'),
          SquishOption(value: 'large', label: 'Large'),
        ],
      ),
      SquishSwitch(
        value: _sugar,
        onChanged: (sugar) => setState(() => _sugar = sugar),
        label: 'Palm sugar',
      ),
    ],
  );
}

class _Toasts extends StatelessWidget {
  const _Toasts();

  Future<void> _send(BuildContext context) async {
    final toast = showSquishToast(
      context,
      title: 'Sending…',
      type: SquishToastType.loading,
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    toast.update(
      title: 'Sent',
      description: 'Sari can read it now.',
      type: SquishToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      for (final (type, name, title, description) in const [
        (
          SquishToastType.success,
          'Success',
          'Changes saved',
          'Everyone in the team sees them.',
        ),
        (SquishToastType.info, 'Info', 'A new version is ready', null),
        (
          SquishToastType.warning,
          'Warning',
          'Almost full',
          'You have 200 MB left.',
        ),
        (
          SquishToastType.error,
          'Error',
          'That did not work',
          'Check your connection and try again.',
        ),
      ])
        SquishButton(
          variant: SquishButtonVariant.outline,
          onPressed: () => showSquishToast(
            context,
            title: title,
            description: description,
            type: type,
          ),
          child: Text(name),
        ),
      SquishButton(
        variant: SquishButtonVariant.secondary,
        onPressed: () => _send(context),
        child: const Text('Send'),
      ),
    ],
  );
}

class _Dates extends StatefulWidget {
  const _Dates();

  @override
  State<_Dates> createState() => _DatesState();
}

class _DatesState extends State<_Dates> {
  DateTime? _birthday;
  SquishDateRange? _trip;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      spacing: 20,
      children: [
        SquishDatePicker(
          label: 'Birthday',
          value: _birthday,
          lastDay: DateTime.now(),
          onChanged: (day) => setState(() => _birthday = day),
        ),
        SquishDatePicker.range(
          label: 'Trip',
          helper: 'Tap the first day, then the last.',
          value: _trip,
          firstDay: DateTime.now(),
          onChanged: (trip) => setState(() => _trip = trip),
        ),
        const SquishDatePicker(label: 'Disabled', onChanged: null),
      ],
    ),
  );
}

class _Month extends StatefulWidget {
  const _Month();

  @override
  State<_Month> createState() => _MonthState();
}

class _MonthState extends State<_Month> {
  DateTime _day = DateTime.now();

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Center(
      child: SquishCalendar(
        value: _day,
        onChanged: (day) => setState(() => _day = day),
      ),
    ),
  );
}

class _Times extends StatefulWidget {
  const _Times();

  @override
  State<_Times> createState() => _TimesState();
}

class _TimesState extends State<_Times> {
  SquishTime? _alarm = const SquishTime(7, 30);
  SquishTime? _train;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      spacing: 20,
      children: [
        SquishTimePicker(
          label: 'Wake me at',
          value: _alarm,
          onChanged: (time) => setState(() => _alarm = time),
        ),
        SquishTimePicker(
          label: 'Train',
          helper: 'With every minute, and 24 hours.',
          value: _train,
          minuteStep: 1,
          hour24: true,
          startAt: const SquishTime(18),
          onChanged: (time) => setState(() => _train = time),
        ),
      ],
    ),
  );
}

class _Around extends StatefulWidget {
  const _Around();

  @override
  State<_Around> createState() => _AroundState();
}

class _AroundState extends State<_Around> {
  final _streak = GlobalKey();
  final _friends = GlobalKey();
  final _lesson = GlobalKey();

  Future<void> _start() async {
    final radius = SquishTheme.of(context).radius;
    final finished = await showSquishTour(
      context,
      steps: [
        const SquishTourStep(
          title: 'Welcome!',
          description: 'Three things to know before you start.',
        ),
        SquishTourStep(
          target: _streak,
          title: 'Your streak',
          description: 'Come back every day to keep the flame lit.',
          radius: radius * 0.6,
        ),
        SquishTourStep(
          target: _friends,
          title: 'Your friends',
          description: 'See what they learn, and cheer them on.',
          radius: 24,
        ),
        SquishTourStep(
          target: _lesson,
          title: 'Your next lesson',
          description: 'It takes about five minutes.',
          side: SquishTourSide.above,
        ),
      ],
    );
    if (finished && mounted) showSquishConfetti(context);
  }

  @override
  Widget build(BuildContext context) => SquishCard(
    footer: SquishButton(
      variant: SquishButtonVariant.outline,
      onPressed: _start,
      child: const Text('Show me around'),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              key: _streak,
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const SquishFlame(size: 32),
                Text(
                  '12',
                  style: SquishTheme.of(context)
                      .text(size: 20, lineHeight: 28, weight: FontWeight.w900),
                ),
              ],
            ),
            SquishAvatarGroup(
              key: _friends,
              semanticLabel: 'Friends',
              avatars: const [
                SquishAvatar(name: 'Cleo', image: AssetImage('assets/cat.png')),
                SquishAvatar(
                  name: 'Finn',
                  image: AssetImage('assets/frog.png'),
                ),
                SquishAvatar(
                  name: 'Bruno',
                  image: AssetImage('assets/bear.png'),
                ),
              ],
            ),
          ],
        ),
        SquishButton(
          key: _lesson,
          size: SquishButtonSize.large,
          onPressed: () {},
          leading: const Icon(Icons.play_arrow_rounded),
          child: const Text('Go on learning'),
        ),
      ],
    ),
  );
}

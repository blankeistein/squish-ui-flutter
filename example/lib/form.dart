import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'choices.dart';

/// Everything on the form page of the gallery.
const formPage = [
  PageTitle('Input'),
  _SignUp(),
  PageTitle('Select'),
  _Trip(),
  PageTitle('Radio cards'),
  _Plan(),
  ...choiceParts,
  PageTitle('Checkbox'),
  _Packing(),
  PageTitle('Switch'),
  _Settings(),
  PageTitle('Slider'),
  _Sound(),
  PageTitle('Number field'),
  _Amounts(),
  PageTitle('Rating'),
  _Review(),
  PageTitle('File upload'),
  _Files(),
  PageTitle('Color picker'),
  _Paint(),
  PageTitle('Sortable list'),
  _Plans(),
  PageTitle('Tabs'),
  _Menu(),
];

/// The name of a part of the gallery.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 36, bottom: 16),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: SquishTheme.of(context)
            .text(size: 22, lineHeight: 28, weight: FontWeight.w800),
      ),
    ),
  );
}

class _SignUp extends StatefulWidget {
  const _SignUp();

  @override
  State<_SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<_SignUp> {
  final _email = TextEditingController(text: 'sari@kopi');
  bool _checked = true;
  bool _hidden = true;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool get _valid => RegExp(r'^\S+@\S+\.\S+$').hasMatch(_email.text);

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        const SquishInput(
          label: 'Name',
          placeholder: 'What should we call you?',
          leading: Icon(Icons.person_rounded),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: [AutofillHints.name],
        ),
        SquishInput(
          controller: _email,
          label: 'Email',
          placeholder: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          error: _checked && !_valid ? 'Add the part after the dot.' : null,
          onChanged: (_) => setState(() => _checked = _checked && !_valid),
        ),
        SquishInput(
          label: 'Password',
          helper: 'At least 8 characters.',
          obscureText: _hidden,
          autocorrect: false,
          enableSuggestions: false,
          trailing: SquishButton.icon(
            variant: SquishButtonVariant.ghost,
            size: SquishButtonSize.small,
            onPressed: () => setState(() => _hidden = !_hidden),
            icon: Icon(
              _hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            ),
            semanticLabel: _hidden ? 'Show password' : 'Hide password',
          ),
        ),
        const SquishInput(
          label: 'About you',
          placeholder: 'It grows while you type',
          minLines: 3,
          maxLines: 6,
        ),
        SquishButton(
          onPressed: () => setState(() => _checked = true),
          child: const Text('Create account'),
        ),
      ],
    ),
  );
}

class _Trip extends StatefulWidget {
  const _Trip();

  @override
  State<_Trip> createState() => _TripState();
}

class _TripState extends State<_Trip> {
  String? _by;
  int _people = 2;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 20,
    children: [
      SquishSelect<String>(
        label: 'How do you travel?',
        placeholder: 'Choose one',
        value: _by,
        onChanged: (value) => setState(() => _by = value),
        options: const [
          SquishOption(
            value: 'train',
            label: 'Train',
            leading: Icon(Icons.train_rounded),
          ),
          SquishOption(
            value: 'bus',
            label: 'Bus',
            leading: Icon(Icons.directions_bus_rounded),
          ),
          SquishOption(
            value: 'boat',
            label: 'Boat',
            description: 'Only in summer',
            leading: Icon(Icons.directions_boat_rounded),
            enabled: false,
          ),
          SquishOption(
            value: 'bike',
            label: 'Bike',
            leading: Icon(Icons.pedal_bike_rounded),
          ),
        ],
      ),
      SquishSelect(
        label: 'People',
        value: _people,
        onChanged: (value) => setState(() => _people = value),
        options: [
          for (var i = 1; i <= 20; i++)
            SquishOption(value: i, label: i == 1 ? 'Just me' : '$i people'),
        ],
      ),
    ],
  );
}

class _Plan extends StatefulWidget {
  const _Plan();

  @override
  State<_Plan> createState() => _PlanState();
}

class _PlanState extends State<_Plan> {
  String _plan = 'small';

  @override
  Widget build(BuildContext context) => SquishRadioCards(
    semanticLabel: 'Box size',
    value: _plan,
    onChanged: (value) => setState(() => _plan = value),
    options: const [
      SquishOption(
        value: 'small',
        label: 'Small box',
        description: 'Fruit for two, every week',
        leading: Icon(Icons.shopping_basket_rounded),
      ),
      SquishOption(
        value: 'large',
        label: 'Large box',
        description: 'Fruit and vegetables for four',
        leading: Icon(Icons.shopping_bag_rounded),
      ),
      SquishOption(
        value: 'none',
        label: 'Not this week',
        leading: Icon(Icons.beach_access_rounded),
      ),
    ],
  );
}

class _Packing extends StatefulWidget {
  const _Packing();

  @override
  State<_Packing> createState() => _PackingState();
}

class _PackingState extends State<_Packing> {
  static const _things = ['Tent', 'Sleeping bag', 'Torch'];
  final _packed = {'Tent'};
  bool _terms = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        SquishCheckbox(
          label: 'Everything',
          value: _packed.isEmpty
              ? false
              : _packed.length == _things.length
              ? true
              : null,
          onChanged: (value) => setState(() {
            _packed.clear();
            if (value) _packed.addAll(_things);
          }),
        ),
        for (final thing in _things)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 28),
            child: SquishCheckbox(
              label: thing,
              value: _packed.contains(thing),
              onChanged: (value) => setState(
                () => value ? _packed.add(thing) : _packed.remove(thing),
              ),
            ),
          ),
        const SizedBox(height: 8),
        SquishCheckbox(
          label: 'I will leave the place clean',
          description: 'Take your rubbish home.',
          value: _terms,
          onChanged: (value) => setState(() => _terms = value),
          error: _terms ? null : 'Tick this to go on.',
        ),
      ],
    ),
  );
}

class _Settings extends StatefulWidget {
  const _Settings();

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  bool _reminders = true;
  bool _sounds = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      spacing: 8,
      children: [
        SquishSwitch(
          label: 'Reminders',
          description: 'Every evening at 19:00',
          value: _reminders,
          onChanged: (value) => setState(() => _reminders = value),
        ),
        SquishSwitch(
          label: 'Sounds',
          value: _sounds,
          onChanged: (value) => setState(() => _sounds = value),
        ),
        const SquishSwitch(label: 'Beta', value: false, onChanged: null),
      ],
    ),
  );
}

class _Sound extends StatefulWidget {
  const _Sound();

  @override
  State<_Sound> createState() => _SoundState();
}

class _SoundState extends State<_Sound> {
  double _volume = 0.6;
  double _minutes = 15;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      spacing: 12,
      children: [
        SquishSlider(
          label: 'Volume',
          showValue: true,
          value: _volume,
          onChanged: (value) => setState(() => _volume = value),
        ),
        SquishSlider(
          label: 'Daily goal',
          showValue: true,
          value: _minutes,
          min: 5,
          max: 60,
          step: 5,
          format: (value) => '${value.round()} minutes',
          onChanged: (value) => setState(() => _minutes = value),
        ),
        const SquishSlider(label: 'Disabled', value: 0.3, onChanged: null),
      ],
    ),
  );
}

class _Menu extends StatefulWidget {
  const _Menu();

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  String _drink = 'Coffee';
  String _time = 'Morning';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 20,
    children: [
      SquishTabs(
        semanticLabel: 'Drinks',
        value: _drink,
        onChanged: (value) => setState(() => _drink = value),
        options: const [
          SquishOption(
            value: 'Coffee',
            label: 'Coffee',
            leading: Icon(Icons.coffee_rounded),
          ),
          SquishOption(value: 'Tea', label: 'Tea'),
          SquishOption(value: 'Juice', label: 'Juice'),
          SquishOption(value: 'Water', label: 'Water'),
        ],
      ),
      SquishTabs(
        semanticLabel: 'Time of day',
        variant: SquishTabsVariant.line,
        value: _time,
        onChanged: (value) => setState(() => _time = value),
        options: const [
          SquishOption(value: 'Morning', label: 'Morning'),
          SquishOption(value: 'Noon', label: 'Noon'),
          SquishOption(value: 'Night', label: 'Night', enabled: false),
        ],
      ),
      Text(
        '$_drink in the ${_time.toLowerCase()}',
        style: SquishTheme.of(context).text(),
      ),
    ],
  );
}

class _Amounts extends StatefulWidget {
  const _Amounts();

  @override
  State<_Amounts> createState() => _AmountsState();
}

class _AmountsState extends State<_Amounts> {
  int _cookies = 6;
  double _weight = 1.5;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 32,
    runSpacing: 20,
    children: [
      IntrinsicWidth(
        child: SquishNumberField(
          label: 'Cookies',
          helper: 'Hold a key to go faster',
          value: _cookies,
          min: 1,
          max: 99,
          onChanged: (value) => setState(() => _cookies = value),
        ),
      ),
      IntrinsicWidth(
        child: SquishNumberField(
          label: 'Flour',
          value: _weight,
          min: 0,
          max: 10,
          step: 0.25,
          size: SquishButtonSize.large,
          variant: SquishButtonVariant.outline,
          fieldWidth: 128,
          format: (value) => '$value kg',
          onChanged: (value) => setState(() => _weight = value),
        ),
      ),
    ],
  );
}

class _Review extends StatefulWidget {
  const _Review();

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  double _stars = 3;
  double _hearts = 2.5;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 20,
    children: [
      SquishRating(
        label: 'How was the pie?',
        value: _stars,
        onChanged: (value) => setState(() => _stars = value),
      ),
      SquishRating(
        label: 'With halves',
        value: _hearts,
        step: 0.5,
        icon: SquishRatingIcon.heart,
        onChanged: (value) => setState(() => _hearts = value),
      ),
      Row(
        spacing: 10,
        children: [
          const SquishRating.readOnly(value: 4.3, semanticLabel: 'Average'),
          Flexible(
            child: Text(
              '4.3 from 128 people',
              style: SquishTheme.of(context).text(
                size: 14,
                lineHeight: 20,
                color: SquishTheme.of(context).colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _Files extends StatefulWidget {
  const _Files();

  @override
  State<_Files> createState() => _FilesState();
}

class _FilesState extends State<_Files> {
  static const _names = ['pie-crust.pdf', 'oven-times.pdf', 'shopping.txt'];

  /// How far the made-up uploads are, by name.
  final _progress = <String, double>{};
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _add() {
    final next = _names.where((name) => !_progress.containsKey(name));
    if (next.isEmpty) return;
    setState(() => _progress[next.first] = 0);
    _timer ??= Timer.periodic(const Duration(milliseconds: 250), (timer) {
      setState(
        () => _progress.updateAll((_, at) => (at + 0.09).clamp(0.0, 1.0)),
      );
      if (_progress.values.every((at) => at == 1)) {
        timer.cancel();
        _timer = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      SquishFileUpload(
        title: 'Add your recipes',
        description: 'This one adds sample files',
        onPressed: _progress.length < _names.length ? _add : null,
      ),
      for (final MapEntry(key: name, value: progress) in _progress.entries)
        SquishFileItem(
          key: ValueKey(name),
          name: name,
          bytes: 48000 * name.length,
          progress: progress,
          onRemove: () => setState(() => _progress.remove(name)),
        ),
      const SquishFileItem(
        name: 'cinnamon-buns.mov',
        error: 'Too big. Keep it under 5 MB.',
      ),
    ],
  );
}

class _Paint extends StatefulWidget {
  const _Paint();

  @override
  State<_Paint> createState() => _PaintState();
}

class _PaintState extends State<_Paint> {
  static const _notes = [
    SquishOption(value: Color(0xfffff3b0), label: 'Lemon'),
    SquishOption(value: Color(0xffffc9de), label: 'Candy'),
    SquishOption(value: Color(0xffc9e4ff), label: 'Sky'),
    SquishOption(value: Color(0xffc8f2d4), label: 'Pear'),
    SquishOption(value: Color(0xffdccfff), label: 'Lilac'),
    SquishOption(value: Color(0xffffd9b8), label: 'Peach'),
  ];

  Color? _wall = const Color(0xff1fbf8f);
  Color? _note;
  Color _star = const Color(0xffff6b2c);

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      spacing: 20,
      children: [
        SquishColorPicker(
          label: 'Bedroom wall',
          value: _wall,
          onChanged: (color) => setState(() => _wall = color),
        ),
        SquishColorPicker(
          label: 'Sticky note',
          helper: 'With ready-made colours of its own.',
          value: _note,
          presets: _notes,
          onChanged: (color) => setState(() => _note = color),
        ),
        Row(
          spacing: 16,
          children: [
            SquishColorPicker.swatch(
              semanticLabel: 'Colour of the star',
              value: _star,
              onChanged: (color) => setState(() => _star = color),
            ),
            Icon(Icons.star_rounded, size: 64, color: _star),
          ],
        ),
      ],
    ),
  );
}

class _Plans extends StatefulWidget {
  const _Plans();

  @override
  State<_Plans> createState() => _PlansState();
}

class _PlansState extends State<_Plans> {
  List<String> _tasks = const [
    'Water the plants',
    'Bake bread',
    'Call grandma',
    'Read a chapter',
  ];

  static const _icons = {
    'Water the plants': Icons.water_drop_rounded,
    'Bake bread': Icons.bakery_dining_rounded,
    'Call grandma': Icons.call_rounded,
    'Read a chapter': Icons.menu_book_rounded,
  };

  @override
  Widget build(BuildContext context) => SquishSortableList(
    semanticLabel: 'Today',
    value: _tasks,
    onChanged: (tasks) => setState(() => _tasks = tasks),
    label: (task) => task,
    builder: (context, task) => Row(
      spacing: 12,
      children: [
        Expanded(child: Text(task)),
        Icon(_icons[task], color: SquishTheme.of(context).colors.primary.color),
      ],
    ),
  );
}

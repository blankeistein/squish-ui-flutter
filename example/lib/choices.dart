import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// More ways to choose something, or to fill something in.
const choiceParts = [
  PageTitle('Radio group'),
  _Often(),
  PageTitle('Combobox'),
  _City(),
  PageTitle('Multi-select'),
  _Allergies(),
  PageTitle('Code'),
  _Code(),
  PageTitle('Toggle group'),
  _Days(),
  PageTitle('Button group'),
  _Bars(),
  PageTitle('Questionnaire'),
  _Cookbook(),
];

class _Often extends StatefulWidget {
  const _Often();

  @override
  State<_Often> createState() => _OftenState();
}

class _OftenState extends State<_Often> {
  int _days = 1;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: SquishRadioGroup(
      label: 'When do we remind you?',
      value: _days,
      onChanged: (value) => setState(() => _days = value),
      options: const [
        SquishOption(value: 1, label: 'Every day'),
        SquishOption(
          value: 7,
          label: 'Every week',
          description: 'On Monday morning',
        ),
        SquishOption(value: 0, label: 'Never'),
      ],
    ),
  );
}

class _Allergies extends StatefulWidget {
  const _Allergies();

  @override
  State<_Allergies> createState() => _AllergiesState();
}

class _AllergiesState extends State<_Allergies> {
  List<String> _values = ['Nuts', 'Milk'];

  @override
  Widget build(BuildContext context) => SquishCard(
    child: SquishMultiSelect(
      label: 'What do you leave out?',
      placeholder: 'Choose a few',
      searchPlaceholder: 'Search a food',
      helper: 'Up to five.',
      max: 5,
      values: _values,
      onChanged: (values) => setState(() => _values = values),
      options: [
        for (final food in const [
          'Celery',
          'Eggs',
          'Fish',
          'Gluten',
          'Milk',
          'Mustard',
          'Nuts',
          'Peanuts',
          'Prawns',
          'Sesame',
          'Soy',
        ])
          SquishOption(value: food, label: food),
      ],
    ),
  );
}

class _Cookbook extends StatefulWidget {
  const _Cookbook();

  @override
  State<_Cookbook> createState() => _CookbookState();
}

class _CookbookState extends State<_Cookbook> {
  SquishAnswers? _answers;

  static const _questions = [
    SquishQuestion(
      id: 'goal',
      title: 'What do you want to cook?',
      description: 'We start with recipes for this.',
      options: [
        SquishOption(
          value: 'fast',
          label: 'Quick dinners',
          description: 'On the table in 20 minutes',
          leading: Icon(Icons.bolt_rounded),
        ),
        SquishOption(
          value: 'baking',
          label: 'Bread and cakes',
          description: 'For slow weekends',
          leading: Icon(Icons.bakery_dining_rounded),
        ),
        SquishOption(
          value: 'guests',
          label: 'Food for friends',
          description: 'Big pans, easy to share',
          leading: Icon(Icons.groups_rounded),
        ),
      ],
    ),
    SquishQuestion(
      id: 'kitchen',
      title: 'What is in your kitchen?',
      description: 'Choose as many as you like.',
      multiple: true,
      required: false,
      options: [
        SquishOption(value: 'oven', label: 'An oven'),
        SquishOption(value: 'blender', label: 'A blender'),
        SquishOption(value: 'rice', label: 'A rice cooker'),
      ],
    ),
    SquishQuestion.text(
      id: 'name',
      title: 'What do we call you?',
      placeholder: 'Your name',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final answers = _answers;
    if (answers != null) {
      return SquishEmpty(
        icon: const Icon(Icons.menu_book_rounded),
        title: 'Your cookbook is ready, ${answers['name']!.first}',
        actions: [
          SquishButton(
            onPressed: () => setState(() => _answers = null),
            child: const Text('Start again'),
          ),
        ],
      );
    }
    return SquishCard(
      child: SquishQuestionnaire(
        questions: _questions,
        onDone: (answers) => setState(() => _answers = answers),
      ),
    );
  }
}

class _City extends StatefulWidget {
  const _City();

  @override
  State<_City> createState() => _CityState();
}

class _CityState extends State<_City> {
  static const _cities = [
    ('Ambon', 'Maluku'),
    ('Balikpapan', 'East Kalimantan'),
    ('Bandung', 'West Java'),
    ('Denpasar', 'Bali'),
    ('Jakarta', 'Java'),
    ('Jayapura', 'Papua'),
    ('Makassar', 'South Sulawesi'),
    ('Malang', 'East Java'),
    ('Medan', 'North Sumatra'),
    ('Padang', 'West Sumatra'),
    ('Pontianak', 'West Kalimantan'),
    ('Semarang', 'Central Java'),
    ('Surabaya', 'East Java'),
    ('Yogyakarta', 'Java'),
  ];

  String? _city;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: SquishCombobox(
      label: 'City',
      placeholder: 'Choose your city',
      searchPlaceholder: 'Search a city',
      value: _city,
      onChanged: (value) => setState(() => _city = value),
      options: [
        for (final (name, province) in _cities)
          SquishOption(value: name, label: name, description: province),
      ],
    ),
  );
}

class _Code extends StatefulWidget {
  const _Code();

  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  String _code = '';

  @override
  Widget build(BuildContext context) {
    final full = _code.length == 6;
    final right = _code == '123456';
    return SquishCard(
      child: SquishInputOtp(
        label: 'Your code',
        groups: const [3, 3],
        helper: right ? 'That is right!' : 'It is 123456 here.',
        error: full && !right ? 'That is not the code.' : null,
        onChanged: (code) => setState(() => _code = code),
      ),
    );
  }
}

class _Days extends StatefulWidget {
  const _Days();

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> {
  Set<String> _days = {'Mo', 'We', 'Fr'};
  Set<String> _align = {'Left'};
  bool _bold = true;

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        SquishToggleGroup(
          semanticLabel: 'Days',
          values: _days,
          multiple: true,
          onChanged: (values) => setState(() => _days = values),
          options: [
            for (final day in ['Mo', 'Tu', 'We', 'Th', 'Fr'])
              SquishOption(value: day, label: day),
          ],
        ),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            SquishToggleGroup(
              semanticLabel: 'Alignment',
              values: _align,
              required: true,
              joined: true,
              onlyIcons: true,
              onChanged: (values) => setState(() => _align = values),
              options: const [
                SquishOption(
                  value: 'Left',
                  label: 'Left',
                  leading: Icon(Icons.format_align_left_rounded),
                ),
                SquishOption(
                  value: 'Middle',
                  label: 'Middle',
                  leading: Icon(Icons.format_align_center_rounded),
                ),
                SquishOption(
                  value: 'Right',
                  label: 'Right',
                  leading: Icon(Icons.format_align_right_rounded),
                ),
              ],
            ),
            SquishToggle(
              value: _bold,
              onChanged: (value) => setState(() => _bold = value),
              icon: const Icon(Icons.format_bold_rounded),
              semanticLabel: 'Bold',
            ),
          ],
        ),
      ],
    ),
  );
}

class _Bars extends StatelessWidget {
  const _Bars();

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        SquishButtonGroup(
          semanticLabel: 'Save',
          children: [
            SquishButton(
              onPressed: () {},
              leading: const Icon(Icons.save_rounded),
              child: const Text('Save'),
            ),
            SquishMenu(
              items: [
                SquishMenuItem(label: 'Save a copy', onPressed: () {}),
                SquishMenuItem(label: 'Save as a picture', onPressed: () {}),
              ],
              builder: (context, show, open) => SquishButton.icon(
                onPressed: show,
                latched: open,
                icon: const Icon(Icons.expand_more_rounded),
                semanticLabel: 'More ways to save',
              ),
            ),
          ],
        ),
        SquishButtonGroup(
          children: [
            for (final (icon, name) in [
              (Icons.undo_rounded, 'Undo'),
              (Icons.redo_rounded, 'Redo'),
              (Icons.delete_rounded, 'Clear'),
            ])
              SquishButton.icon(
                variant: SquishButtonVariant.outline,
                onPressed: () {},
                icon: Icon(icon),
                semanticLabel: name,
              ),
          ],
        ),
      ],
    ),
  );
}

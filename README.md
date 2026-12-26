# Squish UI for Flutter

Playful Flutter widgets with real depth. Every control drops the moment you touch
it and springs back when you let go. One seed colour makes the whole theme.

<img src="https://raw.githubusercontent.com/blankeistein/squish-ui-flutter/main/doc/gallery.png" alt="The gallery app in four colours: buttons, a winding path of levels, a time picker that came up from the bottom, and a leaderboard" width="830">

This is the Flutter version of [Squish UI](https://github.com/blankeistein/squish-ui)
for the web. See what is new in the [changelog](CHANGELOG.md).

## Install

```sh
flutter pub add squish_ui
```

Or take the latest code from GitHub:

```sh
flutter pub add squish_ui --git-url https://github.com/blankeistein/squish-ui-flutter.git
```

You need Flutter 3.32 or newer.

## Use

Put a `SquishTheme` in the `builder` of your app, so every screen and dialog gets
it:

```dart
import 'package:squish_ui/squish_ui.dart';

MaterialApp(
  builder: (context, child) => SquishTheme(
    data: SquishThemeData.fromSeed(
      seed: const Color(0xff2f6bff),
      brightness: MediaQuery.platformBrightnessOf(context),
    ),
    child: child!,
  ),
  home: const Home(),
)
```

Then use the widgets anywhere. They work with Material, with Cupertino, or with
neither.

```dart
SquishCard(
  title: const Text('Reading goal'),
  description: const Text('9 of 12 books'),
  footer: SquishButton(onPressed: finish, child: const Text('Finish a book')),
  child: const SquishProgress(value: 0.75),
)
```

## Widgets

| Widget | What it does |
| --- | --- |
| `SquishButton` | A keycap. `variant` is `primary`, `pop`, `secondary`, `outline`, `destructive` or `ghost`, and `size` is `small`, `medium` or `large`. |
| `SquishButton.icon` | A square keycap with only an icon. |
| `SquishButtonGroup` | Joins buttons that belong together into one bar. |
| `SquishToggle` | A key that is on or off, such as the one for bold text. |
| `SquishToggleGroup` | Keys of which one or, with `multiple`, a few are on. |
| `SquishCard` | A raised surface with a `title`, `description`, `action` and `footer`. With `onPressed` the whole card is a button. |
| `SquishItem` | A row with a picture, a text and something at the end, such as a setting. With `onPressed` it is a button. |
| `SquishItemGroup` | Puts those rows on one card, with lines between them. |
| `SquishAlert` | A message that stays on the page: info, success, warning or error. |
| `SquishEmpty` | What you see where there is nothing yet, with a button to change that. |
| `SquishTable` | Rows and columns on a card, with names to sort by. It scrolls sideways when it does not fit. |
| `SquishBarChart` | Bars side by side or `stacked`. Tap one to read its value. |
| `SquishLineChart` | Lines to see how something changes. |
| `SquishDonutChart` | A ring that shows the parts of a whole. |
| `SquishCarousel` | Slides to swipe through, with keys and dots. |
| `SquishSeparator` | A line between two parts, with a word in the middle if you like. |
| `SquishKeys` | Keys of a keyboard, such as those of a shortcut. |
| `SquishProgress` | A bar from 0 to 1. Without a value it keeps moving. |
| `SquishProgressRing` | A round one, with room for an icon, a number or a smaller ring in the middle. |
| `SquishStepper` | The steps of something longer, side by side or upright. With `onChanged` you can go back to the steps that are done. |
| `SquishSpinner` | Three hopping dots, as large as an icon. |
| `SquishSkeleton` | A soft shape in the place of something that is on its way. `.circle` is for a picture, `.text` for lines. |
| `SquishInput` | A field to type in, with a `label`, `placeholder`, `helper`, `error`, `leading` and `trailing`. |
| `SquishInputOtp` | A big box for every character of a code. It can be pasted, and phones fill it in. |
| `SquishCheckbox` | A tick, with a label that you can tap too. `null` is partly on. |
| `SquishSwitch` | On or off. Tap it or slide it. |
| `SquishRadioCards` | Big cards to choose one of. |
| `SquishRadioGroup` | The same with small round keys. |
| `SquishSelect` | Choose one of a list. It comes up from the bottom on a phone, and opens below the button on a larger screen. |
| `SquishCombobox` | The same for a long list, with a field to search in. |
| `SquishMultiSelect` | A few of a list, with a field to search in. What is chosen is on the button, with a cross to take it off. |
| `SquishSlider` | Any value between `min` and `max`, or in steps of `step`. |
| `SquishNumberField` | A number between a minus and a plus key. Hold a key and it runs, or type it. |
| `SquishRating` | Stars or hearts to press or slide over, also in halves. `.readOnly` only shows a value. |
| `SquishQuestionnaire` | One question at a time, with a bar that fills up. |
| `SquishFileUpload` | A big key to pick files with. |
| `SquishFileItem` | One file with its preview, size, upload and error. |
| `SquishSortableList` | Rows that you put in order, by dragging or with the arrow keys. |
| `SquishColorPicker` | Any colour, by dragging, typing or picking a ready-made one. `.swatch` is a square key in the colour itself. |
| `SquishColorPanel` | The same, but always open. |
| `SquishTabs` | Switches between parts of a screen. `variant` is `keycap` or `line`. |
| `SquishNavBar` | The main places of an app, at the bottom of the screen. The chosen icon has the main colour. |
| `SquishSidebar` | The places of an app next to the page. It is a drawer on a phone, and can shrink to only the icons on a larger screen. |
| `SquishPagination` | Goes to another page of a long list. It shows as many numbers as fit. |
| `SquishBreadcrumb` | The way from the start to the page you are on. With `max` the middle goes in a menu. |
| `SquishMenu` | A list of actions behind a button, with ticks and choices if you like. It comes up from the bottom on a phone. |
| `SquishContextMenu` | The same list for something you hold, or press with the right mouse button. |
| `SquishPopover` | A small card next to a button, or a sheet on a phone. |
| `SquishTooltip` | Names a button with only an icon, for a mouse, the keyboard or a finger that holds it. |
| `SquishAccordion` | Cards that open when you press them, such as questions and answers. |
| `SquishBadge` | A small label or number in one of seven looks. |
| `SquishAvatar` | A round picture, or initials when there is none. `status` adds a dot. |
| `SquishAvatarGroup` | Avatars that overlap. With `max` the last one counts the rest. |
| `SquishStreak` | Days in a row, with a flame and a week of ticks, snowflakes and crosses. |
| `SquishFlame` | Only the flame, for a small count in a header. |
| `SquishRewardChest` | A chest or a gift that wiggles until someone opens it. |
| `SquishRewardIcon` | An icon on a coin, for what is inside. |
| `SquishLessonPath` | Levels along a winding path. |
| `SquishLessonNode` | The key of a level: done, current with a ring and a bubble, or locked. |
| `SquishLessonHeader` | The banner above a part of the path. |
| `SquishLeaderboard` | Who is first, with medals. Rows glide when their order changes. |
| `SquishPodium` | The first three on their stands. |
| `SquishDatePicker` | A field that opens a calendar, for one day or with `.range` for a first and last day. |
| `SquishCalendar` | The calendar itself. Tap the month to jump to another month or year. |
| `SquishTimePicker` | A field that opens wheels for the hour and the minute. |
| `SquishAudioPlayer` | Play, jump, speed and repeat for a sound. `.small` is one row. |
| `SquishMessage` | What one person says in a chat, with their picture, name and the time. |
| `SquishBubble` | One bubble of it. With `onPressed` it is an answer to choose. |
| `SquishTypingBubble` | Hopping dots, while someone writes. |
| `SquishMessageList` | A whole conversation. It stays at the newest message, unless you are reading something older. |
| `showSquishDialog` | A dialog in the middle of the screen, with a `SquishDialog` in it. |
| `showSquishConfirm` | Asks a question, and gives `true` or `false`. |
| `showSquishSearch` | Asks where to go, with a field to search in. Good for Ctrl + K. |
| `showSquishSheet` | A sheet from the bottom that you can drag away, with a `SquishSheet` in it. |
| `showSquishToast` | A short message at the bottom. New ones stack on top. |
| `showSquishConfetti` | Confetti in the colours of the theme. |
| `showSquishTour` | Shows people around, one thing at a time, while the rest goes dark. |
| `SquishPressable` | The press itself, for controls of your own. |

The [gallery app](example) shows all of them.

### Forms

Every control works the same way: you keep the `value`, and `onChanged` gives you
the new one. Without `onChanged` it is disabled.

```dart
SquishInput(
  label: 'Email',
  placeholder: 'you@example.com',
  keyboardType: TextInputType.emailAddress,
  error: valid ? null : 'That is not an email address.',
  onChanged: (text) => setState(() => email = text),
)

SquishSelect(
  label: 'Language',
  placeholder: 'Choose a language',
  value: language,
  onChanged: (value) => setState(() => language = value),
  options: const [
    SquishOption(value: 'id', label: 'Bahasa Indonesia'),
    SquishOption(value: 'en', label: 'English'),
  ],
)
```

`SquishRadioCards` and `SquishTabs` take the same `SquishOption`s.

`SquishNumberField` counts in whole numbers for an `int`, and in decimals for a
`double`.

A code that someone got by message, and a long list to search in:

```dart
SquishInputOtp(
  groups: const [3, 3],
  error: wrong ? 'That is not the code.' : null,
  onCompleted: check,
)

SquishCombobox(
  label: 'City',
  placeholder: 'Choose your city',
  value: city,
  onChanged: (value) => setState(() => city = value),
  options: [
    for (final city in cities) SquishOption(value: city.id, label: city.name),
  ],
)
```

### Questions

`SquishQuestionnaire` asks one question at a time, for a quiz or for the first steps
in an app. Give a question a `check` to say what is wrong with an answer.

```dart
SquishQuestionnaire(
  questions: const [
    SquishQuestion(
      id: 'goal',
      title: 'What do you want to cook?',
      options: [
        SquishOption(value: 'fast', label: 'Quick dinners'),
        SquishOption(value: 'baking', label: 'Bread and cakes'),
      ],
    ),
    SquishQuestion(
      id: 'kitchen',
      title: 'What is in your kitchen?',
      multiple: true,
      required: false,
      options: [
        SquishOption(value: 'oven', label: 'An oven'),
        SquishOption(value: 'blender', label: 'A blender'),
      ],
    ),
    SquishQuestion.text(id: 'name', title: 'What do we call you?'),
  ],
  onDone: (answers) => save(answers['goal']!.first),
)
```

### Files

This package has no other packages in it, so it cannot open the files of a phone by
itself. Pick them with a package such as
[file_picker](https://pub.dev/packages/file_picker), and show each one with a
`SquishFileItem`.

```dart
SquishFileUpload(
  title: 'Add your recipes',
  description: 'Photos or PDFs, up to 5 MB each',
  onPressed: pickFiles,
)

SquishFileItem(
  name: 'pie.jpg',
  bytes: 1200000,
  progress: sent / total,
  onRemove: cancel,
)
```

### Rewards

The chest throws confetti when it opens. You keep `open`, so you can remember that
someone already had the reward.

```dart
SquishRewardChest(
  look: SquishRewardLook.gift,
  open: open,
  onOpen: () => setState(() => open = true),
  child: const Column(
    children: [
      SquishRewardIcon(Icon(Icons.diamond)),
      Text('+50 gems'),
    ],
  ),
)
```

For people who turned animations off, the chest opens at once, and the confetti
fades in and out without flying.

### Learning

```dart
SquishLessonPath(
  children: [
    SquishLessonNode(
      label: 'Greetings',
      state: SquishLessonState.done,
      onPressed: repeat,
    ),
    SquishLessonNode(
      label: 'Food',
      state: SquishLessonState.current,
      progress: 0.4,
      hint: 'Start',
      onPressed: start,
    ),
    const SquishLessonNode(label: 'Family'),
  ],
)
```

Between the levels there is room for something else too, such as a
`SquishRewardChest`.

### Sound

`SquishAudioPlayer` has the keys, and a package of your choice makes the sound.
This is how it goes with [just_audio](https://pub.dev/packages/just_audio), inside
a `StreamBuilder` on `player.positionStream`:

```dart
SquishAudioPlayer(
  title: 'Kitchen hop',
  playing: player.playing,
  loading: player.processingState == ProcessingState.buffering,
  position: player.position,
  duration: player.duration,
  onPlayingChanged: (play) => play ? player.play() : player.pause(),
  onSeek: player.seek,
)
```

### Charts

The colours come from the theme, and are easy to tell apart. Screen readers get
every value.

```dart
SquishBarChart(
  semanticLabel: 'Minutes a day',
  format: (value) => '${value.round()} min',
  labels: const ['Mon', 'Tue', 'Wed'],
  series: const [
    SquishSeries('Reading', [18, 32, 24]),
    SquishSeries('Listening', [10, 14, 30]),
  ],
)
```

### Chat

```dart
Column(
  spacing: 14,
  children: [
    const SquishMessage(
      avatar: SquishAvatar(name: 'Budi'),
      name: 'Budi',
      footer: '14:52',
      children: [
        SquishBubble(child: Text('The mangoes are ripe!')),
        SquishBubble(child: Text('Shall we make juice?')),
      ],
    ),
    SquishBubble(
      mine: true,
      onPressed: () => answer('Coming!'),
      child: const Text('Coming!'),
    ),
  ],
)
```

`SquishMessageList` starts at the newest message and stays there when more come in.
Whoever is reading something older is left in peace, and gets a button with the
number of new messages.

```dart
final list = SquishMessageListController();

Expanded(
  child: SquishMessageList(
    controller: list, // list.toEnd() after sending something
    onStart: hasOlder ? loadOlder : null,
    children: [
      for (final message in messages)
        SquishMessage(
          key: ValueKey(message.id),
          mine: message.mine,
          children: [SquishBubble(child: Text(message.text))],
        ),
    ],
  ),
)
```

### Sidebar

The places are the same as those of a `SquishNavBar`. Put a `SquishSidebarTrigger` at
the top of your page to open and close it.

```dart
SquishSidebar(
  value: page,
  onChanged: (value) => setState(() => page = value),
  groups: const [
    SquishSidebarGroup(
      label: 'Cooking',
      items: [
        SquishNavItem(value: 0, label: 'Recipes', icon: Icon(Icons.menu_book)),
        SquishNavItem(value: 1, label: 'Shopping', icon: Icon(Icons.list), badge: '4'),
      ],
    ),
  ],
  child: pages[page],
)
```

### Tour

Give the widgets that you want to show a `GlobalKey`.

```dart
final finished = await showSquishTour(
  context,
  steps: [
    const SquishTourStep(title: 'Welcome!'),
    SquishTourStep(
      target: streakKey,
      title: 'Your streak',
      description: 'Come back every day to keep the flame lit.',
    ),
  ],
);
```

### Pop-ups

Dialogs and sheets give what you pass to `Navigator.pop`.

```dart
final delete = await showSquishConfirm(
  context,
  title: 'Delete this photo?',
  confirm: 'Delete',
  cancel: 'Keep it',
  destructive: true,
);
```

A toast can change while it is on the screen.

```dart
final toast = showSquishToast(
  context,
  title: 'Sending…',
  type: SquishToastType.loading,
);
await send();
toast.update(title: 'Sent', type: SquishToastType.success);
```

They need a `Navigator`, which every `MaterialApp`, `CupertinoApp` and
`WidgetsApp` has.

### Menus

You build the button, so anything can open a menu.

```dart
SquishMenu(
  title: 'Holiday photos',
  items: [
    SquishMenuItem(label: 'Rename', onPressed: rename),
    SquishMenuCheck(label: 'Show names', value: names, onChanged: showNames),
    const SquishMenuDivider(),
    SquishMenuItem(label: 'Delete', destructive: true, onPressed: delete),
  ],
  builder: (context, show, open) => SquishButton.icon(
    variant: SquishButtonVariant.outline,
    icon: const Icon(Icons.more_horiz),
    semanticLabel: 'More',
    latched: open,
    onPressed: show,
  ),
)
```

### Navigation

```dart
Scaffold(
  body: pages[page],
  bottomNavigationBar: SquishNavBar(
    value: page,
    onChanged: (value) => setState(() => page = value),
    items: const [
      SquishNavItem(value: 0, label: 'Home', icon: Icon(Icons.home)),
      SquishNavItem(value: 1, label: 'Chat', icon: Icon(Icons.forum), badge: '3'),
    ],
  ),
)
```

### Another language

You write almost all texts yourself. The few words that are left, and the way to
write dates and times, come from the theme.

```dart
SquishThemeData.fromSeed(words: SquishWords.indonesian)
```

Use `SquishWords(done: 'Klaar', …)` for a language of your own.

## Theme

`SquishThemeData.fromSeed` takes:

| Option | Default | |
| --- | --- | --- |
| `seed` | Mango, `#ffb01f` | Your main colour. |
| `secondary` | automatic | Your second colour, for `pop` and a pale `secondary`. Without it, one that contrasts with `seed`. |
| `brightness` | light | Light or dark mode. |
| `label` | `SquishLabel.white` | White labels on coloured buttons. `SquishLabel.auto` picks white or dark, for a contrast of at least 4.5:1. |
| `depth` | 5 | How far a control drops. |
| `radius` | 18 | How round it is. |
| `fontFamily` | M PLUS Rounded 1c | Comes with the package. `null` uses the font of your app. |
| `haptics` | on | A short vibration for a tap, on phones. |

White labels look the most playful, but on light colours such as Mango they are
hard to read for some people. Use `SquishLabel.auto` when that matters to you.

Read the colours for your own widgets with `SquishTheme.of(context).colors`.

## Accessibility

- Controls work with a screen reader, and with Enter and Space on a keyboard.
- Small buttons still react to touch in 48 by 48 pixels on phones.
- Arrow keys go through tabs, radio cards, sliders, lists, menus, time wheels and the
  navigation bar. They also move the rows of a sortable list.
- Everything grows with large text, and works from right to left.
- Springs are off when someone turns animations off on their phone.

## Work on it

```sh
flutter test                       # the package
cd example && flutter run          # the gallery
```

The colours come from the same formula as on the web. `test/palette_test.dart`
checks that both agree, so change them together.

### Release

1. Set the version in `pubspec.yaml` and write about it in `CHANGELOG.md`.
2. Push that, and wait for the checks.
3. Push a tag with the same version, such as `v0.3.0`. GitHub Actions publishes it.

## Licence

[MIT](LICENSE). The font is M PLUS Rounded 1c, under the
[SIL Open Font License](fonts/OFL.txt).

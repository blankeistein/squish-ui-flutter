# Squish UI for Flutter

Playful Flutter widgets with real depth. Every control drops the moment you touch
it and springs back when you let go. One seed colour makes the whole theme.

<img src="https://raw.githubusercontent.com/blankeistein/squish-ui-flutter/main/doc/gallery.png" alt="The gallery app in four colours: buttons, a form, a menu that came up from the bottom, and avatars with an accordion above the navigation bar" width="830">

This is the Flutter version of [Squish UI](https://github.com/blankeistein/squish-ui)
for the web. See what is new in the [changelog](CHANGELOG.md).

## Install

```sh
flutter pub add squish_ui
```

Or take the latest code from GitHub, which also works while a version is not on
pub.dev yet:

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
| `SquishCard` | A raised surface with a `title`, `description`, `action` and `footer`. With `onPressed` the whole card is a button. |
| `SquishProgress` | A bar from 0 to 1. Without a value it keeps moving. |
| `SquishInput` | A field to type in, with a `label`, `placeholder`, `helper`, `error`, `leading` and `trailing`. |
| `SquishCheckbox` | A tick, with a label that you can tap too. `null` is partly on. |
| `SquishSwitch` | On or off. Tap it or slide it. |
| `SquishRadioCards` | Big cards to choose one of. |
| `SquishSelect` | Choose one of a list. It comes up from the bottom on a phone, and opens below the button on a larger screen. |
| `SquishSlider` | Any value between `min` and `max`, or in steps of `step`. |
| `SquishTabs` | Switches between parts of a screen. `variant` is `keycap` or `line`. |
| `SquishNavBar` | The main places of an app, at the bottom of the screen. The chosen icon has the main colour. |
| `SquishMenu` | A list of actions behind a button, with ticks and choices if you like. It comes up from the bottom on a phone. |
| `SquishAccordion` | Cards that open when you press them, such as questions and answers. |
| `SquishBadge` | A small label or number in one of seven looks. |
| `SquishAvatar` | A round picture, or initials when there is none. `status` adds a dot. |
| `SquishAvatarGroup` | Avatars that overlap. With `max` the last one counts the rest. |
| `SquishDatePicker` | A field that opens a calendar, for one day or with `.range` for a first and last day. |
| `SquishCalendar` | The calendar itself. Tap the month to jump to another month or year. |
| `showSquishDialog` | A dialog in the middle of the screen, with a `SquishDialog` in it. |
| `showSquishConfirm` | Asks a question, and gives `true` or `false`. |
| `showSquishSheet` | A sheet from the bottom that you can drag away, with a `SquishSheet` in it. |
| `showSquishToast` | A short message at the bottom. New ones stack on top. |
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
write dates, come from the theme.

```dart
SquishThemeData.fromSeed(words: SquishWords.indonesian)
```

Use `SquishWords(done: 'Klaar', …)` for a language of your own.

## Theme

`SquishThemeData.fromSeed` takes:

| Option | Default | |
| --- | --- | --- |
| `seed` | Mango, `#ffb01f` | Your colour. |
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
- Arrow keys go through tabs, radio cards, sliders, lists, menus and the
  navigation bar.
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
3. Push a tag with the same version, such as `v0.2.0`. GitHub Actions publishes it.

## Licence

[MIT](LICENSE). The font is M PLUS Rounded 1c, under the
[SIL Open Font License](fonts/OFL.txt).

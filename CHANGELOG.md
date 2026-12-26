# Changelog

## 0.3.0

32 new widgets, which makes 77. Code for 0.2.0 works without changes.

- **Charts.** `SquishBarChart`, `SquishLineChart` and `SquishDonutChart`, in
  colours that are easy to tell apart.
- **Chat.** `SquishMessage`, `SquishBubble`, `SquishTypingBubble` and
  `SquishMessageList`, which follows new messages but never moves what you read.
- **Forms.** `SquishInputOtp`, `SquishCombobox`, `SquishMultiSelect`,
  `SquishQuestionnaire`, `SquishRadioGroup`, `SquishToggle` and
  `SquishToggleGroup`.
- **Content.** `SquishItem`, `SquishItemGroup`, `SquishTable`, `SquishAlert`,
  `SquishEmpty`, `SquishCarousel`, `SquishSeparator` and `SquishKeys`.
- **Loading.** `SquishSpinner` and `SquishSkeleton`.
- **Pop-ups.** `SquishTooltip`, `SquishPopover`, `SquishContextMenu` and
  `showSquishSearch`.
- **Getting around.** `SquishSidebar`, `SquishPagination`, `SquishBreadcrumb` and
  `SquishButtonGroup`.
- `SquishRadioCards` with an `error` are red.
- `SquishThemeData.words` has a few more words, in English and Indonesian.
- Fixed: a number on `SquishNavBar` is round, and no longer a bit narrow.

## 0.2.0

22 new widgets, which makes 45. Code for 0.1.0 works without changes.

- **Learning.** `SquishLessonPath` with levels along a winding path,
  `SquishLeaderboard` with rows that glide to their new place, and `SquishPodium`.
- **Rewards.** `SquishStreak`, `SquishFlame`, `SquishRewardChest`,
  `SquishRewardIcon` and `showSquishConfetti`.
- **Forms.** `SquishNumberField`, `SquishRating`, `SquishColorPicker`,
  `SquishTimePicker`, `SquishSortableList`, `SquishFileUpload` and
  `SquishFileItem`.
- **Progress.** `SquishProgressRing` and `SquishStepper`.
- **Showing around.** `showSquishTour` lights up one thing at a time.
- **Sound.** `SquishAudioPlayer` has the keys for any audio package.
- **A second colour of your own.** Give `secondary` to `SquishThemeData.fromSeed`.
- `SquishSlider` can have a `gradient`, a `thumbColor` and its own `nudge` for the
  arrow keys.
- `SquishInput` can have a text `style` and its own `padding`.
- `SquishPressable` can be an oval, with a `radius` of `double.infinity`.
- Fixed: tabs inside a list that keeps its place now start at the chosen one.

## 0.1.0

The first release. Until 1.0.0 a new minor version, such as 0.2.0, can change
names.

- **23 widgets** and pop-ups for actions, forms, display, navigation and feedback.
- **Real depth.** Controls have an edge, drop the moment you touch them and spring
  back.
- **Your colours.** One seed colour makes the whole theme, for light and dark mode.
  They are the same colours as in Squish UI for the web.
- **Made for phones.** Lists, menus and calendars come up from the bottom on a
  phone, and open next to the control on a larger screen.
- **Works anywhere.** No packages and no Material or Cupertino needed, on every
  platform of Flutter.
- Support for screen readers, keyboards, large text, right to left and reduced
  motion.
- The few words that widgets say by themselves are in English or Indonesian, or in
  words of your own.

import 'package:flutter/foundation.dart';

/// The few words that widgets say by themselves, and how they write dates.
///
/// They are in English unless you give others to the theme:
///
/// ```dart
/// SquishThemeData.fromSeed(words: SquishWords.indonesian)
/// ```
@immutable
class SquishWords {
  /// Creates words. What you leave out stays English.
  const SquishWords({
    this.close = 'Close',
    this.done = 'Done',
    this.pickDay = 'Pick a day',
    this.pickDays = 'Pick your days',
    this.previousMonth = 'Previous month',
    this.nextMonth = 'Next month',
    this.increase = 'Increase',
    this.decrease = 'Decrease',
    this.remove = 'Remove',
    this.outOf = 'of',
    this.openReward = 'Open your reward',
    this.pickColor = 'Pick a colour',
    this.saturation = 'Saturation',
    this.brightness = 'Brightness',
    this.hue = 'Hue',
    this.hexCode = 'Hex code',
    this.locked = 'Locked',
    this.upNext = 'Up next',
    this.pickTime = 'Pick a time',
    this.hour = 'Hour',
    this.minute = 'Minute',
    this.am = 'AM',
    this.pm = 'PM',
    this.next = 'Next',
    this.previous = 'Back',
    this.gotIt = 'Got it',
    this.skipTour = 'Skip the tour',
    this.play = 'Play',
    this.pause = 'Pause',
    this.rewind = 'Back',
    this.forward = 'Forward',
    this.seconds = 'seconds',
    this.position = 'Position',
    this.speed = 'Speed',
    this.repeat = 'Repeat',
    this.move = 'Move',
    this.moveUp = 'Move up',
    this.moveDown = 'Move down',
    this.up = 'up',
    this.down = 'down',
    this.loading = 'Loading',
    this.search = 'Search',
    this.nothingFound = 'Nothing found',
    this.slide = 'Slide',
    this.typing = 'Is typing',
    this.ascending = 'lowest first',
    this.descending = 'highest first',
    this.question = 'Question',
    this.skip = 'Skip',
    this.chooseFirst = 'Choose an answer first.',
    this.writeFirst = 'Write an answer first.',
    this.newest = 'Newest messages',
    this.newMessages = 'new',
    this.menu = 'Menu',
    this.months = const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ],
    this.shortMonths = const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ],
    this.weekdays = const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
    this.firstWeekday = DateTime.sunday,
    this.dayFirst = false,
    this.hour24 = false,
    this.timeSeparator = ':',
  }) : assert(firstWeekday >= 1 && firstWeekday <= 7);

  /// Bahasa Indonesia.
  static const indonesian = SquishWords(
    close: 'Tutup',
    done: 'Selesai',
    pickDay: 'Pilih tanggal',
    pickDays: 'Pilih rentang tanggal',
    previousMonth: 'Bulan sebelumnya',
    nextMonth: 'Bulan berikutnya',
    increase: 'Tambah',
    decrease: 'Kurangi',
    remove: 'Hapus',
    outOf: 'dari',
    openReward: 'Buka hadiahmu',
    pickColor: 'Pilih warna',
    saturation: 'Saturasi',
    brightness: 'Kecerahan',
    hue: 'Rona',
    hexCode: 'Kode hex',
    locked: 'Terkunci',
    upNext: 'Berikutnya',
    pickTime: 'Pilih jam',
    hour: 'Jam',
    minute: 'Menit',
    am: 'AM',
    pm: 'PM',
    next: 'Lanjut',
    previous: 'Kembali',
    gotIt: 'Mengerti',
    skipTour: 'Lewati tur',
    play: 'Putar',
    pause: 'Jeda',
    rewind: 'Mundur',
    forward: 'Maju',
    seconds: 'detik',
    position: 'Posisi',
    speed: 'Kecepatan',
    repeat: 'Ulangi',
    move: 'Pindahkan',
    moveUp: 'Pindahkan ke atas',
    moveDown: 'Pindahkan ke bawah',
    up: 'naik',
    down: 'turun',
    loading: 'Memuat',
    search: 'Cari',
    nothingFound: 'Tidak ada yang cocok',
    slide: 'Slide',
    typing: 'Sedang mengetik',
    ascending: 'dari yang terkecil',
    descending: 'dari yang terbesar',
    question: 'Pertanyaan',
    skip: 'Lewati',
    chooseFirst: 'Pilih jawaban dulu.',
    writeFirst: 'Tulis jawaban dulu.',
    newest: 'Pesan terbaru',
    newMessages: 'baru',
    menu: 'Menu',
    months: [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ],
    shortMonths: [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ],
    weekdays: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
    dayFirst: true,
    hour24: true,
    timeSeparator: '.',
  );

  /// Closes a dialog or a toast.
  final String close;

  /// Accepts what was chosen in a sheet.
  final String done;

  /// Asks for a date.
  final String pickDay;

  /// Asks for the first and the last date.
  final String pickDays;

  /// Goes back one month.
  final String previousMonth;

  /// Goes on one month.
  final String nextMonth;

  /// Makes a number larger.
  final String increase;

  /// Makes a number smaller.
  final String decrease;

  /// Takes a file away. The name of the file comes after it.
  final String remove;

  /// Between a rating and the highest one, as in "3 of 5".
  final String outOf;

  /// Opens a chest or a gift.
  final String openReward;

  /// Asks for a colour.
  final String pickColor;

  /// How bright or how grey a colour is.
  final String saturation;

  /// How light or how dark a colour is.
  final String brightness;

  /// The place of a colour in the rainbow.
  final String hue;

  /// A colour written like #FFB01F.
  final String hexCode;

  /// Says that a level is not open yet.
  final String locked;

  /// Says that this is the level to do now.
  final String upNext;

  /// Asks for a time.
  final String pickTime;

  /// The first wheel of a time.
  final String hour;

  /// The second wheel of a time.
  final String minute;

  /// Before noon.
  final String am;

  /// From noon on.
  final String pm;

  /// Goes to the next step of a tour.
  final String next;

  /// Goes back one step of a tour.
  final String previous;

  /// Ends a tour, on its last step.
  final String gotIt;

  /// Ends a tour before its last step.
  final String skipTour;

  /// Starts a sound.
  final String play;

  /// Stops a sound for a moment.
  final String pause;

  /// Jumps back in a sound. A number of [seconds] comes after it.
  final String rewind;

  /// Jumps ahead in a sound. A number of [seconds] comes after it.
  final String forward;

  /// After how far a sound jumps.
  final String seconds;

  /// How far a sound is.
  final String position;

  /// How fast a sound plays.
  final String speed;

  /// Starts a sound again at its end.
  final String repeat;

  /// Moves a row of a list. The name of the row comes after it.
  final String move;

  /// Moves a row one place up.
  final String moveUp;

  /// Moves a row one place down.
  final String moveDown;

  /// Before how many places someone climbed.
  final String up;

  /// Before how many places someone fell.
  final String down;

  /// While something is on its way.
  final String loading;

  /// Finds something in a list.
  final String search;

  /// When a search finds nothing.
  final String nothingFound;

  /// Before the number of a slide.
  final String slide;

  /// While someone writes a message.
  final String typing;

  /// After the name of a column that is sorted this way.
  final String ascending;

  /// After the name of a column that is sorted this way.
  final String descending;

  /// Before the number of a question.
  final String question;

  /// Goes on without an answer.
  final String skip;

  /// When someone goes on without a choice.
  final String chooseFirst;

  /// When someone goes on without writing anything.
  final String writeFirst;

  /// Goes to the end of a conversation.
  final String newest;

  /// After the number of messages that someone has not seen yet.
  final String newMessages;

  /// Opens the places of an app.
  final String menu;

  /// Twelve, from January to December.
  final List<String> months;

  /// The [months], but short.
  final List<String> shortMonths;

  /// Seven, from Monday to Sunday, of two or three letters each.
  final List<String> weekdays;

  /// The first column of a calendar, such as [DateTime.monday].
  final int firstWeekday;

  /// Whether to write "25 December 2026" instead of "December 25, 2026".
  final bool dayFirst;

  /// Whether to write "19:30" instead of "7:30 PM".
  final bool hour24;

  /// Between the hour and the minute.
  final String timeSeparator;

  /// Writes a date in full.
  String date(DateTime day) {
    final month = months[day.month - 1];
    return dayFirst
        ? '${day.day} $month ${day.year}'
        : '$month ${day.day}, ${day.year}';
  }

  /// Writes a month with its year.
  String month(DateTime day) => '${months[day.month - 1]} ${day.year}';

  /// Writes the first and the last date, as short as it can.
  String range(DateTime start, DateTime end) {
    final sameYear = start.year == end.year;
    final sameMonth = sameYear && start.month == end.month;
    if (sameMonth && start.day == end.day) return _short(start);
    if (dayFirst) {
      final from = sameMonth ? '${start.day}' : _short(start, year: !sameYear);
      return '$from – ${_short(end)}';
    }
    final from = _short(start, year: !sameYear);
    return sameMonth
        ? '$from – ${end.day}, ${end.year}'
        : '$from – ${_short(end)}';
  }

  /// Writes a time, with AM or PM unless [hour24] is true.
  String time(int hour, int minute, {bool? hour24}) {
    final minutes = '$timeSeparator${'$minute'.padLeft(2, '0')}';
    if (hour24 ?? this.hour24) return '${'$hour'.padLeft(2, '0')}$minutes';
    return '${(hour + 11) % 12 + 1}$minutes ${hour < 12 ? am : pm}';
  }

  String _short(DateTime day, {bool year = true}) {
    final month = shortMonths[day.month - 1];
    if (dayFirst) return '${day.day} $month${year ? ' ${day.year}' : ''}';
    return '$month ${day.day}${year ? ', ${day.year}' : ''}';
  }

  @override
  bool operator ==(Object other) =>
      other is SquishWords &&
      other.close == close &&
      other.done == done &&
      other.pickDay == pickDay &&
      other.pickDays == pickDays &&
      other.previousMonth == previousMonth &&
      other.nextMonth == nextMonth &&
      other.increase == increase &&
      other.decrease == decrease &&
      other.remove == remove &&
      other.outOf == outOf &&
      other.openReward == openReward &&
      other.pickColor == pickColor &&
      other.saturation == saturation &&
      other.brightness == brightness &&
      other.hue == hue &&
      other.hexCode == hexCode &&
      other.locked == locked &&
      other.upNext == upNext &&
      other.pickTime == pickTime &&
      other.hour == hour &&
      other.minute == minute &&
      other.am == am &&
      other.pm == pm &&
      other.next == next &&
      other.previous == previous &&
      other.gotIt == gotIt &&
      other.skipTour == skipTour &&
      other.play == play &&
      other.pause == pause &&
      other.rewind == rewind &&
      other.forward == forward &&
      other.seconds == seconds &&
      other.position == position &&
      other.speed == speed &&
      other.repeat == repeat &&
      other.move == move &&
      other.moveUp == moveUp &&
      other.moveDown == moveDown &&
      other.up == up &&
      other.down == down &&
      other.loading == loading &&
      other.search == search &&
      other.nothingFound == nothingFound &&
      other.slide == slide &&
      other.typing == typing &&
      other.ascending == ascending &&
      other.descending == descending &&
      other.question == question &&
      other.skip == skip &&
      other.chooseFirst == chooseFirst &&
      other.writeFirst == writeFirst &&
      other.newest == newest &&
      other.newMessages == newMessages &&
      other.menu == menu &&
      listEquals(other.months, months) &&
      listEquals(other.shortMonths, shortMonths) &&
      listEquals(other.weekdays, weekdays) &&
      other.firstWeekday == firstWeekday &&
      other.dayFirst == dayFirst &&
      other.hour24 == hour24 &&
      other.timeSeparator == timeSeparator;

  @override
  int get hashCode => Object.hashAll([
    close,
    done,
    pickDay,
    pickDays,
    previousMonth,
    nextMonth,
    increase,
    decrease,
    remove,
    outOf,
    openReward,
    pickColor,
    saturation,
    brightness,
    hue,
    hexCode,
    locked,
    upNext,
    pickTime,
    hour,
    minute,
    am,
    pm,
    next,
    previous,
    gotIt,
    skipTour,
    play,
    pause,
    rewind,
    forward,
    seconds,
    position,
    speed,
    repeat,
    move,
    moveUp,
    moveDown,
    up,
    down,
    loading,
    search,
    nothingFound,
    slide,
    typing,
    ascending,
    descending,
    question,
    skip,
    chooseFirst,
    writeFirst,
    newest,
    newMessages,
    menu,
    Object.hashAll(months),
    Object.hashAll(shortMonths),
    Object.hashAll(weekdays),
    firstWeekday,
    dayFirst,
    hour24,
    timeSeparator,
  ]);
}

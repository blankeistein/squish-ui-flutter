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
      listEquals(other.months, months) &&
      listEquals(other.shortMonths, shortMonths) &&
      listEquals(other.weekdays, weekdays) &&
      other.firstWeekday == firstWeekday &&
      other.dayFirst == dayFirst;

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
    Object.hashAll(months),
    Object.hashAll(shortMonths),
    Object.hashAll(weekdays),
    firstWeekday,
    dayFirst,
  ]);
}

/// A calendar date (`year`-`month`-`day`) with no time-of-day component.
///
/// All arithmetic is done on UTC midnights, so results never depend on
/// daylight-saving transitions or the local time of day.
class DateOnly implements Comparable<DateOnly> {
  final int year;
  final int month;
  final int day;

  DateOnly(this.year, this.month, this.day) {
    if (!_isValidDate(year, month, day)) {
      throw ArgumentError.value(
        '$year-$month-$day',
        'date',
        'Invalid calendar date.',
      );
    }
  }

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Parses a strict ISO-8601 calendar date in `YYYY-MM-DD` form.
  ///
  /// Throws a [FormatException] for malformed input and for dates that do
  /// not exist on the calendar (for example `2023-02-29`).
  factory DateOnly.parseIso(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) {
      throw FormatException('Expected a date in YYYY-MM-DD form.', iso);
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    if (!_isValidDate(year, month, day)) {
      throw FormatException('Invalid calendar date.', iso);
    }
    return DateOnly(year, month, day);
  }

  /// Like [DateOnly.parseIso], but returns `null` instead of throwing.
  static DateOnly? tryParseIso(String iso) {
    try {
      return DateOnly.parseIso(iso);
    } on FormatException {
      return null;
    }
  }

  /// Builds a [DateOnly] from the calendar fields of [value].
  factory DateOnly.fromDateTime(DateTime value) {
    return DateOnly(value.year, value.month, value.day);
  }

  /// Formats this date as `YYYY-MM-DD`.
  String toIso() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  String toString() => toIso();

  /// This date as a UTC midnight.
  DateTime toUtcDateTime() => DateTime.utc(year, month, day);

  /// Signed number of whole days from this date to [other].
  ///
  /// `DateOnly(2026, 1, 31).daysBetween(DateOnly(2026, 2, 1))` is `1`, and
  /// the reverse call is `-1`.
  int daysBetween(DateOnly other) {
    return other.toUtcDateTime().difference(toUtcDateTime()).inDays;
  }

  /// This date shifted by [days] (which may be negative).
  DateOnly addDays(int days) {
    final shifted = toUtcDateTime().add(Duration(days: days));
    return DateOnly(shifted.year, shifted.month, shifted.day);
  }

  bool isBefore(DateOnly other) => compareTo(other) < 0;

  bool isAfter(DateOnly other) => compareTo(other) > 0;

  @override
  int compareTo(DateOnly other) =>
      toUtcDateTime().compareTo(other.toUtcDateTime());

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DateOnly &&
            year == other.year &&
            month == other.month &&
            day == other.day;
  }

  @override
  int get hashCode => Object.hash(year, month, day);

  static bool _isValidDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1) {
      return false;
    }
    return day <= _daysInMonth(year, month);
  }

  static int _daysInMonth(int year, int month) {
    const daysInMonth = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && _isLeapYear(year)) {
      return 29;
    }
    return daysInMonth[month - 1];
  }

  static bool _isLeapYear(int year) {
    return year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  }
}

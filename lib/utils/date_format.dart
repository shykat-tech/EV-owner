// Small date helpers, so we don't need a date-formatting package yet.

const _months = [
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
];

/// 13 Dec 2026
String formatDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// The same day at midnight, so comparing days ignores the time of day.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Sat, 5 Dec   (DateTime.weekday: Monday = 1 … Sunday = 7)
String formatDayShort(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';

/// 7:00 AM · 6:30 PM
String formatTime(DateTime date) {
  final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minutes = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '$hour12:$minutes $period';
}

/// Dec (short month name)
String formatMonthShort(DateTime date) => _months[date.month - 1];

/// A running clock: 754 s → "12:34", 4354 s → "1:12:34".
String formatClock(Duration duration) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final hours = duration.inHours;
  final minutes = twoDigits(duration.inMinutes % 60);
  final seconds = twoDigits(duration.inSeconds % 60);
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}

/// A length of time in words: "45 min", "1 h 05 min", "< 1 min".
String formatDuration(Duration duration) {
  if (duration.inMinutes < 1) return '< 1 min';
  final minutes = duration.inMinutes % 60;
  if (duration.inHours == 0) return '$minutes min';
  return '${duration.inHours} h ${minutes.toString().padLeft(2, '0')} min';
}

const _monthsLong = [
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
];

/// "December"
String formatMonthLong(DateTime date) => _monthsLong[date.month - 1];

/// "Mon"
String formatWeekdayShort(DateTime date) => _weekdays[date.weekday - 1];

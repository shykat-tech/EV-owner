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

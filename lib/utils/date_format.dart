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

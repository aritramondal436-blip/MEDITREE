const monthShort = [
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

const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String dayNumber(DateTime date) => date.day.toString().padLeft(2, '0');

String shortMonth(DateTime date) => monthShort[date.month - 1];

String shortWeekday(DateTime date) => weekdayShort[date.weekday - 1];

String fullDate(DateTime date) =>
    '${shortWeekday(date)}, ${date.day} ${shortMonth(date)} ${date.year}';

String greeting(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String _two(int value) => value.toString().padLeft(2, '0');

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
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "07.12": jam.menit, seperti di Figma.
String chatClock(DateTime time) {
  final local = time.toLocal();
  return '${_two(local.hour)}.${_two(local.minute)}';
}

bool isSameChatDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

int _daysAgo(DateTime time, DateTime now) {
  final day = DateTime(time.year, time.month, time.day);
  final today = DateTime(now.year, now.month, now.day);
  return today.difference(day).inDays;
}

String _dayMonth(DateTime time, DateTime now) {
  final base = '${_two(time.day)} ${_months[time.month - 1]}';
  return time.year == now.year ? base : '$base ${time.year}';
}

/// Chip pemisah hari di dalam chat room: "Today", "Yesterday", "12 Oct".
String chatDayLabel(DateTime time, {DateTime? now}) {
  final local = time.toLocal();
  final current = now ?? DateTime.now();
  final ago = _daysAgo(local, current);
  if (ago == 0) return 'Today';
  if (ago == 1) return 'Yesterday';
  return _dayMonth(local, current);
}

/// Stempel waktu di daftar chat: "07.12", "Yesterday", "Mon", "12 Oct".
String chatListStamp(DateTime time, {DateTime? now}) {
  final local = time.toLocal();
  final current = now ?? DateTime.now();
  final ago = _daysAgo(local, current);
  if (ago <= 0) return chatClock(local);
  if (ago == 1) return 'Yesterday';
  if (ago < 7) return _weekdays[local.weekday - 1];
  return _dayMonth(local, current);
}

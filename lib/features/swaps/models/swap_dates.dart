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

// Swapify shows every time in WIB (UTC+7), whatever the device is set to.
DateTime _wib(DateTime time) => time.toUtc().add(const Duration(hours: 7));

String _two(int value) => value.toString().padLeft(2, '0');

String _clock(DateTime wib) => '${_two(wib.hour)}.${_two(wib.minute)}';

/// `Today, 12.00`, `Yesterday`, `12 Oct`, or `12 Oct 2025` in another year.
String shortSwapDate(DateTime time, {DateTime? now}) {
  final wib = _wib(time);
  final today = _wib(now ?? DateTime.now());
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(wib.year, wib.month, wib.day)).inDays;
  if (days == 0) return 'Today, ${_clock(wib)}';
  if (days == 1) return 'Yesterday';
  final date = '${_two(wib.day)} ${_months[wib.month - 1]}';
  return wib.year == today.year ? date : '$date ${wib.year}';
}

/// `27 Oct 2026, 18.20`
String fullSwapDate(DateTime time) {
  final wib = _wib(time);
  return '${_two(wib.day)} ${_months[wib.month - 1]} ${wib.year}, '
      '${_clock(wib)}';
}

// Plain-text time labels (no extra package needed).

const List<String> _months = [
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

String _two(int n) => n.toString().padLeft(2, '0');

/// e.g. "30 Nov".
String shortDate(DateTime t) => '${t.day} ${_months[t.month - 1]}';

/// e.g. "12:00".
String clockTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// e.g. "30 Nov, 12:00".
String shortDateTime(DateTime t) => '${shortDate(t)}, ${clockTime(t)}';

/// How long ago [t] was, in plain words: "just now", "12 min ago", "3 h ago",
/// "2 d ago".
String timeAgo(DateTime t, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(t);
  if (diff.inMinutes < 2) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 48) return '${diff.inHours} h ago';
  return '${diff.inDays} d ago';
}

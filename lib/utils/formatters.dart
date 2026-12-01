/// 1500 -> ₱1,500 (may negative support para sa discount).
String peso(int amount) {
  final s = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return amount < 0 ? '₱-$s' : '₱$s';
}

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

/// Hal. "Oct 9 · 11:49 AM"
String formatTime(DateTime t) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  final ap = t.hour >= 12 ? 'PM' : 'AM';
  return '${_months[t.month - 1]} ${t.day} · $h12:$mm $ap';
}

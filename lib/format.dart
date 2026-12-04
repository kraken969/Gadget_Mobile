/// Plain-Dart formatting helpers (no Flutter), shared by screens and rules.

final RegExp _thousands = RegExp(r'(\d)(?=(\d{3})+$)');

/// Thai baht with thousands separators: 59900 → "฿59,900".
String baht(int v) {
  final digits = v.abs().toString().replaceAllMapped(_thousands, (m) => '${m[1]},');
  return v < 0 ? '-฿$digits' : '฿$digits';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "3 Dec 2026".
String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Estimated delivery date: [businessDays] working days after [from], e.g.
/// "Tue 3 Dec". Weekends are skipped.
String deliveryBy({int businessDays = 3, DateTime? from}) {
  var d = from ?? DateTime.now();
  var left = businessDays;
  while (left > 0) {
    d = d.add(const Duration(days: 1));
    if (d.weekday <= DateTime.friday) left--;
  }
  return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

/// "3 Dec 2026, 14:05" (24-hour clock, local time).
String fmtDateTime(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${fmtDate(l)}, ${two(l.hour)}:${two(l.minute)}';
}

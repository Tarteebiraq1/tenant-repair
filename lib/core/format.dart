import 'strings.dart';

String tr(String k, String lang) {
  final v = kStrings[k];
  if (v == null) return k;
  return lang == 'ar' ? v[0] : v[1];
}

extension FirstOr<T> on Iterable<T> {
  T? get firstOr => isEmpty ? null : first;
}

String fmtNum(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

String fmtK(num n) => n >= 1000000 ? '${(n / 1000000).toStringAsFixed(2)}M' : '${(n / 1000).round()}K';

String two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';
String fmtTime(DateTime d, String lang) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${two(d.minute)} ${tr(d.hour < 12 ? 'am' : 'pm', lang)}';
}
String fmtDateTime(DateTime d) => '${fmtDate(d)} · ${two(d.hour)}:${two(d.minute)}';

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today · 7:30 PM", "Tomorrow · 10:00 AM" or a date.
String fmtWhen(DateTime? d, String lang) {
  if (d == null) return '—';
  final now = DateTime.now();
  final tm = now.add(const Duration(days: 1));
  final day = sameDay(d, now) ? tr('todayAt', lang) : sameDay(d, tm) ? tr('tomorrow', lang) : fmtDate(d);
  return '$day · ${fmtTime(d, lang)}';
}

String ago(DateTime d, String lang) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return tr('justNow', lang);
  if (diff.inMinutes < 60) return tr('minAgo', lang).replaceAll('{n}', '${diff.inMinutes}');
  if (diff.inHours < 24 && sameDay(d, DateTime.now())) return tr('hAgo', lang).replaceAll('{n}', '${diff.inHours}');
  if (sameDay(d, DateTime.now().subtract(const Duration(days: 1)))) return tr('yesterday', lang);
  return fmtDate(d);
}

const monthsAr = ['كانون2', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين1', 'تشرين2', 'كانون1'];
const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String monthName(int m, String lang) => (lang == 'ar' ? monthsAr : monthsEn)[(m - 1) % 12];

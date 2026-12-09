import 'package:firebase_auth/firebase_auth.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Apr 19, 2026"
String fmtDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String nameOf(User? u) {
  final n = u?.displayName?.trim();
  if (n != null && n.isNotEmpty) return n;
  final e = u?.email;
  if (e != null && e.contains('@')) return e.split('@').first;
  return 'Birder';
}

String initialsOf(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'B';
  if (parts.length == 1) {
    final p = parts.first;
    return p.substring(0, p.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts[1][0]).toUpperCase();
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 18) return 'Good afternoon';
  return 'Good evening';
}

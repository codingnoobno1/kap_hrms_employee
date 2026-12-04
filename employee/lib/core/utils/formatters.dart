import 'package:intl/intl.dart';

/// Display formatting used across screens. Everything tolerates `null`.
abstract final class Fmt {
  static final _date = DateFormat('dd MMM yyyy');
  static final _shortDate = DateFormat('dd MMM');
  static final _dayDate = DateFormat('EEE, dd MMM');
  static final _time = DateFormat('h:mm a');
  static final _month = DateFormat('MMMM yyyy');
  static final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  static final _number = NumberFormat('#,##0.##');

  static String date(DateTime? value) => value == null ? '—' : _date.format(value);
  static String shortDate(DateTime? value) => value == null ? '—' : _shortDate.format(value);
  static String dayDate(DateTime? value) => value == null ? '—' : _dayDate.format(value);
  static String time(DateTime? value) => value == null ? '—' : _time.format(value);
  static String month(DateTime value) => _month.format(value);
  static String money(double? value) => value == null ? '—' : _money.format(value);
  static String number(double? value) => value == null ? '—' : _number.format(value);

  /// `09:15` style time-of-day from minutes since midnight.
  static String timeOfDay(Duration? value) {
    if (value == null) return '—';
    final dt = DateTime(2000, 1, 1).add(value);
    return _time.format(dt);
  }

  /// `7h 45m`.
  static String hours(Duration value) {
    if (value <= Duration.zero) return '0h';
    final h = value.inHours;
    final m = value.inMinutes.remainder(60);
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String dateRange(DateTime? from, DateTime? to) {
    if (from == null) return '—';
    if (to == null || _sameDay(from, to)) return date(from);
    if (from.year == to.year) return '${shortDate(from)} – ${date(to)}';
    return '${date(from)} – ${date(to)}';
  }

  /// "Just now", "5m ago", "3h ago", "Yesterday", or the date.
  static String relative(DateTime? value, {DateTime? now}) {
    if (value == null) return '';
    final diff = (now ?? DateTime.now()).difference(value);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return date(value);
  }

  static String greeting(String displayName, {DateTime? now}) {
    final first = displayName.trim().split(RegExp(r'\s+')).first;
    final hour = (now ?? DateTime.now()).hour;
    final part = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    return first.isEmpty ? part : '$part, $first';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

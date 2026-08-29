import 'package:intl/intl.dart';

/// Formatting helpers for currency, dates and relative time.
class Formatters {
  Formatters._();

  static String price(double value) {
    final formatted = NumberFormat('#,##0', 'en_PK').format(value);
    return 'PKR $formatted';
  }

  static String priceCompact(double value) {
    final formatted = NumberFormat('#,##0', 'en_PK').format(value);
    return 'PKR $formatted';
  }

  static String date(DateTime d) => DateFormat('dd MMM yyyy').format(d);

  static String dateMonthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);

  static String dateTime(DateTime d) => DateFormat('dd MMM yyyy, hh:mm a').format(d);

  /// "5 min ago", "2 days ago", "12 Aug 2026"…
  static String relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    return date(time);
  }

  static String initialOf(String name) {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  static String maskCard(String last4) => '••••  ••••  ••••  $last4';
}
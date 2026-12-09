import 'package:intl/intl.dart';

/// Small, dependency-free helpers shared across features.
class AppUtils {
  AppUtils._();

  static String formatDate(DateTime? date) {
    if (date == null) return '';
    return DateFormat('d MMM yyyy').format(date.toLocal());
  }

  static String formatDateTime(DateTime? date) {
    if (date == null) return '';
    return DateFormat('d MMM yyyy, HH:mm').format(date.toLocal());
  }

  static String relativeTime(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date.toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return formatDate(date);
  }

  static DateTime? parseDate(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static String formatMoney(double? amount, String currency) {
    if (amount == null) return '—';
    final formatted = NumberFormat('#,##0.##').format(amount);
    return '$formatted $currency';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    String firstChar(String value) =>
        value.isEmpty ? '' : value.substring(0, 1).toUpperCase();
    if (parts.length == 1) return firstChar(parts.first);
    return firstChar(parts.first) + firstChar(parts.last);
  }

  static String? trimmedOrNull(String? value) {
    final v = value?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }
}

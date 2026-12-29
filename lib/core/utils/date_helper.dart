import 'dart:math' as math;

import 'package:intl/intl.dart';

/// Date-only helpers used across the app. All warranty dates are stored as
/// calendar dates (no time component) in `yyyy-MM-dd` format.
class AppDates {
  AppDates._();

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime today() => dateOnly(DateTime.now());

  static String toIsoDate(DateTime value) {
    final d = dateOnly(value);
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime? tryParseIsoDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(value.trim());
    if (parsed == null) return null;
    return dateOnly(parsed);
  }

  /// Adds calendar months while clamping the day to the last day of the
  /// target month (31 Jan + 1 month = 28/29 Feb).
  static DateTime addMonths(DateTime date, int months) {
    final totalMonths = date.year * 12 + (date.month - 1) + months;
    final year = totalMonths ~/ 12;
    final monthIndex = totalMonths % 12;
    // Dart's modulo keeps the result non-negative for positive months, but
    // guard against negative inputs just in case.
    final normalizedYear = monthIndex < 0 ? year - 1 : year;
    final month = (monthIndex < 0 ? monthIndex + 12 : monthIndex) + 1;
    final lastDay = DateTime(normalizedYear, month + 1, 0).day;
    return DateTime(normalizedYear, month, math.min(date.day, lastDay));
  }

  /// Whole calendar days from [from] to [to]. Positive when [to] is later.
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  static int daysUntil(DateTime target, {DateTime? from}) =>
      daysBetween(from ?? today(), target);

  static String formatDate(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String formatShortDate(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM').format(date);
  }

  static String formatDateTime(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
  }

  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String relativeDaysLabel(int days) {
    if (days < 0) {
      final n = days.abs();
      return n == 1 ? 'Expired yesterday' : 'Expired $n days ago';
    }
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    return '$days days left';
  }
}

/// Formatting helpers for money and durations.
class Formatters {
  Formatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _wholeCurrency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String currency(num amount, {bool decimals = true}) {
    return (decimals ? _currency : _wholeCurrency).format(amount);
  }

  static String compactCurrency(num amount) {
    if (amount >= 10000000) {
      return '₹${(amount / 10000000).toStringAsFixed(amount % 10000000 == 0 ? 0 : 1)} Cr';
    }
    if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(amount % 100000 == 0 ? 0 : 1)} L';
    }
    return _wholeCurrency.format(amount);
  }

  /// 12 -> "1 year", 18 -> "1 year 6 months", 6 -> "6 months".
  static String months(int totalMonths) {
    if (totalMonths <= 0) return '0 months';
    final years = totalMonths ~/ 12;
    final months = totalMonths % 12;
    final parts = <String>[];
    if (years > 0) parts.add('$years ${years == 1 ? 'year' : 'years'}');
    if (months > 0) parts.add('$months ${months == 1 ? 'month' : 'months'}');
    return parts.join(' ');
  }

  /// Formats an Indian phone number for display without altering storage.
  static String phone(String value) => value.trim();

  /// Keeps only characters accepted by `tel:` URIs.
  static String dialablePhone(String value) {
    final trimmed = value.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return hasPlus ? '+$digits' : digits;
  }

  /// Keeps digits only (used for WhatsApp links).
  static String digitsOnly(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '');
}

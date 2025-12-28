import 'dart:math' as math;
import 'package:flutter/material.dart';

// DateTime Extensions
extension DateTimeExtensions on DateTime {
  // Check if date is today
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  // Check if date is yesterday
  bool get isYesterday {
    final yesterday = DateTime.now().subtract(Duration(days: 1));
    return year == yesterday.year &&
        month == yesterday.month &&
        day == yesterday.day;
  }

  // Check if date is tomorrow
  bool get isTomorrow {
    final tomorrow = DateTime.now().add(Duration(days: 1));
    return year == tomorrow.year &&
        month == tomorrow.month &&
        day == tomorrow.day;
  }

  // Get start of day
  DateTime get startOfDay {
    return DateTime(year, month, day);
  }

  // Get end of day
  DateTime get endOfDay {
    return DateTime(year, month, day, 23, 59, 59, 999);
  }

  // Get start of month
  DateTime get startOfMonth {
    return DateTime(year, month, 1);
  }

  // Get end of month
  DateTime get endOfMonth {
    final nextMonth = month == 12
        ? DateTime(year + 1, 1, 1)
        : DateTime(year, month + 1, 1);
    return nextMonth.subtract(Duration(microseconds: 1));
  }

  // Get days between two dates
  int daysBetween(DateTime other) {
    return difference(other).abs().inDays;
  }

  // Check if date is in same week as other
  bool isSameWeek(DateTime other) {
    final startOfWeek = this.subtract(Duration(days: weekday - 1));
    final endOfWeek = startOfWeek.add(Duration(days: 6));
    return other.isAfter(startOfDay.subtract(Duration(days: 1))) &&
        other.isBefore(endOfDay.add(Duration(days: 1)));
  }

  // Check if date is in same month as other
  bool isSameMonth(DateTime other) {
    return year == other.year && month == other.month;
  }

  // Check if date is in same year as other
  bool isSameYear(DateTime other) {
    return year == other.year;
  }

  // Add days
  DateTime addDays(int days) {
    return add(Duration(days: days));
  }

  // Subtract days
  DateTime subtractDays(int days) {
    return subtract(Duration(days: days));
  }
}

// String Extensions
extension StringExtensions on String {
  // Capitalize first letter
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }

  // Capitalize each word
  String get capitalizeEach {
    return split(' ').map((word) => word.capitalize).join(' ');
  }

  // Check if string is empty or only whitespace
  bool get isBlank => trim().isEmpty;

  // Check if string is not empty and not only whitespace
  bool get isNotBlank => trim().isNotEmpty;

  // Remove all whitespace
  String get removeWhitespace {
    return replaceAll(RegExp(r'\s+'), '');
  }

  // Truncate string
  String truncate(int maxLength, {String suffix = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength)}$suffix';
  }

  // Convert to initials (max 2 characters)
  String get initials {
    final words = split(' ').where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return '';
    if (words.length == 1) {
      return words[0][0].toUpperCase();
    }
    return '${words[0][0].toUpperCase()}${words[1][0].toUpperCase()}';
  }

  // Check if string is a valid email
  bool get isValidEmail {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }

  // Check if string is a valid phone number
  bool get isValidPhone {
    return RegExp(r'^[+]?[\d\s\-\(\)]{10,}$').hasMatch(this);
  }

  // Check if string is a valid number
  bool get isNumeric {
    return double.tryParse(this) != null;
  }

  // Mask string (useful for sensitive data)
  String mask({String maskChar = '*', int visibleChars = 4}) {
    if (length <= visibleChars) return this;
    final masked = maskChar * (length - visibleChars);
    return '$masked${substring(length - visibleChars)}';
  }
}

// Double Extensions
extension DoubleExtensions on double {
  // Format as currency
  String toCurrency({int decimalDigits = 0}) {
    return toStringAsFixed(decimalDigits);
  }

  // Format as percentage
  String toPercentage({int decimalDigits = 1}) {
    return '${toStringAsFixed(decimalDigits)}%';
  }

  // Check if number is positive
  bool get isPositive => this > 0;

  // Check if number is negative
  bool get isNegative => this < 0;

  // Check if number is zero
  bool get isZero => this == 0;

  // Absolute value
  double get absDouble => abs();

  // Round to decimal places
  double roundTo(int decimals) {
    final factor = pow(10, decimals).toDouble();
    return (this * factor).round() / factor;
  }

  // Format with commas
  String formatWithCommas({int decimalDigits = 0}) {
    final parts = toStringAsFixed(decimalDigits).split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return decimalDigits > 0 && parts.length > 1
        ? '$integerPart.${parts[1]}'
        : integerPart;
  }
}

// Int Extensions
extension IntExtensions on int {
  // Format as currency
  String toCurrency() {
    return toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  // Convert to seconds duration
  Duration get seconds => Duration(seconds: this);

  // Convert to minutes duration
  Duration get minutes => Duration(minutes: this);

  // Convert to hours duration
  Duration get hours => Duration(hours: this);

  // Convert to days duration
  Duration get days => Duration(days: this);

  // Check if number is between two values
  bool isBetween(int min, int max) {
    return this >= min && this <= max;
  }

  // Format with commas
  String formatWithCommas() {
    return toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}

// List Extensions
extension ListExtensions<T> on List<T> {
  // Check if list is null or empty
  bool get isNullOrEmpty => isEmpty;

  // Check if list is not null and not empty
  bool get isNotNullOrNotEmpty => isNotEmpty;

  // Get first item or null
  T? get firstOrNull => isEmpty ? null : first;

  // Get last item or null
  T? get lastOrNull => isEmpty ? null : last;

  // Split list into chunks
  List<List<T>> chunked(int chunkSize) {
    final chunks = <List<T>>[];
    for (var i = 0; i < length; i += chunkSize) {
      final end = (i + chunkSize < length) ? i + chunkSize : length;
      chunks.add(sublist(i, end));
    }
    return chunks;
  }

  // Remove duplicates
  List<T> distinct() {
    final seen = <T>{};
    return where((element) => seen.add(element)).toList();
  }
}

// BuildContext Extensions
extension BuildContextExtensions on BuildContext {
  // Get theme
  ThemeData get theme => Theme.of(this);

  // Get media query
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  // Get screen size
  Size get screenSize => mediaQuery.size;

  // Get screen width
  double get screenWidth => screenSize.width;

  // Get screen height
  double get screenHeight => screenSize.height;

  // Check if device is tablet
  bool get isTablet => screenWidth > 600;

  // Check if device is mobile
  bool get isMobile => screenWidth <= 600;

  // Get keyboard height
  double get keyboardHeight => mediaQuery.viewInsets.bottom;

  // Check if keyboard is visible
  bool get isKeyboardVisible => mediaQuery.viewInsets.bottom > 0;

  // Get text theme
  TextTheme get textTheme => theme.textTheme;

  // Get color scheme
  ColorScheme get colorScheme => theme.colorScheme;

  // Show snackbar
  void showSnackBar(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
      ),
    );
  }

  // Hide keyboard
  void hideKeyboard() {
    final currentFocus = FocusScope.of(this);
    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }

  // Pop current route
  void pop<T>([T? result]) {
    Navigator.of(this).pop(result);
  }
}

// Color Extensions
extension ColorExtensions on Color {
  // Convert to hex string
  String toHex({bool leadingHashSign = true}) {
    final buffer = StringBuffer();
    if (leadingHashSign) buffer.write('#');
    buffer.write('${value.toRadixString(16).substring(2).toUpperCase()}');
    return buffer.toString();
  }

  // Lighten color
  Color lighten([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final hslLight = hsl.withLightness(
      (hsl.lightness + amount).clamp(0.0, 1.0),
    );
    return hslLight.toColor();
  }

  // Darken color
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness(
      (hsl.lightness - amount).clamp(0.0, 1.0),
    );
    return hslDark.toColor();
  }

  // Get complementary color
  Color get complementary {
    final hsl = HSLColor.fromColor(this);
    return hsl.withHue((hsl.hue + 180) % 360).toColor();
  }
}

// num extension for pow
num pow(num x, num exponent) {
  return math.pow(x, exponent);
}

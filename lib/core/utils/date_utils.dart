import 'package:intl/intl.dart';

class AppDateUtils {
  // Format date for display
  static String formatDisplay(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }

  // Format date for storage
  static String formatStorage(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  // Format month and year
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  // Format short date
  static String formatShort(DateTime date) {
    return DateFormat('MMM dd').format(date);
  }

  // Format time
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  // Format date and time
  static String formatDateTime(DateTime date) {
    return DateFormat('MMM dd, yyyy HH:mm').format(date);
  }

  // Format relative time (e.g., "2 hours ago")
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '${months}mo ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '${years}y ago';
    }
  }

  // Get start of day
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // Get end of day
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  }

  // Get start of week
  static DateTime startOfWeek(DateTime date) {
    final dayOfWeek = date.weekday;
    return date.subtract(Duration(days: dayOfWeek - 1));
  }

  // Get end of week
  static DateTime endOfWeek(DateTime date) {
    final dayOfWeek = date.weekday;
    return date.add(Duration(days: DateTime.daysPerWeek - dayOfWeek));
  }

  // Get start of month
  static DateTime startOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  // Get end of month
  static DateTime endOfMonth(DateTime date) {
    final nextMonth = date.month == 12
        ? DateTime(date.year + 1, 1, 1)
        : DateTime(date.year, date.month + 1, 1);
    return nextMonth.subtract(Duration(microseconds: 1));
  }

  // Get start of year
  static DateTime startOfYear(DateTime date) {
    return DateTime(date.year, 1, 1);
  }

  // Get end of year
  static DateTime endOfYear(DateTime date) {
    return DateTime(date.year, 12, 31, 23, 59, 59, 999);
  }

  // Get days in month
  static int daysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  // Check if same day
  static bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  // Check if same month
  static bool isSameMonth(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month;
  }

  // Check if same year
  static bool isSameYear(DateTime date1, DateTime date2) {
    return date1.year == date2.year;
  }

  // Get age from birthdate
  static int getAge(DateTime birthdate) {
    final now = DateTime.now();
    int age = now.year - birthdate.year;
    if (now.month < birthdate.month ||
        (now.month == birthdate.month && now.day < birthdate.day)) {
      age--;
    }
    return age;
  }

  // Parse date string
  static DateTime? parse(String dateString) {
    try {
      return DateFormat('yyyy-MM-dd').parse(dateString);
    } catch (e) {
      return null;
    }
  }

  // Add days to date
  static DateTime addDays(DateTime date, int days) {
    return date.add(Duration(days: days));
  }

  // Add months to date
  static DateTime addMonths(DateTime date, int months) {
    final newMonth = date.month + months;
    final year = date.year + (newMonth - 1) ~/ 12;
    final month = ((newMonth - 1) % 12) + 1;
    final day = date.day > daysInMonth(DateTime(year, month))
        ? daysInMonth(DateTime(year, month))
        : date.day;
    return DateTime(year, month, day);
  }

  // Add years to date
  static DateTime addYears(DateTime date, int years) {
    return DateTime(date.year + years, date.month, date.day);
  }

  // Get date range for period
  static List<DateTime> getDateRangeForPeriod(DateRangePeriod period) {
    final now = DateTime.now();
    switch (period) {
      case DateRangePeriod.today:
        return [startOfDay(now), endOfDay(now)];
      case DateRangePeriod.thisWeek:
        return [startOfWeek(now), endOfWeek(now)];
      case DateRangePeriod.thisMonth:
        return [startOfMonth(now), endOfMonth(now)];
      case DateRangePeriod.thisQuarter:
        final quarterStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
        return [
          DateTime(now.year, quarterStartMonth, 1),
          DateTime(now.year, quarterStartMonth + 2, 31, 23, 59, 59)
        ];
      case DateRangePeriod.thisYear:
        return [startOfYear(now), endOfYear(now)];
      case DateRangePeriod.last7Days:
        return [startOfDay(now.subtract(Duration(days: 6))), endOfDay(now)];
      case DateRangePeriod.last30Days:
        return [startOfDay(now.subtract(Duration(days: 29))), endOfDay(now)];
      case DateRangePeriod.last90Days:
        return [startOfDay(now.subtract(Duration(days: 89))), endOfDay(now)];
      case DateRangePeriod.lastYear:
        return [
          startOfYear(DateTime(now.year - 1, 1, 1)),
          endOfYear(DateTime(now.year - 1, 12, 31))
        ];
    }
  }
}

enum DateRangePeriod {
  today,
  thisWeek,
  thisMonth,
  thisQuarter,
  thisYear,
  last7Days,
  last30Days,
  last90Days,
  lastYear,
}

extension DateRangePeriodExtension on DateRangePeriod {
  String get displayName {
    switch (this) {
      case DateRangePeriod.today:
        return 'Today';
      case DateRangePeriod.thisWeek:
        return 'This Week';
      case DateRangePeriod.thisMonth:
        return 'This Month';
      case DateRangePeriod.thisQuarter:
        return 'This Quarter';
      case DateRangePeriod.thisYear:
        return 'This Year';
      case DateRangePeriod.last7Days:
        return 'Last 7 Days';
      case DateRangePeriod.last30Days:
        return 'Last 30 Days';
      case DateRangePeriod.last90Days:
        return 'Last 90 Days';
      case DateRangePeriod.lastYear:
        return 'Last Year';
    }
  }
}

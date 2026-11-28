import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../database/drift_service.dart';
import 'notification_service.dart';
import 'notification_helper.dart';
import '../security/secure_storage_service.dart';
import '../../utils/secure_logger.dart';

/// Background notification scheduler for periodic summaries
class NotificationScheduler {
  static Timer? _dailyTimer;
  static Timer? _weeklyTimer;
  static Timer? _monthlyTimer;
  static bool _isInitialized = false;

  // Storage keys to track last scheduled times
  static const String _lastDailyScheduleKey = 'last_daily_summary_schedule';
  static const String _lastWeeklyScheduleKey = 'last_weekly_summary_schedule';
  static const String _lastMonthlyScheduleKey = 'last_monthly_summary_schedule';

  /// Initialize the notification scheduler
  static Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));

    // App startup: restore creditor/debtor due-date reminders and re-check
    // budget thresholds and savings milestones (those alerts are not persisted).
    await NotificationHelper.scheduleAllReminders();

    // Start timers
    _startDailyScheduler();
    _startWeeklyScheduler();
    _startMonthlyScheduler();

    _isInitialized = true;
    SecureLogger.info('Notification scheduler initialized');
  }

  /// Start daily scheduler (runs every hour to check if daily summary should be sent)
  static void _startDailyScheduler() {
    _dailyTimer?.cancel();
    _dailyTimer = Timer.periodic(const Duration(hours: 1), (_) {
      _scheduleDailySummaryIfNeeded();
    });
  }

  /// Start weekly scheduler (runs every 6 hours to check if weekly summary should be sent)
  static void _startWeeklyScheduler() {
    _weeklyTimer?.cancel();
    _weeklyTimer = Timer.periodic(const Duration(hours: 6), (_) {
      _scheduleWeeklySummaryIfNeeded();
    });
  }

  /// Start monthly scheduler (runs every 12 hours to check if monthly summary should be sent)
  static void _startMonthlyScheduler() {
    _monthlyTimer?.cancel();
    _monthlyTimer = Timer.periodic(const Duration(hours: 12), (_) {
      _scheduleMonthlySummaryIfNeeded();
    });
  }

  /// Schedule daily summary if enabled and not already scheduled today
  static Future<void> _scheduleDailySummaryIfNeeded() async {
    try {
      // Check if daily summaries are enabled
      final isEnabled = await NotificationHelper.isNotificationTypeEnabled(
        NotificationType.dailySummaries,
      );

      if (!isEnabled) return;

      // Check if we already scheduled a daily summary today
      final lastScheduled = await _getLastScheduledTime(_lastDailyScheduleKey);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      if (lastScheduled != null && lastScheduled.isAfter(today)) {
        return; // Already scheduled today
      }

      // Calculate totals for the day
      final db = DriftService.instance;
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Get today's income
      final allIncomes = await (db.select(db.incomes)).get();
      final incomes = allIncomes
          .where((i) =>
              i.dateEarned
                  .isAfter(startOfDay.subtract(const Duration(seconds: 1))) &&
              i.dateEarned.isBefore(endOfDay))
          .toList();

      final totalIncome = incomes.fold<double>(
        0,
        (sum, income) => sum + (income.baseAmount ?? income.amount),
      );

      // Get today's expenses
      final allExpenses = await (db.select(db.expenses)).get();
      final expenses = allExpenses
          .where((e) =>
              e.dateSpent
                  .isAfter(startOfDay.subtract(const Duration(seconds: 1))) &&
              e.dateSpent.isBefore(endOfDay))
          .toList();

      final totalExpense = expenses.fold<double>(
        0,
        (sum, expense) => sum + (expense.baseAmount ?? expense.amount),
      );

      // Schedule the daily summary
      await NotificationHelper.sendDailySummary(totalIncome, totalExpense);

      // Update last scheduled time
      await _setLastScheduledTime(_lastDailyScheduleKey, now);

      SecureLogger.info('Daily summary scheduled for ${now.toIso8601String()}');
    } catch (e) {
      SecureLogger.error('Failed to schedule daily summary', error: e);
    }
  }

  /// Schedule weekly summary if enabled and not already scheduled this week
  static Future<void> _scheduleWeeklySummaryIfNeeded() async {
    try {
      // Check if weekly summaries are enabled
      final isEnabled = await NotificationHelper.isNotificationTypeEnabled(
        NotificationType.weeklySummaries,
      );

      if (!isEnabled) return;

      // Check if we already scheduled a weekly summary this week
      final lastScheduled = await _getLastScheduledTime(_lastWeeklyScheduleKey);
      final now = DateTime.now();

      if (lastScheduled != null) {
        final daysSinceLastSchedule = now.difference(lastScheduled).inDays;
        if (daysSinceLastSchedule < 7) {
          return; // Already scheduled this week
        }
      }

      // Calculate totals for the week
      final db = DriftService.instance;
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      final weekEnd = weekStart.add(const Duration(days: 7));

      // Get this week's income
      final allIncomes = await (db.select(db.incomes)).get();
      final incomes = allIncomes
          .where((i) =>
              i.dateEarned
                  .isAfter(weekStart.subtract(const Duration(seconds: 1))) &&
              i.dateEarned.isBefore(weekEnd))
          .toList();

      final totalIncome = incomes.fold<double>(
        0,
        (sum, income) => sum + (income.baseAmount ?? income.amount),
      );

      // Get this week's expenses
      final allExpenses = await (db.select(db.expenses)).get();
      final expenses = allExpenses
          .where((e) =>
              e.dateSpent
                  .isAfter(weekStart.subtract(const Duration(seconds: 1))) &&
              e.dateSpent.isBefore(weekEnd))
          .toList();

      final totalExpense = expenses.fold<double>(
        0,
        (sum, expense) => sum + (expense.baseAmount ?? expense.amount),
      );

      // Schedule the weekly summary
      await NotificationHelper.sendWeeklySummary(
        totalIncome,
        totalExpense,
        weekStart,
      );

      // Update last scheduled time
      await _setLastScheduledTime(_lastWeeklyScheduleKey, now);

      SecureLogger.info(
          'Weekly summary scheduled for ${now.toIso8601String()}');
    } catch (e) {
      SecureLogger.error('Failed to schedule weekly summary', error: e);
    }
  }

  /// Schedule monthly summary if enabled and not already scheduled this month
  static Future<void> _scheduleMonthlySummaryIfNeeded() async {
    try {
      // Check if monthly summaries are enabled
      final isEnabled = await NotificationHelper.isNotificationTypeEnabled(
        NotificationType.monthlySummaries,
      );

      if (!isEnabled) return;

      // Check if we already scheduled a monthly summary this month
      final lastScheduled =
          await _getLastScheduledTime(_lastMonthlyScheduleKey);
      final now = DateTime.now();

      if (lastScheduled != null) {
        final monthsSinceLastSchedule = (now.year - lastScheduled.year) * 12 +
            (now.month - lastScheduled.month);
        if (monthsSinceLastSchedule < 1) {
          return; // Already scheduled this month
        }
      }

      // Calculate totals for the month
      final db = DriftService.instance;
      final monthStart = DateTime(now.year, now.month, 1);
      final monthEnd = DateTime(now.year, now.month + 1, 1);

      // Get this month's income
      final allIncomes = await (db.select(db.incomes)).get();
      final incomes = allIncomes
          .where((i) =>
              i.dateEarned
                  .isAfter(monthStart.subtract(const Duration(seconds: 1))) &&
              i.dateEarned.isBefore(monthEnd))
          .toList();

      final totalIncome = incomes.fold<double>(
        0,
        (sum, income) => sum + (income.baseAmount ?? income.amount),
      );

      // Get this month's expenses
      final allExpenses = await (db.select(db.expenses)).get();
      final expenses = allExpenses
          .where((e) =>
              e.dateSpent
                  .isAfter(monthStart.subtract(const Duration(seconds: 1))) &&
              e.dateSpent.isBefore(monthEnd))
          .toList();

      final totalExpense = expenses.fold<double>(
        0,
        (sum, expense) => sum + (expense.baseAmount ?? expense.amount),
      );

      // Schedule the monthly summary
      await NotificationHelper.sendMonthlySummary(
        totalIncome,
        totalExpense,
        monthStart,
      );

      // Update last scheduled time
      await _setLastScheduledTime(_lastMonthlyScheduleKey, now);

      SecureLogger.info(
          'Monthly summary scheduled for ${now.toIso8601String()}');
    } catch (e) {
      SecureLogger.error('Failed to schedule monthly summary', error: e);
    }
  }

  /// Get the last time a summary was scheduled
  static Future<DateTime?> _getLastScheduledTime(String key) async {
    try {
      final value = await SecureStorageService().get(key);
      if (value == null) return null;
      return DateTime.parse(value);
    } catch (e) {
      return null;
    }
  }

  /// Set the last time a summary was scheduled
  static Future<void> _setLastScheduledTime(String key, DateTime time) async {
    try {
      await SecureStorageService().set(key, time.toIso8601String());
    } catch (e) {
      SecureLogger.error('Failed to set last scheduled time', error: e);
    }
  }

  /// Stop all schedulers
  static void stop() {
    _dailyTimer?.cancel();
    _weeklyTimer?.cancel();
    _monthlyTimer?.cancel();
    _dailyTimer = null;
    _weeklyTimer = null;
    _monthlyTimer = null;
    _isInitialized = false;
    SecureLogger.info('Notification scheduler stopped');
  }

  /// Manually trigger all summary checks
  static Future<void> triggerAllChecks() async {
    await _scheduleDailySummaryIfNeeded();
    await _scheduleWeeklySummaryIfNeeded();
    await _scheduleMonthlySummaryIfNeeded();
    SecureLogger.info('All notification summary checks triggered manually');
  }

  /// Reset scheduler history (useful for testing)
  static Future<void> resetHistory() async {
    await SecureStorageService().delete(_lastDailyScheduleKey);
    await SecureStorageService().delete(_lastWeeklyScheduleKey);
    await SecureStorageService().delete(_lastMonthlyScheduleKey);
    SecureLogger.info('Notification scheduler history reset');
  }

  /// Check if scheduler is running
  static bool get isRunning => _isInitialized;
}

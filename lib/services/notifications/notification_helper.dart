import 'package:personal_ventures/services/database/drift_service.dart';
import 'package:personal_ventures/services/notifications/notification_service.dart';
import 'package:personal_ventures/services/security/secure_storage_service.dart';
import 'package:personal_ventures/utils/secure_logger.dart';

/// Helper class to integrate notifications throughout the app
class NotificationHelper {
  /// Trigger notifications after creating/updating a budget
  static Future<void> handleBudgetChange(BudgetData budget) async {
    try {
      await NotificationService.scheduleBudgetThresholdAlert(budget);
      SecureLogger.info('Budget notification scheduled for ${budget.name}');
    } catch (e) {
      SecureLogger.error('Failed to schedule budget notification', error: e);
    }
  }

  /// Trigger notifications after creating/updating a creditor
  static Future<void> handleCreditorChange(CreditorData creditor) async {
    try {
      await NotificationService.scheduleCreditorDueDateReminder(creditor);
      SecureLogger.info('Creditor reminder scheduled for ${creditor.name}');
    } catch (e) {
      SecureLogger.error('Failed to schedule creditor reminder', error: e);
    }
  }

  /// Trigger notifications after creating/updating a debtor
  static Future<void> handleDebtorChange(DebtorData debtor) async {
    try {
      await NotificationService.scheduleDebtorRepaymentReminder(debtor);
      SecureLogger.info('Debtor reminder scheduled for ${debtor.name}');
    } catch (e) {
      SecureLogger.error('Failed to schedule debtor reminder', error: e);
    }
  }

  /// Trigger notifications after updating savings
  static Future<void> handleSavingsChange(SavingsAccountData savings) async {
    try {
      await NotificationService.scheduleSavingsGoalMilestone(savings);
      SecureLogger.info('Savings milestone checked for ${savings.accountName}');
    } catch (e) {
      SecureLogger.error('Failed to schedule savings milestone', error: e);
    }
  }

  /// Trigger notifications after updating investment
  static Future<void> handleInvestmentChange(
    InvestmentData investment,
    double previousValue,
  ) async {
    try {
      await NotificationService.scheduleInvestmentUpdate(investment, previousValue);
      SecureLogger.info('Investment update checked for ${investment.name}');
    } catch (e) {
      SecureLogger.error('Failed to schedule investment update', error: e);
    }
  }

  /// Cancel creditor notification when payment is made
  static Future<void> handleCreditorPayment(int creditorId) async {
    try {
      await NotificationService.cancelCreditorNotification(creditorId);
      SecureLogger.info('Creditor notification cancelled for ID: $creditorId');
    } catch (e) {
      SecureLogger.error('Failed to cancel creditor notification', error: e);
    }
  }

  /// Cancel debtor notification when repayment is received
  static Future<void> handleDebtorRepayment(int debtorId) async {
    try {
      await NotificationService.cancelDebtorNotification(debtorId);
      SecureLogger.info('Debtor notification cancelled for ID: $debtorId');
    } catch (e) {
      SecureLogger.error('Failed to cancel debtor notification', error: e);
    }
  }

  /// Schedule all financial reminders
  static Future<void> scheduleAllReminders() async {
    try {
      final db = DriftService.instance;

      // Schedule creditor reminders
      await NotificationService.scheduleAllCreditorReminders(db);

      // Schedule debtor reminders
      await NotificationService.scheduleAllDebtorReminders(db);

      // Check budget thresholds
      await NotificationService.checkAllBudgetThresholds(db);

      // Check savings milestones
      await NotificationService.checkAllSavingsMilestones(db);

      SecureLogger.info('All financial reminders scheduled successfully');
    } catch (e) {
      SecureLogger.error('Failed to schedule all reminders', error: e);
    }
  }

  /// Send daily financial summary
  static Future<void> sendDailySummary(
    double totalIncome,
    double totalExpense,
  ) async {
    try {
      await NotificationService.scheduleDailySummary(
        totalIncome,
        totalExpense,
        DateTime.now(),
      );
      SecureLogger.info('Daily summary notification scheduled');
    } catch (e) {
      SecureLogger.error('Failed to schedule daily summary', error: e);
    }
  }

  /// Send weekly financial summary
  static Future<void> sendWeeklySummary(
    double totalIncome,
    double totalExpense,
    DateTime weekStart,
  ) async {
    try {
      await NotificationService.scheduleWeeklySummary(
        totalIncome,
        totalExpense,
        weekStart,
      );
      SecureLogger.info('Weekly summary notification scheduled');
    } catch (e) {
      SecureLogger.error('Failed to schedule weekly summary', error: e);
    }
  }

  /// Send monthly financial summary
  static Future<void> sendMonthlySummary(
    double totalIncome,
    double totalExpense,
    DateTime monthStart,
  ) async {
    try {
      await NotificationService.scheduleMonthlySummary(
        totalIncome,
        totalExpense,
        monthStart,
      );
      SecureLogger.info('Monthly summary notification scheduled');
    } catch (e) {
      SecureLogger.error('Failed to schedule monthly summary', error: e);
    }
  }

  /// Check if notifications are enabled for a specific type
  static Future<bool> isNotificationTypeEnabled(NotificationType type) async {
    try {
      final settings = await NotificationService.getSettings();
      return settings.isNotificationTypeEnabled(type);
    } catch (e) {
      SecureLogger.error('Failed to check notification type enabled', error: e);
      return false;
    }
  }

  /// Get current notification settings
  static Future<NotificationSettings> getSettings() async {
    try {
      return await NotificationService.getSettings();
    } catch (e) {
      SecureLogger.error('Failed to get notification settings', error: e);
      return const NotificationSettings();
    }
  }

  /// Update notification settings
  static Future<void> updateSettings(NotificationSettings settings) async {
    try {
      await NotificationService.saveSettings(settings);
      SecureLogger.info('Notification settings updated');

      // Reschedule reminders if needed
      await scheduleAllReminders();
    } catch (e) {
      SecureLogger.error('Failed to update notification settings', error: e);
    }
  }

  /// Check if user has granted notification permissions
  static Future<bool> hasPermissions() async {
    try {
      return await NotificationService.checkPermissions();
    } catch (e) {
      SecureLogger.error('Failed to check notification permissions', error: e);
      return false;
    }
  }

  /// Request notification permissions from user
  static Future<bool> requestPermissions() async {
    try {
      final granted = await NotificationService.requestPermissions();

      if (granted) {
        SecureLogger.info('Notification permissions granted');

        // Schedule initial reminders after permissions are granted
        await scheduleAllReminders();
      } else {
        SecureLogger.warning('Notification permissions denied');
      }

      return granted;
    } catch (e) {
      SecureLogger.error('Failed to request notification permissions', error: e);
      return false;
    }
  }

  /// Clear all notifications (useful for logout or data reset)
  static Future<void> clearAllNotifications() async {
    try {
      await NotificationService.cancelAllNotifications();
      SecureLogger.info('All notifications cleared');
    } catch (e) {
      SecureLogger.error('Failed to clear all notifications', error: e);
    }
  }

  /// Clear notifications of a specific type
  static Future<void> clearNotificationsByType(NotificationType type) async {
    try {
      await NotificationService.cancelNotificationsByType(type);
      SecureLogger.info('Notifications cleared for type: $type');
    } catch (e) {
      SecureLogger.error('Failed to clear notifications by type', error: e);
    }
  }

  /// Check if this is first time using notifications and show onboarding
  static Future<bool> shouldShowNotificationOnboarding() async {
    try {
      final hasOnboarded = await SecureStorageService()
          .containsKey('notification_onboarding_complete');
      return !hasOnboarded;
    } catch (e) {
      return false;
    }
  }

  /// Mark notification onboarding as complete
  static Future<void> markOnboardingComplete() async {
    try {
      await SecureStorageService()
          .set('notification_onboarding_complete', 'true');
    } catch (e) {
      SecureLogger.error('Failed to mark notification onboarding complete', error: e);
    }
  }
}
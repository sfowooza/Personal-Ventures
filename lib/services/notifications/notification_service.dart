import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:permission_handler/permission_handler.dart';
import '../database/drift_service.dart';
import '../security/secure_storage_service.dart';

/// Notification types available in the app
enum NotificationType {
  budgetAlerts,
  creditorReminders,
  debtorReminders,
  savingsGoals,
  investmentUpdates,
  monthlySummaries,
  dailySummaries,
  weeklySummaries,
}

/// Notification priority levels
enum NotificationPriority {
  low,
  normal,
  high,
  urgent,
}

/// Notification settings model
class NotificationSettings {
  final bool budgetAlerts;
  final bool creditorReminders;
  final bool debtorReminders;
  final bool savingsGoals;
  final bool investmentUpdates;
  final bool monthlySummaries;
  final bool dailySummaries;
  final bool weeklySummaries;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final String reminderTime; // Format: "HH:MM"
  final int budgetAlertThreshold; // Percentage

  const NotificationSettings({
    this.budgetAlerts = true,
    this.creditorReminders = true,
    this.debtorReminders = true,
    this.savingsGoals = true,
    this.investmentUpdates = true,
    this.monthlySummaries = false,
    this.dailySummaries = false,
    this.weeklySummaries = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.reminderTime = '09:00',
    this.budgetAlertThreshold = 80,
  });

  NotificationSettings copyWith({
    bool? budgetAlerts,
    bool? creditorReminders,
    bool? debtorReminders,
    bool? savingsGoals,
    bool? investmentUpdates,
    bool? monthlySummaries,
    bool? dailySummaries,
    bool? weeklySummaries,
    bool? soundEnabled,
    bool? vibrationEnabled,
    String? reminderTime,
    int? budgetAlertThreshold,
  }) {
    return NotificationSettings(
      budgetAlerts: budgetAlerts ?? this.budgetAlerts,
      creditorReminders: creditorReminders ?? this.creditorReminders,
      debtorReminders: debtorReminders ?? this.debtorReminders,
      savingsGoals: savingsGoals ?? this.savingsGoals,
      investmentUpdates: investmentUpdates ?? this.investmentUpdates,
      monthlySummaries: monthlySummaries ?? this.monthlySummaries,
      dailySummaries: dailySummaries ?? this.dailySummaries,
      weeklySummaries: weeklySummaries ?? this.weeklySummaries,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      budgetAlertThreshold: budgetAlertThreshold ?? this.budgetAlertThreshold,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'budgetAlerts': budgetAlerts,
      'creditorReminders': creditorReminders,
      'debtorReminders': debtorReminders,
      'savingsGoals': savingsGoals,
      'investmentUpdates': investmentUpdates,
      'monthlySummaries': monthlySummaries,
      'dailySummaries': dailySummaries,
      'weeklySummaries': weeklySummaries,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
      'reminderTime': reminderTime,
      'budgetAlertThreshold': budgetAlertThreshold,
    };
  }

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      budgetAlerts: json['budgetAlerts'] ?? true,
      creditorReminders: json['creditorReminders'] ?? true,
      debtorReminders: json['debtorReminders'] ?? true,
      savingsGoals: json['savingsGoals'] ?? true,
      investmentUpdates: json['investmentUpdates'] ?? true,
      monthlySummaries: json['monthlySummaries'] ?? false,
      dailySummaries: json['dailySummaries'] ?? false,
      weeklySummaries: json['weeklySummaries'] ?? true,
      soundEnabled: json['soundEnabled'] ?? true,
      vibrationEnabled: json['vibrationEnabled'] ?? true,
      reminderTime: json['reminderTime'] ?? '09:00',
      budgetAlertThreshold: json['budgetAlertThreshold'] ?? 80,
    );
  }

  bool isNotificationTypeEnabled(NotificationType type) {
    switch (type) {
      case NotificationType.budgetAlerts:
        return budgetAlerts;
      case NotificationType.creditorReminders:
        return creditorReminders;
      case NotificationType.debtorReminders:
        return debtorReminders;
      case NotificationType.savingsGoals:
        return savingsGoals;
      case NotificationType.investmentUpdates:
        return investmentUpdates;
      case NotificationType.monthlySummaries:
        return monthlySummaries;
      case NotificationType.dailySummaries:
        return dailySummaries;
      case NotificationType.weeklySummaries:
        return weeklySummaries;
    }
  }
}

/// Enhanced notification service with comprehensive features
class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static NotificationSettings? _cachedSettings;

  // Storage keys
  static const String _settingsKey = 'notification_settings';
  static const String _permissionsRequestedKey =
      'notification_permissions_requested';

  // Notification channel IDs
  static const String _budgetAlertsChannel = 'budget_alerts';
  static const String _creditorRemindersChannel = 'creditor_reminders';
  static const String _debtorRemindersChannel = 'debtor_reminders';
  static const String _savingsGoalsChannel = 'savings_goals';
  static const String _investmentUpdatesChannel = 'investment_updates';
  static const String _summariesChannel = 'financial_summaries';

  // Notification ID ranges (to avoid conflicts)
  static const int _budgetAlertIdBase = 3000;
  static const int _creditorReminderIdBase = 1000;
  static const int _debtorReminderIdBase = 2000;
  static const int _savingsGoalIdBase = 4000;
  static const int _investmentUpdateIdBase = 5000;
  static const int _summaryIdBase = 6000;

  /// Initialize the notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    // Initialize timezone database
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));

    // Android initialization settings
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false, // We'll request permissions manually
      requestBadgePermission: true,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize the plugin
    await _notifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Create notification channels
    await _createNotificationChannels();

    _initialized = true;
  }

  /// Handle notification tap
  static void _onNotificationTap(NotificationResponse response) {
    // Navigate to relevant screen based on notification payload
    debugPrint('Notification tapped: ${response.payload}');
    // TODO: Implement navigation logic based on payload
  }

  /// Create all notification channels
  static Future<void> _createNotificationChannels() async {
    final channels = [
      // Budget Alerts Channel
      AndroidNotificationChannel(
        _budgetAlertsChannel,
        'Budget Alerts',
        description: 'Alerts when budget thresholds are reached',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      ),
      // Creditor Reminders Channel
      AndroidNotificationChannel(
        _creditorRemindersChannel,
        'Creditor Reminders',
        description: 'Reminders for creditor due dates',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      ),
      // Debtor Reminders Channel
      AndroidNotificationChannel(
        _debtorRemindersChannel,
        'Debtor Reminders',
        description: 'Reminders for debtor repayment dates',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      ),
      // Savings Goals Channel
      AndroidNotificationChannel(
        _savingsGoalsChannel,
        'Savings Goals',
        description: 'Progress updates and milestones for savings goals',
        importance: Importance.defaultImportance,
        enableVibration: true,
        playSound: true,
      ),
      // Investment Updates Channel
      AndroidNotificationChannel(
        _investmentUpdatesChannel,
        'Investment Updates',
        description: 'Updates on investment value changes',
        importance: Importance.defaultImportance,
        enableVibration: false,
        playSound: false,
      ),
      // Financial Summaries Channel
      AndroidNotificationChannel(
        _summariesChannel,
        'Financial Summaries',
        description: 'Daily, weekly, and monthly financial reports',
        importance: Importance.low,
        enableVibration: false,
        playSound: false,
      ),
    ];

    // Create all channels
    for (final channel in channels) {
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }

  /// Request notification permissions
  static Future<bool> requestPermissions() async {
    // Check if we've already requested permissions
    final alreadyRequested =
        await SecureStorageService().containsKey(_permissionsRequestedKey);

    if (alreadyRequested) {
      return await checkPermissions();
    }

    // Android permissions
    final androidStatus = await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // iOS permissions
    final iosStatus = await _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    // Mark that we've requested permissions
    await SecureStorageService()
        .set(_permissionsRequestedKey, DateTime.now().toIso8601String());

    // Return true if any platform granted permissions
    return (androidStatus ?? false) || (iosStatus ?? false);
  }

  /// Check if notifications are enabled
  static Future<bool> checkPermissions() async {
    // Android
    final androidStatus = await _notifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.areNotificationsEnabled() ??
        false;

    // iOS
    final iosSettings = await _notifications
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.checkPermissions() ??
        null;

    final iosGranted = iosSettings?.isEnabled ?? false;

    return androidStatus || iosGranted;
  }

  /// Load notification settings from secure storage
  static Future<NotificationSettings> getSettings() async {
    if (_cachedSettings != null) return _cachedSettings!;

    final settingsJson = await SecureStorageService().get(_settingsKey);

    if (settingsJson == null) {
      _cachedSettings = const NotificationSettings();
      return _cachedSettings!;
    }

    try {
      final json = jsonDecode(settingsJson) as Map<String, dynamic>;
      _cachedSettings = NotificationSettings.fromJson(json);
      return _cachedSettings!;
    } catch (e) {
      debugPrint('Error loading notification settings: $e');
      _cachedSettings = const NotificationSettings();
      return _cachedSettings!;
    }
  }

  /// Save notification settings to secure storage
  static Future<void> saveSettings(NotificationSettings settings) async {
    final settingsJson = jsonEncode(settings.toJson());
    await SecureStorageService().set(_settingsKey, settingsJson);
    _cachedSettings = settings;
  }

  /// Schedule creditor due date reminder
  static Future<void> scheduleCreditorDueDateReminder(
      CreditorData creditor) async {
    final settings = await getSettings();
    if (!settings.creditorReminders) return;

    if (creditor.dueDate == null) return;

    final remaining = creditor.amountOwed - creditor.amountPaid;
    if (remaining <= 0) return;

    // Schedule reminder 1 day before due date
    final scheduledDate = tz.TZDateTime.from(
      creditor.dueDate!.subtract(const Duration(days: 1)),
      tz.local,
    );

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final notificationId = _creditorReminderIdBase + creditor.id;

    await _notifications.zonedSchedule(
      notificationId,
      'Creditor Due Date Reminder',
      'Payment of ${creditor.name} is due tomorrow. Remaining: ${remaining.toStringAsFixed(0)}',
      scheduledDate,
      _getNotificationDetails(
        _creditorRemindersChannel,
        NotificationPriority.high,
        settings,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'creditor_${creditor.id}',
    );
  }

  /// Schedule debtor repayment reminder
  static Future<void> scheduleDebtorRepaymentReminder(DebtorData debtor) async {
    final settings = await getSettings();
    if (!settings.debtorReminders) return;

    if (debtor.repaymentDate == null) return;

    final remaining = debtor.amountOwed - debtor.amountRepaid;
    if (remaining <= 0) return;

    // Schedule reminder 1 day before repayment date
    final scheduledDate = tz.TZDateTime.from(
      debtor.repaymentDate!.subtract(const Duration(days: 1)),
      tz.local,
    );

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final notificationId = _debtorReminderIdBase + debtor.id;

    await _notifications.zonedSchedule(
      notificationId,
      'Debtor Repayment Reminder',
      '${debtor.name} owes you. Repayment due tomorrow. Remaining: ${remaining.toStringAsFixed(0)}',
      scheduledDate,
      _getNotificationDetails(
        _debtorRemindersChannel,
        NotificationPriority.high,
        settings,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'debtor_${debtor.id}',
    );
  }

  /// Show budget alerts for the configured threshold tier and an explicit
  /// 100% "exceeded" tier. Notification IDs include the tier, so crossing the
  /// same tier again replaces the previous alert instead of stacking copies.
  static Future<void> scheduleBudgetThresholdAlert(BudgetData budget) async {
    final settings = await getSettings();
    if (!settings.budgetAlerts) return;

    if (budget.amount <= 0) return;

    final percentage = (budget.spent / budget.amount) * 100;
    final warningThreshold =
        settings.budgetAlertThreshold.clamp(1, 100).toInt();

    for (final threshold in <int>{warningThreshold, 100}) {
      if (percentage < threshold) continue;

      final notificationId = _budgetAlertIdBase + budget.id + threshold;
      final isExceeded = threshold >= 100;
      final title = isExceeded ? 'Budget Exceeded' : 'Budget Alert';
      final message = isExceeded
          ? 'You have exceeded your ${budget.name} budget! Spent: ${percentage.toStringAsFixed(0)}%'
          : 'You have used ${percentage.toStringAsFixed(0)}% of your ${budget.name} budget';

      await _notifications.show(
        notificationId,
        title,
        message,
        _getNotificationDetails(
          _budgetAlertsChannel,
          isExceeded ? NotificationPriority.urgent : NotificationPriority.high,
          settings,
        ),
        payload: 'budget_${budget.id}',
      );
    }
  }

  /// Schedule savings goal milestone notification
  static Future<void> scheduleSavingsGoalMilestone(
    SavingsAccountData savings,
  ) async {
    final settings = await getSettings();
    if (!settings.savingsGoals) return;

    if (savings.targetAmount == 0) return;

    final percentage = (savings.currentBalance / savings.targetAmount) * 100;

    // Check milestone levels (25%, 50%, 75%, 100%)
    final milestones = [25, 50, 75, 100];
    for (final milestone in milestones) {
      if (percentage >= milestone && percentage < milestone + 5) {
        final notificationId = _savingsGoalIdBase + savings.id + milestone;

        String title;
        String message;

        if (percentage >= 100) {
          title = '🎉 Savings Goal Achieved!';
          message =
              'Congratulations! You\'ve reached your ${savings.accountName} savings goal of ${savings.targetAmount.toStringAsFixed(0)}!';
        } else {
          title = '💰 Savings Milestone';
          message =
              'You\'ve reached ${milestone}% of your ${savings.accountName} savings goal!';
        }

        await _notifications.show(
          notificationId,
          title,
          message,
          _getNotificationDetails(
            _savingsGoalsChannel,
            percentage >= 100
                ? NotificationPriority.high
                : NotificationPriority.normal,
            settings,
          ),
          payload: 'savings_${savings.id}',
        );

        break;
      }
    }
  }

  /// Schedule investment value update notification
  static Future<void> scheduleInvestmentUpdate(
    InvestmentData investment,
    double previousValue,
  ) async {
    final settings = await getSettings();
    if (!settings.investmentUpdates) return;

    final change = investment.currentValue - previousValue;
    final percentageChange = (change / previousValue) * 100;

    // Only notify for significant changes (>5%)
    if (percentageChange.abs() < 5) return;

    final notificationId = _investmentUpdateIdBase + investment.id;

    final isPositive = change >= 0;
    final emoji = isPositive ? '📈' : '📉';
    final trend = isPositive ? 'increased' : 'decreased';

    final title = '$emoji Investment Update';
    final message =
        '${investment.name} has $trend by ${percentageChange.abs().toStringAsFixed(1)}%. '
        'Current value: ${investment.currentValue.toStringAsFixed(2)}';

    await _notifications.show(
      notificationId,
      title,
      message,
      _getNotificationDetails(
        _investmentUpdatesChannel,
        NotificationPriority.normal,
        settings,
      ),
      payload: 'investment_${investment.id}',
    );
  }

  /// Schedule daily financial summary
  static Future<void> scheduleDailySummary(
    double totalIncome,
    double totalExpense,
    DateTime date,
  ) async {
    final settings = await getSettings();
    if (!settings.dailySummaries) return;

    final parts = settings.reminderTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final scheduledDate = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    ).add(const Duration(days: 1)); // Schedule for next day

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final notificationId = _summaryIdBase + date.day + (date.month * 100);

    final netAmount = totalIncome - totalExpense;
    final emoji = netAmount >= 0 ? '💰' : '💸';

    await _notifications.zonedSchedule(
      notificationId,
      '$emoji Daily Financial Summary',
      'Income: ${totalIncome.toStringAsFixed(2)} | Expenses: ${totalExpense.toStringAsFixed(2)} | Net: ${netAmount.toStringAsFixed(2)}',
      scheduledDate,
      _getNotificationDetails(
        _summariesChannel,
        NotificationPriority.low,
        settings,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'daily_summary_${date.toIso8601String()}',
    );
  }

  /// Schedule weekly financial summary
  static Future<void> scheduleWeeklySummary(
    double totalIncome,
    double totalExpense,
    DateTime weekStart,
  ) async {
    final settings = await getSettings();
    if (!settings.weeklySummaries) return;

    final parts = settings.reminderTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    // Schedule for next week's same day
    final scheduledDate = tz.TZDateTime(
      tz.local,
      weekStart.year,
      weekStart.month,
      weekStart.day,
      hour,
      minute,
    ).add(const Duration(days: 7));

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final notificationId =
        _summaryIdBase + weekStart.day + (weekStart.month * 100) + 10000;

    final netAmount = totalIncome - totalExpense;
    final emoji = netAmount >= 0 ? '📊' : '📉';

    await _notifications.zonedSchedule(
      notificationId,
      '$emoji Weekly Financial Summary',
      'This week: Income ${totalIncome.toStringAsFixed(2)} | Expenses ${totalExpense.toStringAsFixed(2)} | Net ${netAmount.toStringAsFixed(2)}',
      scheduledDate,
      _getNotificationDetails(
        _summariesChannel,
        NotificationPriority.low,
        settings,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'weekly_summary_${weekStart.toIso8601String()}',
    );
  }

  /// Schedule monthly financial summary
  static Future<void> scheduleMonthlySummary(
    double totalIncome,
    double totalExpense,
    DateTime monthStart,
  ) async {
    final settings = await getSettings();
    if (!settings.monthlySummaries) return;

    final parts = settings.reminderTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    // Schedule for next month's same day
    final scheduledDate = tz.TZDateTime(
      tz.local,
      monthStart.year,
      monthStart.month,
      monthStart.day,
      hour,
      minute,
    ).add(const Duration(days: 30));

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final notificationId =
        _summaryIdBase + monthStart.day + (monthStart.month * 100) + 20000;

    final netAmount = totalIncome - totalExpense;
    final emoji = netAmount >= 0 ? '📈' : '📉';

    await _notifications.zonedSchedule(
      notificationId,
      '$emoji Monthly Financial Summary',
      'This month: Income ${totalIncome.toStringAsFixed(2)} | Expenses ${totalExpense.toStringAsFixed(2)} | Net ${netAmount.toStringAsFixed(2)}',
      scheduledDate,
      _getNotificationDetails(
        _summariesChannel,
        NotificationPriority.low,
        settings,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'monthly_summary_${monthStart.toIso8601String()}',
    );
  }

  /// Cancel a specific notification
  static Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// Cancel all notifications of a specific type
  static Future<void> cancelNotificationsByType(NotificationType type) async {
    int idBase;
    int maxId;

    switch (type) {
      case NotificationType.budgetAlerts:
        idBase = _budgetAlertIdBase;
        maxId = idBase + 1000;
        break;
      case NotificationType.creditorReminders:
        idBase = _creditorReminderIdBase;
        maxId = idBase + 1000;
        break;
      case NotificationType.debtorReminders:
        idBase = _debtorReminderIdBase;
        maxId = idBase + 1000;
        break;
      case NotificationType.savingsGoals:
        idBase = _savingsGoalIdBase;
        maxId = idBase + 1000;
        break;
      case NotificationType.investmentUpdates:
        idBase = _investmentUpdateIdBase;
        maxId = idBase + 1000;
        break;
      case NotificationType.monthlySummaries:
      case NotificationType.dailySummaries:
      case NotificationType.weeklySummaries:
        idBase = _summaryIdBase;
        maxId = idBase + 30000;
        break;
    }

    for (int id = idBase; id < maxId; id++) {
      await _notifications.cancel(id);
    }
  }

  /// Get notification details based on priority and settings
  static NotificationDetails _getNotificationDetails(
    String channelId,
    NotificationPriority priority,
    NotificationSettings settings,
  ) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      _getChannelName(channelId),
      channelDescription: _getChannelDescription(channelId),
      importance: _getImportance(priority),
      priority: _getPriority(priority),
      enableVibration: settings.vibrationEnabled,
      playSound: settings.soundEnabled,
      styleInformation: BigTextStyleInformation(''),
      icon: '@mipmap/ic_launcher',
    );

    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: settings.soundEnabled,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  static String _getChannelName(String channelId) {
    switch (channelId) {
      case _budgetAlertsChannel:
        return 'Budget Alerts';
      case _creditorRemindersChannel:
        return 'Creditor Reminders';
      case _debtorRemindersChannel:
        return 'Debtor Reminders';
      case _savingsGoalsChannel:
        return 'Savings Goals';
      case _investmentUpdatesChannel:
        return 'Investment Updates';
      case _summariesChannel:
        return 'Financial Summaries';
      default:
        return 'Notifications';
    }
  }

  static String _getChannelDescription(String channelId) {
    switch (channelId) {
      case _budgetAlertsChannel:
        return 'Alerts when budget thresholds are reached';
      case _creditorRemindersChannel:
        return 'Reminders for creditor due dates';
      case _debtorRemindersChannel:
        return 'Reminders for debtor repayment dates';
      case _savingsGoalsChannel:
        return 'Progress updates and milestones for savings goals';
      case _investmentUpdatesChannel:
        return 'Updates on investment value changes';
      case _summariesChannel:
        return 'Daily, weekly, and monthly financial reports';
      default:
        return 'App notifications';
    }
  }

  static Importance _getImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.normal:
        return Importance.defaultImportance;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.urgent:
        return Importance.max;
    }
  }

  static Priority _getPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.normal:
        return Priority.defaultPriority;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.urgent:
        return Priority.max;
    }
  }

  // ==================== Batch Operations ====================

  /// Schedule all creditor reminders
  static Future<void> scheduleAllCreditorReminders(AppDatabase db) async {
    final creditors = await (db.select(db.creditors)
          ..where((tbl) => tbl.status.equals('active')))
        .get();

    for (final creditor in creditors) {
      await scheduleCreditorDueDateReminder(creditor);
    }
  }

  /// Schedule all debtor reminders
  static Future<void> scheduleAllDebtorReminders(AppDatabase db) async {
    final debtors = await (db.select(db.debtors)
          ..where((tbl) => tbl.status.equals('active')))
        .get();

    for (final debtor in debtors) {
      await scheduleDebtorRepaymentReminder(debtor);
    }
  }

  /// Check all budget thresholds
  static Future<void> checkAllBudgetThresholds(AppDatabase db) async {
    final budgets = await (db.select(db.budgets)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();

    for (final budget in budgets) {
      await scheduleBudgetThresholdAlert(budget);
    }
  }

  /// Check all savings goals for milestones
  static Future<void> checkAllSavingsMilestones(AppDatabase db) async {
    final savings = await (db.select(db.savingsAccounts)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();

    for (final saving in savings) {
      await scheduleSavingsGoalMilestone(saving);
    }
  }

  /// Cancel creditor notification when payment is made
  static Future<void> cancelCreditorNotification(int creditorId) async {
    final notificationId = _creditorReminderIdBase + creditorId;
    await cancelNotification(notificationId);
  }

  /// Cancel debtor notification when repayment is received
  static Future<void> cancelDebtorNotification(int debtorId) async {
    final notificationId = _debtorReminderIdBase + debtorId;
    await cancelNotification(notificationId);
  }
}

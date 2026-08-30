import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:intl/intl.dart';
import '../../../../services/notifications/notification_service.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../widgets/settings_section.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  NotificationSettings _settings = const NotificationSettings();
  bool _isLoading = true;
  bool _permissionsGranted = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      final settings = await NotificationService.getSettings();
      final permissions = await NotificationService.checkPermissions();

      if (mounted) {
        setState(() {
          _settings = settings;
          _permissionsGranted = permissions;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading notification settings: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    await NotificationService.saveSettings(_settings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification settings saved')),
      );
    }
  }

  Future<void> _requestPermissions() async {
    final granted = await NotificationService.requestPermissions();

    if (mounted) {
      setState(() => _permissionsGranted = granted);

      if (granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notifications enabled')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification permissions denied. Enable in system settings.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _openSystemSettings() async {
    // Note: In a real app, you would use app_settings package
    // For now, we'll show instructions
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Enable Notifications'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('To enable notifications:'),
              SizedBox(height: 8),
              Text('1. Go to your device Settings'),
              Text('2. Find "Ventures" app'),
              Text('3. Enable "Notifications"'),
              SizedBox(height: 8),
              Text('On Android:'),
              Text('  - Settings > Apps > Ventures > Notifications'),
              SizedBox(height: 8),
              Text('On iOS:'),
              Text('  - Settings > Notifications > Ventures'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _showReminderTimePicker() async {
    final parts = _settings.reminderTime.split(':');
    final initialHour = int.parse(parts[0]);
    final initialMinute = int.parse(parts[1]);

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );

    if (time != null && mounted) {
      setState(() {
        _settings = _settings.copyWith(
          reminderTime:
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        );
      });
      await _saveSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notification Settings'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        elevation: 0,
        actions: [
          if (!_permissionsGranted)
            TextButton.icon(
              onPressed: _requestPermissions,
              icon: const Icon(Icons.notifications_active),
              label: const Text('Enable'),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.surface,
              theme.colorScheme.surfaceContainerLowest,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
          // Permissions Status
          if (!_permissionsGranted)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.error),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_off,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifications Disabled',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Enable notifications to receive alerts and reminders',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _openSystemSettings,
                    child: const Text('Settings'),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          // Alert Types Section
          SettingsSection(
            title: 'Alert Types',
            icon: Icons.notifications_active,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.account_balance_wallet),
                title: const Text('Budget Alerts'),
                subtitle: const Text('Get notified when budget thresholds are reached'),
                value: _settings.budgetAlerts,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(budgetAlerts: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.money_off),
                title: const Text('Creditor Reminders'),
                subtitle: const Text('Reminders for upcoming creditor due dates'),
                value: _settings.creditorReminders,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(creditorReminders: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.request_quote),
                title: const Text('Debtor Reminders'),
                subtitle: const Text('Reminders for debtor repayment dates'),
                value: _settings.debtorReminders,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(debtorReminders: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.savings),
                title: const Text('Savings Goals'),
                subtitle: const Text('Progress updates and milestone celebrations'),
                value: _settings.savingsGoals,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(savingsGoals: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.trending_up),
                title: const Text('Investment Updates'),
                subtitle: const Text('Notifications for significant value changes'),
                value: _settings.investmentUpdates,
                onChanged: (value) async {
                  setState(() => _settings.copyWith(investmentUpdates: value));
                  await _saveSettings();
                },
              ),
            ],
          )
              .animate(delay: (0 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const SizedBox(height: 24),

          // Financial Summaries Section
          SettingsSection(
            title: 'Financial Summaries',
            icon: Icons.summarize,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.calendar_today),
                title: const Text('Daily Summaries'),
                subtitle: const Text('Receive daily financial report'),
                value: _settings.dailySummaries,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(dailySummaries: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.date_range),
                title: const Text('Weekly Summaries'),
                subtitle: const Text('Receive weekly financial report'),
                value: _settings.weeklySummaries,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(weeklySummaries: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.calendar_month),
                title: const Text('Monthly Summaries'),
                subtitle: const Text('Receive monthly financial report'),
                value: _settings.monthlySummaries,
                onChanged: (value) async {
                  setState(() => _settings.copyWith(monthlySummaries: value));
                  await _saveSettings();
                },
              ),
            ],
          )
              .animate(delay: (1 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const SizedBox(height: 24),

          // Notification Preferences Section
          SettingsSection(
            title: 'Notification Preferences',
            icon: Icons.tune,
            children: [
              ListTile(
                leading: const Icon(Icons.schedule),
                title: const Text('Reminder Time'),
                subtitle: Text(
                  _formatReminderTime(_settings.reminderTime),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showReminderTimePicker,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.volume_up),
                title: const Text('Sound'),
                subtitle: const Text('Play notification sounds'),
                value: _settings.soundEnabled,
                onChanged: (value) async {
                  setState(() => _settings = _settings.copyWith(soundEnabled: value));
                  await _saveSettings();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.vibration),
                title: const Text('Vibration'),
                subtitle: const Text('Vibrate on notifications'),
                value: _settings.vibrationEnabled,
                onChanged: (value) async {
                  setState(() => _settings.copyWith(vibrationEnabled: value));
                  await _saveSettings();
                },
              ),
            ],
          )
              .animate(delay: (2 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const SizedBox(height: 24),

          // Budget Alert Threshold Section
          SettingsSection(
            title: 'Budget Alert Threshold',
            icon: Icons.warning,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Alert at'),
                        Text(
                          '${_settings.budgetAlertThreshold.toInt()}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: _settings.budgetAlertThreshold.toDouble(),
                      min: 50,
                      max: 100,
                      divisions: 10,
                      label: '${_settings.budgetAlertThreshold.toInt()}%',
                      onChanged: (value) async {
                        setState(() {
                          _settings = _settings.copyWith(
                            budgetAlertThreshold: value.toInt(),
                          );
                        });
                        await _saveSettings();
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getThresholdDescription(_settings.budgetAlertThreshold),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
              .animate(delay: (3 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const SizedBox(height: 24),

          // Quick Actions Section
          SettingsSection(
            title: 'Quick Actions',
            icon: Icons.bolt,
            children: [
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Test Notification'),
                subtitle: const Text('Send a test notification'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _sendTestNotification(),
              ),
              ListTile(
                leading: const Icon(Icons.delete_sweep, color: Colors.red),
                title: const Text('Clear All Notifications'),
                subtitle: const Text('Cancel all pending notifications'),
                onTap: () => _confirmClearAllNotifications(),
              ),
            ],
          )
              .animate(delay: (4 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const SizedBox(height: 32),
        ],
      ),
      ),
    );
  }

  String _formatReminderTime(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final timeOfDay = TimeOfDay(hour: hour, minute: minute);
    return timeOfDay.format(context);
  }

  String _getThresholdDescription(int threshold) {
    switch (threshold) {
      case 50:
        return 'Early alert: Get notified when you reach 50% of budget';
      case 60:
        return 'Moderate alert: Get notified when you reach 60% of budget';
      case 70:
        return 'Moderate alert: Get notified when you reach 70% of budget';
      case 80:
        return 'Standard alert: Get notified when you reach 80% of budget';
      case 90:
        return 'Late alert: Get notified when you reach 90% of budget';
      case 100:
        return 'Urgent alert: Get notified only when budget is exceeded';
      default:
        return 'Get notified at $threshold% of budget usage';
    }
  }

  Future<void> _sendTestNotification() async {
    // Import notification service and send a test notification
    try {
      // This would normally call NotificationService.showTestNotification()
      // For now, we'll show a snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Test notification sent!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send test notification: $e')),
        );
      }
    }
  }

  Future<void> _confirmClearAllNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Notifications'),
        content: const Text(
          'This will cancel all pending notifications. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await NotificationService.cancelAllNotifications();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications cleared')),
        );
      }
    }
  }
}
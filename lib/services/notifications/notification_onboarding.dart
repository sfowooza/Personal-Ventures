import 'package:flutter/material.dart';
import 'notification_service.dart';
import '../security/secure_storage_service.dart';

/// Show notification onboarding dialog to first-time users
class NotificationOnboarding {
  static Future<void> show(BuildContext context) async {
    // Check if onboarding has been shown before
    final hasOnboarded = await SecureStorageService()
        .containsKey('notification_onboarding_complete');

    if (hasOnboarded) return;

    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _NotificationOnboardingDialog(),
    );
  }

  static Future<void> markComplete() async {
    await SecureStorageService()
        .set('notification_onboarding_complete', 'true');
  }
}

class _NotificationOnboardingDialog extends StatefulWidget {
  @override
  State<_NotificationOnboardingDialog> createState() =>
      _NotificationOnboardingDialogState();
}

class _NotificationOnboardingDialogState
    extends State<_NotificationOnboardingDialog> {
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      icon: Icons.notifications_active,
      title: 'Stay on Track',
      description:
          'Get timely reminders and alerts to help you manage your finances better.',
      color: Colors.blue,
    ),
    OnboardingPage(
      icon: Icons.account_balance_wallet,
      title: 'Budget Alerts',
      description:
          'Receive notifications when you\'re approaching or exceeding your budget limits.',
      color: Colors.orange,
    ),
    OnboardingPage(
      icon: Icons.calendar_today,
      title: 'Due Date Reminders',
      description:
          'Never miss a payment! Get reminders for creditor due dates and debtor repayments.',
      color: Colors.green,
    ),
    OnboardingPage(
      icon: Icons.savings,
      title: 'Celebrate Progress',
      description:
          'Celebrate when you reach savings milestones and track your investment growth.',
      color: Colors.purple,
    ),
    OnboardingPage(
      icon: Icons.summarize,
      title: 'Financial Summaries',
      description:
          'Receive daily, weekly, or monthly summaries to keep track of your financial health.',
      color: Colors.teal,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: _currentPage == index ? 24 : 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Content
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.3, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _buildPage(_currentPage),
            ),

            const SizedBox(height: 32),

            // Navigation buttons
            Row(
              children: [
                if (_currentPage > 0)
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        setState(() => _currentPage--);
                      },
                      child: const Text('Back'),
                    ),
                  )
                else
                  const Expanded(child: SizedBox()),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleNext(context),
                    child: Text(
                      _currentPage == _pages.length - 1
                          ? 'Enable Notifications'
                          : 'Next',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(int index) {
    final page = _pages[index];
    final theme = Theme.of(context);

    return Column(
      key: ValueKey(index),
      mainAxisSize: MainAxisSize.min,
      children: [
        // Icon
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: page.color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            page.icon,
            size: 48,
            color: page.color,
          ),
        ),

        const SizedBox(height: 24),

        // Title
        Text(
          page.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 16),

        // Description
        Text(
          page.description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _handleNext(BuildContext context) async {
    if (_currentPage < _pages.length - 1) {
      setState(() => _currentPage++);
    } else {
      // Last page - request permissions
      await NotificationOnboarding.markComplete();

      if (context.mounted) {
        Navigator.pop(context);

        // Request permissions
        final granted = await NotificationService.requestPermissions();

        if (context.mounted && !granted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notifications are disabled. You can enable them in Settings.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }
}

class OnboardingPage {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}
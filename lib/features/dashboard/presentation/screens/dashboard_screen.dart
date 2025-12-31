import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/quick_actions.dart';
import '../widgets/net_worth_card.dart';
import '../widgets/cash_flow_chart.dart';
import '../widgets/expense_breakdown.dart';
import '../widgets/recent_transactions.dart';
import '../widgets/add_income_sheet.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/add_investment_sheet.dart';
import '../widgets/add_savings_sheet.dart';
import 'transactions_screen.dart';
import '../../../creditors/presentation/screens/creditors_screen.dart';
import '../../../debtors/presentation/screens/debtors_screen.dart';
import '../../../planning/presentation/screens/planning_notes_screen.dart';
import '../../../budgets/presentation/screens/budgets_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../auth/presentation/screens/pin_verify_screen.dart';
import '../../../../core/utils/app_lock_provider.dart';
import '../../../../services/security/secure_storage_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final SecureStorageService _storage = SecureStorageService();
  bool _isLocked = false;
  bool _hasCheckedInitialState = false;

  @override
  void initState() {
    super.initState();
    _checkInitialLockState();
    // Listen to app lock notifier changes
    appLockNotifier.addListener(_onLockRequested);
  }

  @override
  void dispose() {
    appLockNotifier.removeListener(_onLockRequested);
    super.dispose();
  }

  void _onLockRequested() {
    if (appLockNotifier.value && !_isLocked && mounted) {
      debugPrint('Dashboard: Lock requested via notifier');
      setState(() {
        _isLocked = true;
      });
      // Reset notifier after handling
      appLockNotifier.value = false;
    }
  }

  Future<void> _checkInitialLockState() async {
    final shouldLock = await _storage.shouldLockOnStartup();
    debugPrint('Dashboard: _checkInitialLockState shouldLock=$shouldLock');
    if (shouldLock && mounted) {
      setState(() {
        _isLocked = true;
      });
      // Clear the flag so next app restart won't lock unless user locks again
      await _storage.clearAppLockRequired();
    }
    _hasCheckedInitialState = true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Show lock screen if locked
    if (_isLocked) {
      debugPrint('Dashboard: Showing lock screen overlay');
      return _LockScreenOverlay(
        onUnlock: () async {
          debugPrint('Dashboard: Unlock successful');
          await _storage.setLastAuthTime(DateTime.now());
          if (mounted) {
            setState(() {
              _isLocked = false;
            });
          }
        },
      );
    }

    // Normal dashboard UI
    return Scaffold(
          body: Stack(
            children: [
              // Main content
              SafeArea(
                child: CustomScrollView(
                  slivers: [
                    // App Bar
                    SliverAppBar(
                      floating: true,
                      elevation: 0,
                      backgroundColor: Colors.transparent,
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome to Ventures',
                            style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                          ),
                          Text(
                            'Your Financial Hub',
                            style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      actions: [
                        IconButton(
                          icon: const Icon(Icons.lock_outline),
                          onPressed: () async {
                            // Lock the app - set the last auth time to trigger lock
                            debugPrint('Dashboard: Lock button pressed!');
                            // Set app lock required flag for persistent lock on restart
                            await _storage.setAppLockRequired(true);
                            requestAppLock();
                            debugPrint('Dashboard: Called requestAppLock()');
                          },
                          tooltip: 'Lock App',
                        ),
                        IconButton(
                          icon: const Icon(Icons.search_outlined),
                          onPressed: () {
                            // Search
                          },
                          tooltip: 'Search',
                        ),
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined),
                          onPressed: () {
                            // Notifications
                          },
                          tooltip: 'Notifications',
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const SettingsScreen()),
                            );
                          },
                          tooltip: 'Settings',
                        ),
                      ],
                    ),

                    // Content
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Net Worth Card
                          const NetWorthCard(),
                          const SizedBox(height: 16),

                          // Quick Actions
                          const QuickActions(),
                          const SizedBox(height: 24),

                          // Cash Flow Chart
                          const CashFlowChart(),
                          const SizedBox(height: 16),

                          // Expense Breakdown
                          const ExpenseBreakdown(),
                          const SizedBox(height: 16),

                          // Recent Transactions
                          const RecentTransactions(),
                          const SizedBox(height: 100), // Extra padding at bottom for GitHub link
                        ]),
                      ),
                    ),
                  ],
                ),
              ),

              // GitHub ribbon at bottom left corner
              Positioned(
                bottom: 20,
                left: -50,
                child: GestureDetector(
                  onTap: () async {
                    final uri = Uri.parse('https://github.com/sfowooza');
                    debugPrint('GitHub ribbon tapped, launching: $uri');
                    try {
                      final launched = await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      debugPrint('GitHub launch result: $launched');
                      if (!launched) {
                        debugPrint('Could not launch GitHub URL');
                      }
                    } catch (e) {
                      debugPrint('Error launching GitHub URL: $e');
                    }
                  },
                  child: Transform.rotate(
                    angle: 0.785398, // 45 degrees in radians
                    child: Container(
                      width: 200,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF9C27B0), Color(0xFF7B1FA2)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Fork me on GitHub',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              color: Color(0x4D000000),
                              offset: Offset(1, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              // Show quick add menu
              _showQuickAddMenu(context);
            },
            icon: const Icon(Icons.add),
            label: const Text('Add'),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
          ),
        );
  }

  void _showQuickAddMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Add New',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.add_circle, color: Theme.of(context).colorScheme.primary),
              title: const Text('Add Income'),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddIncomeSheet(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle, color: Colors.red),
              title: const Text('Add Expense'),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddExpenseSheet(),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.trending_up, color: Theme.of(context).colorScheme.primary),
              title: const Text('Add Investment'),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddInvestmentSheet(),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.savings, color: Theme.of(context).colorScheme.primary),
              title: const Text('Add Savings'),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddSavingsSheet(),
                );
              },
            ),
            const Divider(),
            Text(
              'Go To',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.list_alt, color: Color(0xFF1B17FF)),
              title: const Text('Transactions'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TransactionsScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Colors.orange),
              title: const Text('Debts Owed'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreditorsScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.sentiment_satisfied, color: Color(0xFF9C27B0)),
              title: const Text('Money Owed to You'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const DebtorsScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.note, color: Colors.teal),
              title: const Text('Planning Notes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PlanningNotesScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.pie_chart, color: Colors.indigo),
              title: const Text('Budgets'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const BudgetsScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// Full-screen lock overlay that shows PIN verification
class _LockScreenOverlay extends StatefulWidget {
  final VoidCallback onUnlock;

  const _LockScreenOverlay({required this.onUnlock});

  @override
  State<_LockScreenOverlay> createState() => _LockScreenOverlayState();
}

class _LockScreenOverlayState extends State<_LockScreenOverlay> {
  String _pin = '';
  bool _isError = false;
  bool _isShaking = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Lock Icon
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    color: _isError
                        ? theme.colorScheme.errorContainer
                        : theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(24),
                  child: AnimatedScale(
                    scale: _isShaking ? 0.9 : 1.0,
                    duration: const Duration(milliseconds: 100),
                    child: Icon(
                      Icons.lock,
                      size: 48,
                      color: _isError
                          ? theme.colorScheme.error
                          : theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                Text(
                  'App Locked',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter your PIN to unlock',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 48),

                // PIN Dots Display
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < _pin.length
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    );
                  }),
                ),

                if (_isError) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Incorrect PIN',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],

                const SizedBox(height: 48),

                // Number Pad
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.5,
                  children: [
                    _buildNumberButton(context, '1'),
                    _buildNumberButton(context, '2'),
                    _buildNumberButton(context, '3'),
                    _buildNumberButton(context, '4'),
                    _buildNumberButton(context, '5'),
                    _buildNumberButton(context, '6'),
                    _buildNumberButton(context, '7'),
                    _buildNumberButton(context, '8'),
                    _buildNumberButton(context, '9'),
                    _buildClearButton(context),
                    _buildNumberButton(context, '0'),
                    _buildDeleteButton(context),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(BuildContext context, String number) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _onNumberPressed(number),
        child: Center(
          child: Text(
            number,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _onDeletePressed,
        child: const Center(
          child: Icon(Icons.backspace_outlined),
        ),
      ),
    );
  }

  Widget _buildClearButton(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _onClearPressed,
        child: Center(
          child: Text(
            'Clear',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  void _onNumberPressed(String number) {
    if (_pin.length < 4) {
      setState(() {
        _pin += number;
        _isError = false;
      });

      if (_pin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onDeletePressed() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
        _isError = false;
      });
    }
  }

  void _onClearPressed() {
    setState(() {
      _pin = '';
      _isError = false;
    });
  }

  Future<void> _verifyPin() async {
    final storage = SecureStorageService();
    final isCorrect = await storage.verifyPin(_pin);

    if (isCorrect) {
      // Correct PIN
      if (mounted) {
        widget.onUnlock();
      }
    } else {
      // Incorrect PIN - shake and clear
      setState(() {
        _isError = true;
        _isShaking = true;
      });

      // Reset shake after animation
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _isShaking = false;
          });
        }
      });

      // Clear after delay
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        setState(() {
          _pin = '';
        });
      }
    }
  }
}

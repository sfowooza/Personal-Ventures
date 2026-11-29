import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/animations/text_slide_animation.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/quick_actions.dart';
import '../widgets/net_worth_card.dart';
import '../widgets/cash_flow_chart.dart';
import '../widgets/expense_breakdown.dart';
import '../widgets/recent_transactions.dart';
import '../widgets/period_selector.dart';
import '../widgets/period_comparison_card.dart';
import '../widgets/safe_to_spend_card.dart';
import '../widgets/add_income_sheet.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/add_investment_sheet.dart';
import '../widgets/add_savings_sheet.dart';
import 'transactions_screen.dart';
import '../../../creditors/presentation/screens/creditors_screen.dart';
import '../../../debtors/presentation/screens/debtors_screen.dart';
import '../../../businesses/presentation/screens/businesses_screen.dart';
import '../../../planning/presentation/screens/planning_notes_screen.dart';
import '../../../../core/widgets/entity_switcher.dart';
import '../../../budgets/presentation/screens/budgets_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../income/presentation/screens/income_list_screen.dart';
import '../../../expenses/presentation/screens/expense_list_screen.dart';
import '../../../accounts/presentation/screens/accounts_screen.dart';
import '../../../categories/presentation/screens/categories_tags_screen.dart';
import '../../../../core/utils/app_lock_provider.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../../../../services/notifications/notification_onboarding.dart';
import '../../../../core/theme/page_routes.dart';
import '../../../../core/widgets/animated_button.dart';
import '../../../../core/widgets/github_ribbon.dart';
import '../../../../features/search/presentation/screens/search_screen.dart';
import '../../../../services/odoo/real_time_sync_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final SecureStorageService _storage = SecureStorageService();
  bool _isLocked = false;
  bool _isFABExpanded = false;
  StreamSubscription<bool>? _syncSub;

  /// Premium section entrance: fadeIn + slideX (left-to-right) + scale,
  /// staggered by [delayMs]. Slow, premium left-to-right sweep.
  Widget _buildSection(int delayMs, Widget child) {
    if (useReducedMotion(context)) return child;
    return child
        .animate()
        .fadeIn(
          delay: Duration(milliseconds: delayMs),
          duration: 700.ms,
          curve: Curves.easeOutCubic,
        )
        .slideX(
          begin: -0.2,
          end: 0,
          delay: Duration(milliseconds: delayMs),
          duration: 800.ms,
          curve: Curves.easeOutCubic,
        )
        .scale(
          begin: const Offset(0.97, 0.97),
          end: const Offset(1.0, 1.0),
          delay: Duration(milliseconds: delayMs),
          duration: 800.ms,
          curve: Curves.easeOutCubic,
        );
  }

  @override
  void initState() {
    super.initState();
    _checkInitialLockState();
    // Listen to app lock notifier changes
    appLockNotifier.addListener(_onLockRequested);
    // Show notification onboarding for first-time users
    _showNotificationOnboarding();
    // Start real-time Odoo sync polling (30s interval + pull on resume)
    _startRealTimeSync();
  }

  @override
  void dispose() {
    appLockNotifier.removeListener(_onLockRequested);
    _syncSub?.cancel();
    RealTimeSyncService.instance.stop();
    super.dispose();
  }

  Future<void> _startRealTimeSync() async {
    // Only start if Odoo is configured and authenticated
    final isConfigured = await OdooService.instance.isConfigured();
    if (isConfigured && OdooService.instance.isAuthenticated) {
      RealTimeSyncService.instance.start();
      // Listen for sync completions to refresh dashboard data.
      // Use ref.invalidate instead of setState to avoid rebuilding the
      // entire widget tree — only the dashboard provider re-fetches.
      _syncSub =
          RealTimeSyncService.instance.onSyncComplete.listen((hasChanges) {
        if (hasChanges && mounted) {
          ref.invalidate(dashboardNotifierProvider);
        }
      });
    }
  }

  void _onLockRequested() {
    // CRITICAL FIX: Add mounted check at start to prevent setState after dispose
    if (!mounted) return;

    if (appLockNotifier.value && !_isLocked) {
      debugPrint('Dashboard: Lock requested via notifier');
      setState(() {
        _isLocked = true;
      });
      // Reset notifier after handling
      appLockNotifier.value = false;
    }
  }

  Future<void> _checkInitialLockState() async {
    // The lifecycle observer may have raised the global lock signal while
    // this screen was not mounted (e.g. user was on the PIN screen). Drop
    // any stale signal here — the persistent flag checked below is the
    // source of truth, and a stale `true` would swallow later manual locks.
    appLockNotifier.value = false;
    final shouldLock = await _storage.shouldLockOnStartup();
    debugPrint('Dashboard: _checkInitialLockState shouldLock=$shouldLock');
    if (shouldLock && mounted) {
      setState(() {
        _isLocked = true;
      });
      // Clear the flag so next app restart won't lock unless user locks again
      await _storage.clearAppLockRequired();
    }
  }

  Future<void> _showNotificationOnboarding() async {
    // Wait for the first frame to render before showing the dialog.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      await NotificationOnboarding.show(context);
    }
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
      body: Container(
        clipBehavior: Clip.none,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.surface,
              theme.colorScheme.surface,
              AppColors.grey100,
            ],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(dashboardNotifierProvider);
                  // Keep the indicator visible briefly for a premium feel
                  await Future.delayed(const Duration(milliseconds: 600));
                },
                child: CustomScrollView(
                  slivers: [
                    // App Bar
                    SliverAppBar(
                      pinned: true,
                      elevation: 0,
                      backgroundColor: theme.colorScheme.surface,
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextAnimator(
                            'Welcome to Ventures',
                            incomingEffect:
                                WidgetTransitionEffects.incomingSlideInFromLeft(
                              duration: const Duration(milliseconds: 600),
                            ),
                            characterDelay: const Duration(milliseconds: 25),
                            initialDelay: const Duration(milliseconds: 200),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          TextAnimator(
                            'Your Financial Hub',
                            incomingEffect: WidgetTransitionEffects
                                .incomingSlideInFromBottom(
                              duration: const Duration(milliseconds: 700),
                            ),
                            characterDelay: const Duration(milliseconds: 30),
                            initialDelay: const Duration(milliseconds: 500),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        AnimatedIconButton(
                          icon: Icons.lock_outline,
                          onPressed: () async {
                            await _storage.setAppLockRequired(true);
                            requestAppLock();
                          },
                          tooltip: 'Lock App',
                          showTooltip: true,
                        ),
                        AnimatedIconButton(
                          icon: Icons.search_outlined,
                          onPressed: () {
                            NavigatorExtension.pushFadeScale(
                              context,
                              const SearchScreen(),
                            );
                          },
                          tooltip: 'Search',
                          showTooltip: true,
                        ),
                        AnimatedIconButton(
                          icon: Icons.notifications_outlined,
                          onPressed: () {
                            // Notifications
                          },
                          tooltip: 'Notifications',
                          showTooltip: true,
                        ),
                        AnimatedIconButton(
                          icon: Icons.settings_outlined,
                          onPressed: () {
                            NavigatorExtension.pushFadeScale(
                              context,
                              const SettingsScreen(),
                            );
                          },
                          tooltip: 'Settings',
                          showTooltip: true,
                        ),
                      ],
                    ),

                    // Content
                    SliverPadding(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Section 0: Entity Switcher + Period Selector
                          _buildSection(
                            0,
                            const EntitySwitcher(),
                          ),
                          const SizedBox(height: AppTheme.spaceMd),

                          _buildSection(
                            50,
                            const PeriodSelector(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          // Section 1: Net Worth Card
                          _buildSection(
                            100,
                            const NetWorthCard(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          // Section 2: Safe to Spend
                          _buildSection(
                            200,
                            const SafeToSpendCard(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          // Section 3: Period Comparison
                          _buildSection(
                            260,
                            const PeriodComparisonCard(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          // Section 4: Quick Actions
                          _buildSection(
                            300,
                            const QuickActions(),
                          ),
                          const SizedBox(height: AppTheme.spaceXl),

                          // Section 5: Cash Flow Chart
                          _buildSection(
                            400,
                            const CashFlowChart(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          _buildSection(
                            450,
                            const ExpenseBreakdown(),
                          ),
                          const SizedBox(height: AppTheme.spaceLg),

                          _buildSection(
                            500,
                            const RecentTransactions(),
                          ),
                          const SizedBox(height: 100),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // GitHub Fork ribbon — bottom-left diagonal
            const GitHubRibbon(),
          ], // Stack children
        ), // Stack
      ), // Container
      floatingActionButton: _buildFab(theme),
    );
  }

  /// Single primary CTA for the dashboard. Visual shape/motion only —
  /// the onPressed handler is unchanged.
  Widget _buildFab(ThemeData theme) {
    final fab = PulseGlow(
      glowColor: kVenturesPrimary,
      child: FloatingActionButton.extended(
        onPressed: () {
          _showQuickAddMenu(context);
          setState(() {
            _isFABExpanded = !_isFABExpanded;
          });
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: AppTheme.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        heroTag: 'main_fab',
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: child,
          ),
          child: Icon(
            _isFABExpanded ? Icons.close : Icons.add,
            key: ValueKey<bool>(_isFABExpanded),
          ),
        ),
        label: Text(_isFABExpanded ? 'Close' : 'Add'),
      ),
    );
    if (useReducedMotion(context)) return fab;
    return fab
        .animate()
        .fadeIn(delay: 600.ms, duration: 400.ms)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0));
  }

  void _showQuickAddMenu(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg),
          ),
        ),
        padding: const EdgeInsets.all(AppTheme.spaceXl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: SingleChildScrollView(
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
                )
                    .animate()
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: -0.2, end: 0),
                Text(
                  'Add New',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                )
                    .animate(delay: 50.ms)
                    .fadeIn(duration: 250.ms)
                    .slideY(begin: -0.1, end: 0),
                const SizedBox(height: AppTheme.spaceLg),
                ListTile(
                  leading: Icon(Icons.add_circle,
                      color: Theme.of(context).colorScheme.primary),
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
                )
                    .animate(delay: 100.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.remove_circle,
                      color: AppColors.primaryRed),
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
                )
                    .animate(delay: 150.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: Icon(Icons.trending_up,
                      color: Theme.of(context).colorScheme.primary),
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
                )
                    .animate(delay: 200.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: Icon(Icons.savings,
                      color: Theme.of(context).colorScheme.primary),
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
                )
                    .animate(delay: 250.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                const Divider().animate(delay: 300.ms).fadeIn(duration: 250.ms),
                Text(
                  'Go To',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                )
                    .animate(delay: 350.ms)
                    .fadeIn(duration: 250.ms)
                    .slideY(begin: -0.1, end: 0),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.list_alt, color: AppColors.primary),
                  title: const Text('Transactions'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const TransactionsScreen());
                  },
                )
                    .animate(delay: 400.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.arrow_downward,
                      color: AppColors.incomeColor),
                  title: const Text('Income'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const IncomeListScreen());
                  },
                )
                    .animate(delay: 450.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.arrow_upward,
                      color: AppColors.expenseColor),
                  title: const Text('Expenses'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const ExpenseListScreen());
                  },
                )
                    .animate(delay: 500.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet,
                      color: AppColors.primaryOrange),
                  title: const Text('Debts Owed'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const CreditorsScreen());
                  },
                )
                    .animate(delay: 550.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.sentiment_satisfied,
                      color: AppColors.primaryPurple),
                  title: const Text('Money Owed to You'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const DebtorsScreen());
                  },
                )
                    .animate(delay: 600.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: Icon(Icons.business,
                      color: Theme.of(context).colorScheme.primary),
                  title: const Text('Businesses'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const BusinessesScreen());
                  },
                )
                    .animate(delay: 650.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading:
                      const Icon(Icons.note, color: AppColors.insuranceColor),
                  title: const Text('Planning Notes'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const PlanningNotesScreen());
                  },
                )
                    .animate(delay: 700.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.pie_chart,
                      color: AppColors.businessColor),
                  title: const Text('Budgets'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const BudgetsScreen());
                  },
                )
                    .animate(delay: 750.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet,
                      color: AppColors.primaryOrange),
                  title: const Text('Accounts'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const AccountsScreen());
                  },
                )
                    .animate(delay: 800.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                ListTile(
                  leading: const Icon(Icons.category, color: AppColors.primary),
                  title: const Text('Categories & Tags'),
                  onTap: () {
                    Navigator.pop(context);
                    NavigatorExtension.pushSlideRight(
                        context, const CategoriesTagsScreen());
                  },
                )
                    .animate(delay: 850.ms)
                    .fadeIn(duration: 250.ms)
                    .slideX(begin: 0.1, end: 0),
                const SizedBox(height: AppTheme.spaceLg),
              ],
            ),
          ),
        ),
      ),
    );
    // Reset FAB icon to plus after the bottom sheet is dismissed
    if (mounted) {
      setState(() {
        _isFABExpanded = false;
      });
    }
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
                  const SizedBox(height: AppTheme.spaceLg),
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

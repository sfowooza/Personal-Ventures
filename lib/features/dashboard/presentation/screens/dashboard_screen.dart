import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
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
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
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

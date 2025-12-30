import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/colors.dart' as core_colors;
import '../../../savings/presentation/screens/savings_screen.dart';
import '../../../investments/presentation/screens/investments_screen.dart';
import '../screens/transactions_screen.dart';
import '../../../creditors/presentation/screens/creditors_screen.dart';
import '../../../debtors/presentation/screens/debtors_screen.dart';
import '../../../planning/presentation/screens/planning_notes_screen.dart';
import '../../../budgets/presentation/screens/budgets_screen.dart';
import '../../../financial_years/presentation/screens/financial_years_screen.dart';
import '../../../ai_insights/presentation/screens/ai_insights_screen.dart';
import 'add_income_sheet.dart';
import 'add_expense_sheet.dart';

class QuickActions extends ConsumerWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Quick Actions',
            style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.calendar_today,
                label: 'Reports',
                color: const Color(0xFF7C4DFF),
                onTap: () => _navigateToFinancialYears(context),
              ),
            ).animate().fadeIn(delay: 0.ms).slideX(begin: -0.2, end: 0),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.savings_outlined,
                label: 'Savings',
                color: core_colors.AppColors.savingsColor,
                onTap: () => _navigateToSavings(context),
              ),
            ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.show_chart,
                label: 'Investments',
                color: core_colors.AppColors.investmentColor,
                onTap: () => _navigateToInvestments(context),
              ),
            ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.1, end: 0),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.analytics,
                label: 'Health',
                color: const Color(0xFF00BCD4),
                onTap: () => _navigateToAIInsights(context),
              ),
            ).animate().fadeIn(delay: 250.ms).slideX(begin: 0.2, end: 0),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.pie_chart,
                label: 'Budgets',
                color: const Color(0xFF6C68FF),
                onTap: () => _navigateToBudgets(context),
              ),
            ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.2, end: 0),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.account_balance_wallet,
                label: 'Debts Owed',
                color: const Color(0xFFFF9800),
                onTap: () => _navigateToCreditors(context),
              ),
            ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.1, end: 0),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.sentiment_satisfied,
                label: 'Money Owed',
                color: const Color(0xFF9C27B0),
                onTap: () => _navigateToDebtors(context),
              ),
            ).animate().fadeIn(delay: 500.ms).slideX(begin: 0.1, end: 0),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.note_outlined,
                label: 'Notes',
                color: const Color(0xFF00BCD4),
                onTap: () => _navigateToNotes(context),
              ),
            ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.2, end: 0),
          ],
        ),
      ],
    );
  }

  void _navigateToFinancialYears(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const FinancialYearsScreen(),
      ),
    );
  }

  void _navigateToSavings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SavingsScreen(),
      ),
    );
  }

  void _navigateToInvestments(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const InvestmentsScreen(),
      ),
    );
  }

  void _navigateToAIInsights(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AIInsightsScreen(),
      ),
    );
  }

  void _navigateToTransactions(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const TransactionsScreen(),
      ),
    );
  }

  void _navigateToBudgets(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const BudgetsScreen(),
      ),
    );
  }

  void _navigateToCreditors(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CreditorsScreen(),
      ),
    );
  }

  void _navigateToDebtors(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const DebtorsScreen(),
      ),
    );
  }

  void _navigateToNotes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PlanningNotesScreen(),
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
              'Quick Add',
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
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

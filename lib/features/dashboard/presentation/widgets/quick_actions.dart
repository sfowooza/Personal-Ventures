import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import '../../../../core/constants/colors.dart' as core_colors;
import '../../../../core/theme/page_routes.dart';
import '../../../savings/presentation/screens/savings_screen.dart';
import '../../../investments/presentation/screens/investments_screen.dart';
import '../screens/transactions_screen.dart';
import '../screens/monthly_reports_screen.dart';
import '../../../creditors/presentation/screens/creditors_screen.dart';
import '../../../debtors/presentation/screens/debtors_screen.dart';
import '../../../businesses/presentation/screens/businesses_screen.dart';
import '../../../mobile_money/presentation/screens/mobile_money_calculator_screen.dart';
import '../../../planning/presentation/screens/planning_notes_screen.dart';
import '../../../budgets/presentation/screens/budgets_screen.dart';
import '../../../financial_years/presentation/screens/financial_years_screen.dart';
import '../../../ai_insights/presentation/screens/ai_insights_screen.dart';
import '../../../net_worth_history/presentation/screens/net_worth_history_screen.dart';
import '../../../transaction_rules/presentation/screens/transaction_rules_screen.dart';
import 'add_income_sheet.dart';
import 'add_expense_sheet.dart';

class QuickActions extends ConsumerWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextAnimator(
            'Quick Actions',
            incomingEffect: WidgetTransitionEffects.incomingSlideInFromLeft(
              duration: const Duration(milliseconds: 500),
            ),
            characterDelay: const Duration(milliseconds: 20),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppTheme.cardPadding),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.savings_outlined,
                label: 'Savings',
                color: core_colors.AppColors.savingsColor,
                onTap: () => _navigateToSavings(context),
              ),
            )
                .animate()
                .fadeIn(
                    delay: Duration(milliseconds: reduceMotion ? 0 : 0),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 500),
                    curve: Curves.easeOutCubic)
                .slideX(
                    begin: -0.25,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic)
                .scale(
                    begin: const Offset(0.95, 0.95),
                    end: const Offset(1.0, 1.0),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.show_chart,
                label: 'Investments',
                color: core_colors.AppColors.investmentColor,
                onTap: () => _navigateToInvestments(context),
              ),
            )
                .animate()
                .fadeIn(
                    delay: Duration(milliseconds: reduceMotion ? 0 : 100),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 500),
                    curve: Curves.easeOutCubic)
                .slideX(
                    begin: -0.25,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic)
                .scale(
                    begin: const Offset(0.95, 0.95),
                    end: const Offset(1.0, 1.0),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.receipt_long_outlined,
                label: 'View All',
                color: theme.colorScheme.primary,
                onTap: () => _navigateToTransactions(context),
              ),
            )
                .animate()
                .fadeIn(
                    delay: Duration(milliseconds: reduceMotion ? 0 : 200),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 500),
                    curve: Curves.easeOutCubic)
                .slideX(
                    begin: -0.25,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic)
                .scale(
                    begin: const Offset(0.95, 0.95),
                    end: const Offset(1.0, 1.0),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.apps,
                label: 'More',
                color: theme.colorScheme.secondary,
                onTap: () => _showMoreSheet(context),
              ),
            )
                .animate()
                .fadeIn(
                    delay: Duration(milliseconds: reduceMotion ? 0 : 300),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 500),
                    curve: Curves.easeOutCubic)
                .slideX(
                    begin: -0.25,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic)
                .scale(
                    begin: const Offset(0.95, 0.95),
                    end: const Offset(1.0, 1.0),
                    duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                    curve: Curves.easeOutCubic),
          ],
        ),
      ],
    );
  }

  void _showMoreSheet(BuildContext context) {
    final theme = Theme.of(context);
    final items = <_MoreFeature>[
      _MoreFeature(
        icon: Icons.bar_chart,
        label: 'Monthly Reports',
        color: core_colors.AppColors.primaryPurple,
        onTap: () => _navigateToMonthlyReports(context),
      ),
      _MoreFeature(
        icon: Icons.calendar_today,
        label: 'Financial Years',
        color: core_colors.AppColors.primaryPurpleDark,
        onTap: () => _navigateToFinancialYears(context),
      ),
      _MoreFeature(
        icon: Icons.analytics,
        label: 'AI Health',
        color: core_colors.AppColors.shoppingColor,
        onTap: () => _navigateToAIInsights(context),
      ),
      _MoreFeature(
        icon: Icons.pie_chart,
        label: 'Budgets',
        color: core_colors.AppColors.primaryLight,
        onTap: () => _navigateToBudgets(context),
      ),
      _MoreFeature(
        icon: Icons.account_balance_wallet,
        label: 'Debts Owed',
        color: core_colors.AppColors.primaryOrange,
        onTap: () => _navigateToCreditors(context),
      ),
      _MoreFeature(
        icon: Icons.sentiment_satisfied,
        label: 'Owed to You',
        color: core_colors.AppColors.primaryPurple,
        onTap: () => _navigateToDebtors(context),
      ),
      _MoreFeature(
        icon: Icons.arrow_circle_down,
        label: 'Add Income',
        color: core_colors.AppColors.secondaryGreen,
        onTap: () => _showIncomeSheet(context),
      ),
      _MoreFeature(
        icon: Icons.arrow_circle_up,
        label: 'Add Expense',
        color: core_colors.AppColors.primaryRed,
        onTap: () => _showExpenseSheet(context),
      ),
      _MoreFeature(
        icon: Icons.note_outlined,
        label: 'Notes',
        color: core_colors.AppColors.shoppingColor,
        onTap: () => _navigateToNotes(context),
      ),
      _MoreFeature(
        icon: Icons.business,
        label: 'Business',
        color: theme.colorScheme.primary,
        onTap: () => _navigateToBusinesses(context),
      ),
      _MoreFeature(
        icon: Icons.phone_android,
        label: 'MoMo Calculator',
        color: core_colors.AppColors.shoppingColor,
        onTap: () => NavigatorExtension.pushSlideRight(
          context,
          const MobileMoneyCalculatorScreen(),
        ),
      ),
      _MoreFeature(
        icon: Icons.trending_up,
        label: 'Net Worth History',
        color: core_colors.AppColors.secondaryGreen,
        onTap: () => _navigateToNetWorthHistory(context),
      ),
      _MoreFeature(
        icon: Icons.rule,
        label: 'Transaction Rules',
        color: core_colors.AppColors.primaryOrange,
        onTap: () => _navigateToTransactionRules(context),
      ),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusLg)),
        ),
        padding: const EdgeInsets.fromLTRB(AppTheme.cardPadding,
            AppTheme.spaceMd, AppTheme.cardPadding, AppTheme.spaceXxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppTheme.cardPadding),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'More Features',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: AppTheme.spaceMd,
                crossAxisSpacing: AppTheme.spaceMd,
                childAspectRatio: 0.95,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return _MoreFeatureCard(
                  icon: item.icon,
                  label: item.label,
                  color: item.color,
                  onTap: () {
                    Navigator.pop(context);
                    item.onTap();
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showIncomeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddIncomeSheet(),
    );
  }

  void _showExpenseSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddExpenseSheet(),
    );
  }

  void _navigateToFinancialYears(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const FinancialYearsScreen());
  }

  void _navigateToMonthlyReports(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const MonthlyReportsScreen());
  }

  void _navigateToSavings(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const SavingsScreen());
  }

  void _navigateToInvestments(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const InvestmentsScreen());
  }

  void _navigateToAIInsights(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const AIInsightsScreen());
  }

  void _navigateToTransactions(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const TransactionsScreen());
  }

  void _navigateToBudgets(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const BudgetsScreen());
  }

  void _navigateToCreditors(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const CreditorsScreen());
  }

  void _navigateToDebtors(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const DebtorsScreen());
  }

  void _navigateToNotes(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const PlanningNotesScreen());
  }

  void _navigateToBusinesses(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const BusinessesScreen());
  }

  void _navigateToNetWorthHistory(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const NetWorthHistoryScreen());
  }

  void _navigateToTransactionRules(BuildContext context) {
    NavigatorExtension.pushSlideRight(context, const TransactionRulesScreen());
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
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppTheme.screenPadding),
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
            const SizedBox(height: AppTheme.cardPadding),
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
            const SizedBox(height: AppTheme.cardPadding),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatefulWidget {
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
  State<_QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<_QuickActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconController;
  late Animation<double> _iconAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _iconAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _iconController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    if (!useReducedMotion(context)) _iconController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    if (!useReducedMotion(context)) _iconController.reverse();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    if (!useReducedMotion(context)) _iconController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()
          ..scale(reduceMotion || !_isPressed ? 1.0 : 0.95),
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceLg),
        decoration: BoxDecoration(
          color: widget.color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: widget.color.withOpacity(_isPressed ? 0.4 : 0.18),
            width: 1,
          ),
          boxShadow: _isPressed || reduceMotion
              ? []
              : [
                  BoxShadow(
                    color: widget.color.withOpacity(0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _iconAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _iconAnimation.value,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.color,
                      size: 24,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              widget.label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: widget.color,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreFeature {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MoreFeature({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class _MoreFeatureCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MoreFeatureCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_MoreFeatureCard> createState() => _MoreFeatureCardState();
}

class _MoreFeatureCardState extends State<_MoreFeatureCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()
          ..scale(reduceMotion || !_isPressed ? 1.0 : 0.95),
        decoration: BoxDecoration(
          color: widget.color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: widget.color.withOpacity(_isPressed ? 0.4 : 0.18),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Icon(
                widget.icon,
                color: widget.color,
                size: 22,
              ),
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                widget.label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: widget.color,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

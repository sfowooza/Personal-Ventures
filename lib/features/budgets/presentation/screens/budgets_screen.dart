import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/category_colors.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/add_budget_sheet.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  BudgetPeriod _selectedPeriod = BudgetPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        elevation: 0,
        actions: [
          PopupMenuButton<BudgetPeriod>(
            icon: const Icon(Icons.calendar_today),
            onSelected: (period) {
              setState(() => _selectedPeriod = period);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: BudgetPeriod.weekly,
                child: Text('Weekly'),
              ),
              const PopupMenuItem(
                value: BudgetPeriod.monthly,
                child: Text('Monthly'),
              ),
              const PopupMenuItem(
                value: BudgetPeriod.quarterly,
                child: Text('Quarterly'),
              ),
              const PopupMenuItem(
                value: BudgetPeriod.yearly,
                child: Text('Yearly'),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder(
        stream: db.select(db.budgets).watch(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final budgets = snapshot.data!
              .where((b) => b.period == _selectedPeriod.name)
              .toList();

          if (budgets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.pie_chart,
                    size: 64,
                    color: theme.colorScheme.outlineVariant,
                  )
                      .animate()
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1.0, 1.0),
                        duration: AppTheme.slowAnimation,
                        curve: AppTheme.easeOutCurve,
                      ),
                  const SizedBox(height: 16),
                  Text(
                    'No budgets set for ${_selectedPeriod.name}',
                    style: theme.textTheme.titleMedium,
                  )
                      .animate(delay: 100.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to create your first budget',
                    style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                  )
                      .animate(delay: 200.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: budgets.length,
            itemBuilder: (context, index) {
              final budget = budgets[index];
              return _BudgetCard(budget: budget, index: index);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBudgetSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Budget'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
      )
          .animate()
          .scale(
            begin: const Offset(0.0, 0.0),
            end: const Offset(1.0, 1.0),
            duration: AppTheme.normalAnimation,
            curve: AppTheme.easeOutCurve,
          )
          .fadeIn(duration: AppTheme.normalAnimation),
    );
  }

  void _showAddBudgetSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddBudgetSheet(period: _selectedPeriod),
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  final BudgetData budget;
  final int index;

  const _BudgetCard({required this.budget, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isOverBudget()
              ? AppColors.primaryRed.withOpacity(0.3)
              : theme.colorScheme.outlineVariant.withOpacity(0.3),
          width: _isOverBudget() ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => _showBudgetDetails(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: CategoryColors.colorFor(budget.category).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      CategoryColors.iconFor(budget.category),
                      color: CategoryColors.colorFor(budget.category),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          budget.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          budget.category,
                          style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyFormatter.format(budget.spent),
                        style: theme.textTheme.titleMedium?.copyWith(
                              color: _isOverBudget() ? AppColors.primaryRed : theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        'of ${CurrencyFormatter.format(budget.amount)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Progress Bar
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(progress * 100).toInt()}% Used',
                        style: theme.textTheme.bodySmall?.copyWith(
                              color: _isOverBudget() ? AppColors.primaryRed : null,
                              fontWeight: _isOverBudget() ? FontWeight.bold : null,
                            ),
                      ),
                      Text(
                        'Remaining: ${CurrencyFormatter.format(budget.amount - budget.spent)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(
                        _isOverBudget() ? AppColors.primaryRed : theme.colorScheme.primary,
                      ),
                      minHeight: 8,
                    ),
                  )
                      .animate(delay: (index * 80 + 200).ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .scaleX(
                        begin: 0.0,
                        end: 1.0,
                        duration: AppTheme.slowAnimation,
                        curve: AppTheme.easeOutCurve,
                        alignment: Alignment.centerLeft,
                      ),
                  const SizedBox(height: 12),

                  // Alert threshold indicator
                  if (_isNearThreshold())
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primaryOrange.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: AppColors.primaryOrange, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${(progress * 100).toInt()}% of budget used. ${(100 - budget.alertThreshold).toInt()}% alert threshold.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.primaryOrange,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate(delay: (index * 80 + 300).ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate(delay: (index * 80).ms)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideX(begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
  }

  double get progress {
    return budget.amount > 0 ? budget.spent / budget.amount : 0;
  }

  bool _isOverBudget() {
    return budget.spent > budget.amount;
  }

  bool _isNearThreshold() {
    final threshold = budget.amount * (budget.alertThreshold / 100);
    return budget.spent >= threshold && !_isOverBudget();
  }

  void _showBudgetDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BudgetDetailsSheet(budget: budget),
    );
  }
}

class _BudgetDetailsSheet extends StatelessWidget {
  final BudgetData budget;

  const _BudgetDetailsSheet({required this.budget});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = budget.amount - budget.spent;
    final progress = budget.amount > 0 ? budget.spent / budget.amount : 0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(
                  CategoryColors.iconFor(budget.category),
                  color: CategoryColors.colorFor(budget.category),
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        budget.category,
                        style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Budget Overview
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _BudgetItem(
                        label: 'Budget',
                        value: CurrencyFormatter.format(budget.amount),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: theme.colorScheme.outlineVariant,
                      ),
                      _BudgetItem(
                        label: 'Spent',
                        value: CurrencyFormatter.format(budget.spent),
                        color: budget.spent > budget.amount ? AppColors.primaryRed : null,
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: theme.colorScheme.outlineVariant,
                      ),
                      _BudgetItem(
                        label: 'Remaining',
                        value: CurrencyFormatter.format(remaining),
                        color: remaining > 0 ? AppColors.secondaryGreen : AppColors.primaryRed,
                      ),
                    ],
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0).toDouble(),
                          backgroundColor: theme.colorScheme.surface,
                          valueColor: AlwaysStoppedAnimation(
                            budget.spent > budget.amount ? AppColors.primaryRed : theme.colorScheme.primary,
                          ),
                          minHeight: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(progress * 100).toInt()}% Used',
                        style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Budget Settings
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Alert Threshold',
                      style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${budget.alertThreshold}%',
                        style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // Edit budget
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // Add expense to this category
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Expense'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _BudgetItem({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}

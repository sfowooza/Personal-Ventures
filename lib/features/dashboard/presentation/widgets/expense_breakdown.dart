import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/constants/colors.dart' as core_colors;
import '../../../../core/widgets/charts/pie_chart_widget.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../providers/dashboard_provider.dart';

class ExpenseBreakdown extends ConsumerWidget {
  const ExpenseBreakdown({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dashboardAsync = ref.watch(dashboardNotifierProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: core_colors.AppColors.expenseColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.pie_chart,
                  size: 20,
                  color: core_colors.AppColors.expenseColor,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Expense Breakdown',
                style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ).animate().fadeIn(),

          const SizedBox(height: 20),

          // Content
          dashboardAsync.when(
            data: (data) {
              if (data.categoryBreakdown.isEmpty) {
                return _buildEmptyState(theme);
              }

              final chartData = <String, double>{};
              final chartColors = <String, Color>{};

              for (final entry in data.categoryBreakdown.entries) {
                final categoryName = entry.key.displayName;
                chartData[categoryName] = entry.value;
                chartColors[categoryName] = _getColorForCategory(entry.key);
              }

              final totalExpenses = data.categoryBreakdown.values.reduce((a, b) => a + b);

              return Column(
                children: [
                  // Chart
                  SizedBox(
                    height: 180,
                    child: PieChartWidget(
                      data: chartData,
                      colors: chartColors,
                      centerText: CurrencyFormatter.formatCompact(totalExpenses),
                    ).animate().fadeIn(delay: 200.ms).scale(),
                  ),

                  const SizedBox(height: 20),

                  // Category list
                  ..._buildCategoryList(data.categoryBreakdown, totalExpenses, theme)
                      .animate(interval: 100.ms)
                      .fadeIn(delay: 400.ms),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, __) => const SizedBox(
              height: 200,
              child: Center(
                child: Icon(Icons.error_outline, size: 48),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No expenses yet',
              style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCategoryList(
    Map<ExpenseCategory, double> breakdown,
    double total,
    ThemeData theme,
  ) {
    // Sort by amount descending
    final sortedEntries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Take top 5
    final topEntries = sortedEntries.take(5).toList();

    return topEntries.map((entry) {
      final category = entry.key;
      final amount = entry.value;
      final percentage = (amount / total * 100);

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _getColorForCategory(category),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.displayName,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Text(
              CurrencyFormatter.format(amount),
              style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${percentage.toStringAsFixed(1)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Color _getColorForCategory(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.family:
        return core_colors.AppColors.familyColor;
      case ExpenseCategory.personal:
        return core_colors.AppColors.personalColor;
      case ExpenseCategory.business:
        return core_colors.AppColors.businessColor;
      case ExpenseCategory.education:
        return core_colors.AppColors.educationColor;
      case ExpenseCategory.healthcare:
        return core_colors.AppColors.healthcareColor;
      case ExpenseCategory.transport:
        return core_colors.AppColors.transportColor;
      case ExpenseCategory.utilities:
        return core_colors.AppColors.utilitiesColor;
      case ExpenseCategory.food:
        return core_colors.AppColors.foodColor;
      case ExpenseCategory.entertainment:
        return core_colors.AppColors.entertainmentColor;
      case ExpenseCategory.shopping:
        return core_colors.AppColors.shoppingColor;
      case ExpenseCategory.investment:
        return core_colors.AppColors.investmentCategoryColor;
      case ExpenseCategory.charity:
        return core_colors.AppColors.charityColor;
      case ExpenseCategory.taxes:
        return core_colors.AppColors.taxesColor;
      case ExpenseCategory.insurance:
        return core_colors.AppColors.insuranceColor;
      case ExpenseCategory.debt:
        return core_colors.AppColors.debtCategoryColor;
      case ExpenseCategory.other:
        return core_colors.AppColors.otherColor;
    }
  }
}

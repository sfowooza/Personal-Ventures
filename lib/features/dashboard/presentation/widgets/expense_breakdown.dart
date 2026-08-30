import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: core_colors.AppColors.expenseColor.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.surface.withOpacity(0.75),
                  theme.colorScheme.surface.withOpacity(0.45),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      core_colors.AppColors.expenseColor.withOpacity(0.15),
                      core_colors.AppColors.expenseColor.withOpacity(0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.pie_chart,
                  size: 22,
                  color: core_colors.AppColors.expenseColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextAnimator(
                      'Expense Breakdown',
                      incomingEffect:
                          WidgetTransitionEffects.incomingSlideInFromLeft(
                        duration: const Duration(milliseconds: 500),
                      ),
                      characterDelay: const Duration(milliseconds: 20),
                      style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'By category',
                      style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms, curve: Curves.easeOutCubic).slideX(begin: -0.3, end: 0, duration: 400.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 24),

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
                    height: 200,
                    child: PieChartWidget(
                      data: chartData,
                      colors: chartColors,
                      centerText: CurrencyFormatter.formatCompact(totalExpenses),
                    ).animate().fadeIn(delay: 200.ms, duration: 500.ms, curve: Curves.easeOutCubic).scale(
                          begin: const Offset(0.85, 0.85),
                          end: const Offset(1.0, 1.0),
                          duration: 500.ms,
                          curve: Curves.easeOutCubic,
                        ),
                  ),

                  const SizedBox(height: 24),

                  // Category list
                  ..._buildCategoryList(data.categoryBreakdown, totalExpenses, theme)
                      .animate(interval: 60.ms)
                      .fadeIn(delay: 400.ms, duration: 400.ms, curve: Curves.easeOutCubic)
                      .slideX(begin: -0.2, end: 0, duration: 400.ms, curve: Curves.easeOutCubic),
                ],
              );
            },
            loading: () => SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    core_colors.AppColors.expenseColor,
                  ),
                ),
              ),
            ),
            error: (_, __) => SizedBox(
              height: 200,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Failed to load breakdown',
                      style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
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
      final color = _getColorForCategory(category);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.08),
              color.withOpacity(0.04),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withOpacity(0.7)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Row(
                children: [
                  Icon(
                    _getIconForCategory(category),
                    size: 18,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      category.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              CurrencyFormatter.format(amount),
              style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withOpacity(0.2),
                    color.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                '${percentage.toStringAsFixed(1)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  IconData _getIconForCategory(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.family:
        return Icons.home;
      case ExpenseCategory.personal:
        return Icons.person;
      case ExpenseCategory.business:
        return Icons.business;
      case ExpenseCategory.education:
        return Icons.school;
      case ExpenseCategory.healthcare:
        return Icons.medical_services;
      case ExpenseCategory.transport:
        return Icons.directions_car;
      case ExpenseCategory.utilities:
        return Icons.lightbulb;
      case ExpenseCategory.food:
        return Icons.restaurant;
      case ExpenseCategory.entertainment:
        return Icons.movie;
      case ExpenseCategory.shopping:
        return Icons.shopping_cart;
      case ExpenseCategory.investment:
        return Icons.trending_up;
      case ExpenseCategory.charity:
        return Icons.volunteer_activism;
      case ExpenseCategory.taxes:
        return Icons.receipt;
      case ExpenseCategory.insurance:
        return Icons.security;
      case ExpenseCategory.debt:
        return Icons.account_balance;
      case ExpenseCategory.airtime:
        return Icons.phone_in_talk;
      case ExpenseCategory.data:
        return Icons.wifi;
      case ExpenseCategory.tvSubscription:
        return Icons.tv;
      case ExpenseCategory.mobileMoneyFees:
        return Icons.phone_iphone;
      case ExpenseCategory.schoolFees:
        return Icons.school;
      case ExpenseCategory.other:
        return Icons.more_horiz;
    }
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
      case ExpenseCategory.airtime:
        return const Color(0xFFFFC107);
      case ExpenseCategory.data:
        return const Color(0xFF00BCD4);
      case ExpenseCategory.tvSubscription:
        return const Color(0xFF7C4DFF);
      case ExpenseCategory.mobileMoneyFees:
        return const Color(0xFFFF5722);
      case ExpenseCategory.schoolFees:
        return core_colors.AppColors.businessColor;
      case ExpenseCategory.other:
        return core_colors.AppColors.otherColor;
    }
  }
}

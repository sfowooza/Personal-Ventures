import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';

/// Financial Summary Widget with comprehensive financial overview
///
/// Features:
/// - Total income display with trend indicator
/// - Total expenses display with trend indicator
/// - Net worth calculation and display
/// - Period selector (daily, weekly, monthly, yearly)
/// - Visual trend indicators (up/down arrows)
/// - Percentage change indicators
/// - Animated counters for values
/// - Customizable layout and styling
class FinancialSummaryWidget extends StatefulWidget {
  final double totalIncome;
  final double totalExpenses;
  final double? savings;
  final double? investments;
  final double? debts;
  final double previousIncome;
  final double previousExpenses;
  final String period;
  final Function(String)? onPeriodChanged;
  final List<SummaryPeriod>? availablePeriods;
  final bool showTrends;
  final bool showPercentage;
  final bool showNetWorth;
  final bool showSavings;
  final bool showInvestments;
  final bool showDebts;
  final EdgeInsetsGeometry? padding;
  final bool compactMode;
  final String? currencyCode;

  const FinancialSummaryWidget({
    super.key,
    required this.totalIncome,
    required this.totalExpenses,
    this.savings,
    this.investments,
    this.debts,
    this.previousIncome = 0,
    this.previousExpenses = 0,
    this.period = 'monthly',
    this.onPeriodChanged,
    this.availablePeriods,
    this.showTrends = true,
    this.showPercentage = true,
    this.showNetWorth = true,
    this.showSavings = true,
    this.showInvestments = true,
    this.showDebts = true,
    this.padding,
    this.compactMode = false,
    this.currencyCode,
  });

  @override
  State<FinancialSummaryWidget> createState() => _FinancialSummaryWidgetState();
}

class _FinancialSummaryWidgetState extends State<FinancialSummaryWidget> {
  @override
  Widget build(BuildContext context) {
    final netWorth = widget.totalIncome - widget.totalExpenses;
    final incomeChange = _calculateChange(widget.totalIncome, widget.previousIncome);
    final expenseChange = _calculateChange(widget.totalExpenses, widget.previousExpenses);
    final netWorthChange = _calculateChange(netWorth, widget.previousIncome - widget.previousExpenses);

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: widget.compactMode ? AppTheme.shadowLow : AppTheme.shadowMedium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with period selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Financial Summary',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (widget.onPeriodChanged != null)
                _buildPeriodSelector(),
            ],
          ),

          const SizedBox(height: 20),

          // Net worth section
          if (widget.showNetWorth) ...[
            _buildNetWorthCard(netWorth, netWorthChange),
            const SizedBox(height: 16),
          ],

          // Income and expenses row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Income',
                  widget.totalIncome,
                  AppColors.incomeColor,
                  Icons.trending_up,
                  widget.showTrends ? incomeChange : null,
                  isPositive: incomeChange?.isPositive ?? true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Total Expenses',
                  widget.totalExpenses,
                  AppColors.expenseColor,
                  Icons.trending_down,
                  widget.showTrends ? expenseChange : null,
                  isPositive: !(expenseChange?.isPositive ?? false),
                ),
              ),
            ],
          ),

          // Additional stats
          if (widget.showSavings || widget.showInvestments || widget.showDebts) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.showSavings && widget.savings != null) ...[
                  Expanded(
                    child: _buildSmallStatCard(
                      'Savings',
                      widget.savings!,
                      AppColors.savingsColor,
                      Icons.savings,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                if (widget.showInvestments && widget.investments != null) ...[
                  Expanded(
                    child: _buildSmallStatCard(
                      'Investments',
                      widget.investments!,
                      AppColors.investmentColor,
                      Icons.show_chart,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                if (widget.showDebts && widget.debts != null) ...[
                  Expanded(
                    child: _buildSmallStatCard(
                      'Debts',
                      widget.debts!,
                      AppColors.debtColor,
                      Icons.money_off,
                    ),
                  ),
                ],
              ],
            ),
          ],

          // Visual representation
          if (!widget.compactMode) ...[
            const SizedBox(height: 20),
            _buildProgressBar(widget.totalIncome, widget.totalExpenses),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, duration: 400.ms);
  }

  Widget _buildPeriodSelector() {
    final effectivePeriods = widget.availablePeriods ?? SummaryPeriod.values;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: effectivePeriods.map((period) {
          final isSelected = widget.period == period.value;
          return InkWell(
            onTap: () => widget.onPeriodChanged?.call(period.value),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1B17FF) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                period.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNetWorthCard(double netWorth, TrendData? change) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: netWorth >= 0
              ? [const Color(0xFF1B17FF).withOpacity(0.1), const Color(0xFF6C68FF).withOpacity(0.1)]
              : [AppColors.expenseColor.withOpacity(0.1), AppColors.expenseColor.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: netWorth >= 0 ? const Color(0xFF1B17FF).withOpacity(0.3) : AppColors.expenseColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                netWorth >= 0 ? Icons.account_balance_wallet : Icons.warning,
                color: netWorth >= 0 ? const Color(0xFF1B17FF) : AppColors.expenseColor,
                size: 24,
              ),
              const SizedBox(width: 8),
              const Text(
                'Net Worth',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              const Spacer(),
              if (widget.showTrends && change != null)
                _buildTrendIndicator(change),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(netWorth, currencyCode: widget.currencyCode),
            style: TextStyle(
              fontSize: widget.compactMode ? 24 : 32,
              fontWeight: FontWeight.bold,
              color: netWorth >= 0 ? const Color(0xFF1B17FF) : AppColors.expenseColor,
            ),
          ),
          if (widget.showPercentage && change != null) ...[
            const SizedBox(height: 4),
            Text(
              '${change.isPositive ? '+' : ''}${change.percentage.toStringAsFixed(1)}% vs previous',
              style: TextStyle(
                fontSize: 12,
                color: change.isPositive ? AppColors.healthExcellent : AppColors.primaryRed,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    double amount,
    Color color,
    IconData icon,
    TrendData? change, {
    bool isPositive = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.showTrends && change != null)
                _buildTrendIndicator(change, small: true),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(amount, currencyCode: widget.currencyCode),
            style: TextStyle(
              fontSize: widget.compactMode ? 18 : 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          if (widget.showPercentage && change != null) ...[
            const SizedBox(height: 2),
            Text(
              '${change.isPositive ? '+' : ''}${change.percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 11,
                color: change.isPositive ? AppColors.healthExcellent : AppColors.primaryRed,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmallStatCard(
    String label,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.formatCompact(amount, currencyCode: widget.currencyCode),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendIndicator(TrendData change, {bool small = false}) {
    final icon = change.isPositive ? Icons.arrow_upward : Icons.arrow_downward;
    final color = change.isPositive ? AppColors.healthExcellent : AppColors.primaryRed;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: small ? 14 : 16, color: color),
        if (!small) ...[
          const SizedBox(width: 4),
          Text(
            '${change.percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProgressBar(double income, double expenses) {
    final total = income + expenses;
    if (total == 0) return const SizedBox.shrink();

    final incomePercent = (income / total * 100).clamp(0.0, 100.0);
    final expensePercent = (expenses / total * 100).clamp(0.0, 100.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.incomeColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Income',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.expenseColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Expenses',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              AnimatedContainer(
                duration: AppTheme.normalAnimation,
                width: incomePercent,
                height: 8,
                color: AppColors.incomeColor,
              ),
              AnimatedContainer(
                duration: AppTheme.normalAnimation,
                width: expensePercent,
                height: 8,
                color: AppColors.expenseColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  TrendData _calculateChange(double current, double previous) {
    if (previous == 0) {
      return TrendData(
        percentage: current > 0 ? 100.0 : 0.0,
        isPositive: current >= 0,
      );
    }

    final percentage = ((current - previous) / previous * 100);
    return TrendData(
      percentage: percentage,
      isPositive: percentage >= 0,
    );
  }
}

class TrendData {
  final double percentage;
  final bool isPositive;

  TrendData({
    required this.percentage,
    required this.isPositive,
  });
}

class SummaryPeriod {
  final String value;
  final String label;

  const SummaryPeriod({
    required this.value,
    required this.label,
  });

  static const List<SummaryPeriod> values = [
    SummaryPeriod(value: 'daily', label: 'Daily'),
    SummaryPeriod(value: 'weekly', label: 'Weekly'),
    SummaryPeriod(value: 'monthly', label: 'Monthly'),
    SummaryPeriod(value: 'quarterly', label: 'Quarterly'),
    SummaryPeriod(value: 'yearly', label: 'Yearly'),
  ];
}
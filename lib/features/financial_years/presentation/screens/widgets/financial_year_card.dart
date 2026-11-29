import 'package:flutter/material.dart';
import '../../../../../../../services/database/drift_service.dart';
import '../../../../../../../services/database/financial_years_table.dart';
import '../../../../../../../core/utils/currency_formatter.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../core/constants/text_styles.dart';

/// Card widget displaying a financial year summary
class FinancialYearCard extends StatelessWidget {
  final FinancialYearData year;
  final FinancialYearSummary? summary;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onClose;
  final VoidCallback? onDelete;

  const FinancialYearCard({
    super.key,
    required this.year,
    this.summary,
    this.isActive = false,
    this.onTap,
    this.onClose,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: isActive
              ? Colors.green.shade400
              : theme.colorScheme.outlineVariant.withOpacity(0.3),
          width: isActive ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with name and status
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          year.name,
                          style: AppTextStyles.headline(context),
                        ),
                        const SizedBox(height: AppTheme.spaceXs),
                        Text(
                          _formatDateRange(year.startDate, year.endDate),
                          style: AppTextStyles.body(context).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 8,
                            height: 8,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.green),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'ACTIVE',
                            style: AppTextStyles.label(context).copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getStatusIcon(year.status),
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatStatus(year.status),
                            style: AppTextStyles.label(context).copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.spaceLg),

              // Financial Summary
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withOpacity(0.5),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryItem(
                        label: 'Income',
                        value: year.totalIncome,
                        valueColor: Colors.green,
                        icon: Icons.arrow_downward,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    Expanded(
                      child: _SummaryItem(
                        label: 'Expenses',
                        value: year.totalExpense,
                        valueColor: Colors.red,
                        icon: Icons.arrow_upward,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    Expanded(
                      child: _SummaryItem(
                        label: 'Net Profit',
                        value: year.netProfit,
                        valueColor:
                            year.netProfit >= 0 ? Colors.green : Colors.red,
                        icon: year.netProfit >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                      ),
                    ),
                  ],
                ),
              ),

              // Action buttons
              if (isActive && onClose != null) ...[
                const SizedBox(height: AppTheme.spaceLg),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onClose,
                    icon: const Icon(Icons.lock_outline, size: 18),
                    label: const Text('Close Financial Year'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade700,
                      side: BorderSide(color: Colors.orange.shade300),
                    ),
                  ),
                ),
              ],

              if (!isActive && onDelete != null) ...[
                const SizedBox(height: AppTheme.spaceLg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.visibility, size: 18),
                        label: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceSm),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      color: Colors.red,
                      tooltip: 'Delete',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateRange(DateTime start, DateTime end) {
    final startFormat = '${_monthName(start.month)} ${start.year}';
    final endFormat = '${_monthName(end.month)} ${end.year}';
    return '$startFormat - $endFormat';
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month - 1];
  }

  String _formatStatus(String status) {
    return status.toUpperCase();
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'closed':
        return Icons.lock;
      case 'archived':
        return Icons.archive;
      default:
        return Icons.help_outline;
    }
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final double value;
  final Color valueColor;
  final IconData icon;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(icon, color: valueColor, size: 20),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          label,
          style: AppTextStyles.label(context).copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyFormatter.format(value),
          style: AppTextStyles.body(context).copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

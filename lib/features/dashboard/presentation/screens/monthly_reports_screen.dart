import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/monthly_reports_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';

class MonthlyReportsScreen extends ConsumerWidget {
  const MonthlyReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(monthlyReportsNotifierProvider);
    final currentRange = ref.watch(currentReportRangeProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Reports'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          PopupMenuButton<ReportRange>(
            initialValue: currentRange,
            icon: const Icon(Icons.filter_list),
            onSelected: (range) {
              ref.read(monthlyReportsNotifierProvider.notifier).setRange(range);
            },
            itemBuilder: (context) => [
              for (final range in ReportRange.values)
                PopupMenuItem(
                  value: range,
                  child: Row(
                    children: [
                      Icon(
                        range == currentRange
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        size: 20,
                        color: range == currentRange
                            ? theme.colorScheme.primary
                            : null,
                      ),
                      const SizedBox(width: AppTheme.spaceMd),
                      Text(range.label),
                    ],
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(monthlyReportsNotifierProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(monthlyReportsNotifierProvider.notifier).refresh(),
        child: reportsAsync.when(
          data: (data) {
            if (data.summaries.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusLg),
                        ),
                        child: Icon(
                          Icons.bar_chart_outlined,
                          size: 34,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceXl),
                      Text(
                        'No data available',
                        style: AppTextStyles.headline(context),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      Text(
                        'Add income or expenses to see monthly reports',
                        style: AppTextStyles.body(context).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Range Summary Card
                  _RangeSummaryCard(data: data),
                  const SizedBox(height: AppTheme.spaceLg),

                  // Stats Grid
                  _StatsGrid(data: data),
                  const SizedBox(height: AppTheme.spaceLg),

                  // Monthly Breakdown
                  Text(
                    'Monthly Breakdown',
                    style: AppTextStyles.headline(context),
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  ...data.summaries
                      .map((summary) => _MonthCard(summary: summary)),
                  const SizedBox(height: 80),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 60, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error loading reports: $error'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.read(monthlyReportsNotifierProvider.notifier).refresh();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeSummaryCard extends StatelessWidget {
  final MonthlyReportsData data;

  const _RangeSummaryCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  data.selectedRange.label,
                  style: AppTextStyles.headline(context),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceMd,
                    vertical: AppTheme.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  ),
                  child: Text(
                    '${data.summaries.length} months',
                    style: AppTextStyles.label(context).copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.cardPadding),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    label: 'Total Income',
                    value: CurrencyFormatter.format(data.totalIncome),
                    valueColor: Colors.green.shade700,
                    icon: Icons.trending_up,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _SummaryItem(
                    label: 'Total Expenses',
                    value: CurrencyFormatter.format(data.totalExpenses),
                    valueColor: Colors.red.shade700,
                    icon: Icons.trending_down,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SummaryItem(
              label: 'Net Cash Flow',
              value: CurrencyFormatter.format(data.netCashFlow),
              valueColor: data.netCashFlow >= 0
                  ? Colors.green.shade700
                  : Colors.red.shade700,
              icon: data.netCashFlow >= 0
                  ? Icons.account_balance_wallet
                  : Icons.money_off,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.label(context).copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          value,
          style: AppTextStyles.headline(context).copyWith(color: valueColor),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final MonthlyReportsData data;

  const _StatsGrid({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Avg Monthly Income',
            value: CurrencyFormatter.format(data.avgMonthlyIncome),
            icon: Icons.show_chart,
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: _StatCard(
            label: 'Avg Monthly Expenses',
            value: CurrencyFormatter.format(data.avgMonthlyExpenses),
            icon: Icons.pie_chart,
            color: Colors.orange,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppTheme.spaceSm),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: AppTheme.spaceSm),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.label(context).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              value,
              style: AppTextStyles.sectionTitle(context).copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  final MonthlySummary summary;

  const _MonthCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final flowColor =
        summary.netCashFlow >= 0 ? Colors.green.shade700 : Colors.red.shade700;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd,
            vertical: AppTheme.spaceSm,
          ),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: flowColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _getMonthAbbreviation(summary.month),
                  style: AppTextStyles.label(context).copyWith(
                    color: flowColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${summary.year}',
                  style: AppTextStyles.label(context).copyWith(
                    color: flowColor.withOpacity(0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          title: Text(
            summary.monthLabel,
            style: AppTextStyles.sectionTitle(context),
          ),
          subtitle: Text(
            '${summary.transactionCount} transactions',
            style: AppTextStyles.label(context).copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                CurrencyFormatter.format(summary.netCashFlow),
                style: AppTextStyles.label(context).copyWith(
                  color: flowColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${summary.savingsRate.toStringAsFixed(1)}% saved',
                style: AppTextStyles.label(context).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          children: [
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Income vs Expenses Row
                  Row(
                    children: [
                      Expanded(
                        child: _DetailRow(
                          label: 'Income',
                          value: CurrencyFormatter.format(summary.totalIncome),
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DetailRow(
                          label: 'Expenses',
                          value:
                              CurrencyFormatter.format(summary.totalExpenses),
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Savings & Investments Row
                  Row(
                    children: [
                      Expanded(
                        child: _DetailRow(
                          label: 'Savings',
                          value:
                              CurrencyFormatter.format(summary.savingsAmount),
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DetailRow(
                          label: 'Investments',
                          value:
                              CurrencyFormatter.format(summary.investmentValue),
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Debt Row
                  Row(
                    children: [
                      Expanded(
                        child: _DetailRow(
                          label: 'Debt Owed',
                          value: CurrencyFormatter.format(summary.debtOwed),
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DetailRow(
                          label: 'Owed to You',
                          value:
                              CurrencyFormatter.format(summary.debtOwedToYou),
                          color: Colors.teal,
                        ),
                      ),
                    ],
                  ),

                  // Expense Breakdown
                  if (summary.expenseBreakdown.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Expense Breakdown',
                      style: AppTextStyles.sectionTitle(context),
                    ),
                    const SizedBox(height: 8),
                    ...summary.expenseBreakdown
                        .take(5)
                        .map((item) => _BreakdownItem(
                              label: item.category,
                              amount: item.amount,
                              percentage: item.percentage,
                              color: Colors.red,
                            )),
                  ],

                  // Income Breakdown
                  if (summary.incomeBreakdown.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Income Breakdown',
                      style: AppTextStyles.sectionTitle(context),
                    ),
                    const SizedBox(height: 8),
                    ...summary.incomeBreakdown
                        .take(5)
                        .map((item) => _BreakdownItem(
                              label: item.type,
                              amount: item.amount,
                              percentage: item.percentage,
                              color: Colors.green,
                            )),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthAbbreviation(int month) {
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
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.label(context).copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXs),
          Text(
            value,
            style: AppTextStyles.sectionTitle(context).copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _BreakdownItem extends StatelessWidget {
  final String label;
  final double amount;
  final double percentage;
  final Color color;

  const _BreakdownItem({
    required this.label,
    required this.amount,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: AppTextStyles.body(context),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              CurrencyFormatter.format(amount),
              style: AppTextStyles.body(context)
                  .copyWith(fontWeight: FontWeight.w500),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          SizedBox(
            width: 50,
            child: Text(
              '${percentage.toStringAsFixed(1)}%',
              style: AppTextStyles.label(context).copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

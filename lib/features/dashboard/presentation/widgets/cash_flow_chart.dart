import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/widgets/charts/line_chart_widget.dart';
import '../providers/dashboard_provider.dart';

class CashFlowChart extends ConsumerWidget {
  const CashFlowChart({super.key});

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
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.show_chart,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cash Flow',
                      style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      'Last 6 months',
                      style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              _buildLegend(theme),
            ],
          ),

          const SizedBox(height: 20),

          // Chart
          dashboardAsync.when(
            data: (data) {
              final labels = data.monthlyIncomeExpenseData
                  .map((d) => _getShortMonth(d.month))
                  .toList();

              return SizedBox(
                height: 180,
                child: LineChartWidget(
                  data: data.monthlyIncomeExpenseData.map((d) => d.income).toList(),
                  labels: labels,
                  lineColor: theme.colorScheme.primary,
                  showArea: true,
                ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0),
              );
            },
            loading: () => const SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, __) => const SizedBox(
              height: 180,
              child: Center(
                child: Icon(Icons.error_outline, size: 48),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Summary stats
          dashboardAsync.when(
            data: (data) {
              return Row(
                children: [
                  Expanded(
                    child: _buildSummaryStat(
                      icon: Icons.arrow_downward,
                      label: 'Avg Income',
                      value: _getAverageIncome(data),
                      color: Colors.green,
                      theme: theme,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 40,
                    color: theme.colorScheme.outlineVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryStat(
                      icon: Icons.arrow_upward,
                      label: 'Avg Expense',
                      value: _getAverageExpense(data),
                      color: Colors.red,
                      theme: theme,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 300.ms);
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(ThemeData theme) {
    return Row(
      children: [
        _buildLegendItem('Income', theme.colorScheme.primary, theme),
        const SizedBox(width: 8),
        _buildLegendItem('Expense', theme.colorScheme.error, theme),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildSummaryStat({
    required IconData icon,
    required String label,
    required double value,
    required Color color,
    required ThemeData theme,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _formatCompactValue(value),
          style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  String _getShortMonth(String fullMonth) {
    // Convert "January 2025" to "Jan"
    final parts = fullMonth.split(' ');
    if (parts.isNotEmpty) {
      return parts[0].substring(0, 3);
    }
    return fullMonth.substring(0, 3);
  }

  double _getAverageIncome(DashboardData data) {
    if (data.monthlyIncomeExpenseData.isEmpty) return 0;
    final total = data.monthlyIncomeExpenseData.map((d) => d.income).reduce((a, b) => a + b);
    return total / data.monthlyIncomeExpenseData.length;
  }

  double _getAverageExpense(DashboardData data) {
    if (data.monthlyIncomeExpenseData.isEmpty) return 0;
    final total = data.monthlyIncomeExpenseData.map((d) => d.expense).reduce((a, b) => a + b);
    return total / data.monthlyIncomeExpenseData.length;
  }

  String _formatCompactValue(double value) {
    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }
}

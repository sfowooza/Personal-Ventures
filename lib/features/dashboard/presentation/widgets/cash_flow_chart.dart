import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.15),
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
                      theme.colorScheme.primaryContainer,
                      theme.colorScheme.primaryContainer.withOpacity(0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.show_chart,
                  size: 22,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextAnimator(
                      'Cash Flow',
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
                      'Last 6 months',
                      style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
              _buildLegend(theme),
            ],
          ).animate().fadeIn(duration: 400.ms, curve: Curves.easeOutCubic).slideX(begin: -0.3, end: 0, duration: 400.ms, curve: Curves.easeOutCubic),

          const SizedBox(height: 24),

          // Chart
          dashboardAsync.when(
            data: (data) {
              final labels = data.monthlyIncomeExpenseData
                  .map((d) => _getShortMonth(d.month))
                  .toList();

              return SizedBox(
                height: 200,
                child: LineChartWidget(
                  data: data.monthlyIncomeExpenseData.map((d) => d.income).toList(),
                  labels: labels,
                  lineColor: theme.colorScheme.primary,
                  showArea: true,
                ).animate().fadeIn(delay: 200.ms, duration: 600.ms, curve: Curves.easeOutCubic).slideX(begin: -0.2, end: 0, duration: 700.ms, curve: Curves.easeOutCubic),
              );
            },
            loading: () => SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary,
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
                      'Failed to load chart',
                      style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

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
                  Container(
                    width: 1,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          theme.colorScheme.outlineVariant.withOpacity(0.0),
                          theme.colorScheme.outlineVariant.withOpacity(0.5),
                          theme.colorScheme.outlineVariant.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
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
              ).animate().fadeIn(delay: 400.ms);
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    ),
  ),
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
          width: 14,
          height: 14,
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
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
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
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: 800.ms,
          builder: (context, animatedValue, child) {
            return Text(
              _formatCompactValue(animatedValue),
              style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: -0.5,
                  ),
            );
          },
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

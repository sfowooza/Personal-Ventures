import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../providers/dashboard_provider.dart';

class NetWorthCard extends ConsumerWidget {
  const NetWorthCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dashboardAsync = ref.watch(dashboardNotifierProvider);

    return dashboardAsync.when(
      data: (data) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withOpacity(0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    color: Colors.white.withOpacity(0.9),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Net Worth',
                    style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white.withOpacity(0.9),
                        ),
                  ),
                  const Spacer(),
                  _buildPercentageBadge(data.savingsRate, theme),
                ],
              ),

              const SizedBox(height: 16),

              // Net Worth Amount
              Text(
                CurrencyFormatter.format(data.netWorth),
                style: theme.textTheme.headlineLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ).animate().fadeIn(duration: 600.ms),

              const SizedBox(height: 16),

              // Breakdown row
              Row(
                children: [
                  _buildStatItem(
                    icon: Icons.arrow_downward,
                    label: 'Income',
                    value: data.totalIncome,
                    color: Colors.green,
                    theme: theme,
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.white.withOpacity(0.2),
                  ),
                  const SizedBox(width: 16),
                  _buildStatItem(
                    icon: Icons.arrow_upward,
                    label: 'Expenses',
                    value: data.totalExpenses,
                    color: Colors.red,
                    theme: theme,
                  ),
                ],
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 12),

              // Assets breakdown
              Wrap(
                spacing: 16,
                children: [
                  _buildSmallStat(
                    icon: Icons.savings,
                    label: 'Savings',
                    value: data.totalSavings,
                    theme: theme,
                  ),
                  _buildSmallStat(
                    icon: Icons.trending_up,
                    label: 'Investments',
                    value: data.totalInvestments,
                    theme: theme,
                  ),
                  if (data.totalDebtOwed > 0)
                    _buildSmallStat(
                      icon: Icons.money_off,
                      label: 'Debt',
                      value: -data.totalDebtOwed,
                      theme: theme,
                    ),
                ],
              ).animate().fadeIn(delay: 400.ms),
            ],
          ),
        );
      },
      loading: () => _buildLoadingCard(theme),
      error: (_, __) => _buildErrorCard(theme),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required double value,
    required Color color,
    required ThemeData theme,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.7),
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(value),
            style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallStat({
    required IconData icon,
    required String label,
    required double value,
    required ThemeData theme,
  }) {
    final isNegative = value < 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.white.withOpacity(0.7),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.7),
              ),
        ),
        Text(
          CurrencyFormatter.format(value.abs()),
          style: theme.textTheme.bodySmall?.copyWith(
                color: isNegative
                    ? Colors.red.shade200
                    : Colors.white,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  Widget _buildPercentageBadge(double savingsRate, ThemeData theme) {
    final isPositive = savingsRate >= 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive ? Icons.trending_up : Icons.trending_down,
            size: 14,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            '${savingsRate.abs().toStringAsFixed(1)}% saved',
            style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withOpacity(0.5),
            theme.colorScheme.primary.withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Text(
            'Failed to load net worth',
            style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
          ),
        ],
      ),
    );
  }
}

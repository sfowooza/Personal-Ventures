import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../providers/dashboard_provider.dart';

class NetWorthCard extends ConsumerStatefulWidget {
  const NetWorthCard({super.key});

  @override
  ConsumerState<NetWorthCard> createState() => _NetWorthCardState();
}

class _NetWorthCardState extends ConsumerState<NetWorthCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.005).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dashboardAsync = ref.watch(dashboardNotifierProvider);

    return dashboardAsync.when(
      data: (data) {
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withOpacity(0.8),
                      theme.colorScheme.primary.withOpacity(0.6),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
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
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.account_balance_wallet,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextAnimator(
                          'Net Worth',
                          incomingEffect:
                              WidgetTransitionEffects.incomingSlideInFromLeft(
                            duration: const Duration(milliseconds: 500),
                          ),
                          characterDelay: const Duration(milliseconds: 20),
                          style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white.withOpacity(0.95),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const Spacer(),
                        _buildPercentageBadge(data.savingsRate, theme),
                      ],
                    ).animate().fadeIn(duration: 400.ms, curve: Curves.easeOutCubic).slideX(begin: -0.3, end: 0, duration: 400.ms, curve: Curves.easeOutCubic),

                    const SizedBox(height: 20),

                    // Net Worth Amount with animated counting
                    _AnimatedCounter(
                      value: data.netWorth,
                      duration: 1200.ms,
                      style: theme.textTheme.headlineLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                    ).animate(delay: 200.ms)
                     .fadeIn(duration: 500.ms, curve: Curves.easeOutCubic)
                     .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.0, 1.0), duration: 500.ms, curve: Curves.easeOutCubic),

                    const SizedBox(height: 24),

                    // Breakdown row
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatItem(
                            icon: Icons.arrow_downward,
                            label: 'Income',
                            value: data.totalIncome,
                            color: Colors.green.shade300,
                            theme: theme,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.0),
                                Colors.white.withOpacity(0.3),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: _buildStatItem(
                            icon: Icons.arrow_upward,
                            label: 'Expenses',
                            value: data.totalExpenses,
                            color: Colors.red.shade300,
                            theme: theme,
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms, duration: 500.ms, curve: Curves.easeOutCubic).slideX(begin: -0.2, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),

                    const SizedBox(height: 16),

                    // Assets breakdown
                    Wrap(
                      spacing: 20,
                      runSpacing: 12,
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
                    ).animate().fadeIn(delay: 600.ms, duration: 500.ms, curve: Curves.easeOutCubic).slideX(begin: -0.2, end: 0, duration: 600.ms, curve: Curves.easeOutCubic),
                  ],
                ),
              ),
            );
          },
        ).animate()
         .fadeIn(duration: 600.ms, curve: Curves.easeOutCubic)
         .slideX(begin: -0.2, end: 0, duration: 700.ms, curve: Curves.easeOutCubic)
         .scale(begin: const Offset(0.97, 0.97), end: const Offset(1.0, 1.0), duration: 600.ms, curve: Curves.easeOutCubic);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, size: 12, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _AnimatedCounter(
          value: value,
          duration: 800.ms,
          style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
        ),
      ],
    );
  }

  Widget _buildSmallStat({
    required IconData icon,
    required String label,
    required double value,
    required ThemeData theme,
  }) {
    final isNegative = value < 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isNegative ? Colors.red.shade300 : Colors.white.withOpacity(0.8),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
          ),
          Text(
            CurrencyFormatter.format(value.abs()),
            style: theme.textTheme.bodySmall?.copyWith(
                  color: isNegative
                      ? Colors.red.shade200
                      : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPercentageBadge(double savingsRate, ThemeData theme) {
    final isPositive = savingsRate >= 0;
    final color = isPositive ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.3),
            color.withOpacity(0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: 600.ms,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: child,
              );
            },
            child: Icon(
              isPositive ? Icons.trending_up : Icons.trending_down,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${savingsRate.abs().toStringAsFixed(1)}% saved',
            style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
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

class _AnimatedCounter extends StatelessWidget {
  final double value;
  final Duration duration;
  final TextStyle? style;

  const _AnimatedCounter({
    required this.value,
    required this.duration,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      builder: (context, animatedValue, child) {
        return Text(
          CurrencyFormatter.format(animatedValue),
          style: style,
        );
      },
    );
  }
}
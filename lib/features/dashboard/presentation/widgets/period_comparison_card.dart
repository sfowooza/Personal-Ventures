import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/analytics/period_comparison_service.dart';
import '../providers/period_filter_provider.dart';

/// Card showing period-over-period comparison (MoM/YoY deltas).
///
/// Displays income, expense, and savings rate changes vs the previous
/// period with color-coded arrows (green = improvement, red = regression).
class PeriodComparisonCard extends ConsumerStatefulWidget {
  const PeriodComparisonCard({super.key});

  @override
  ConsumerState<PeriodComparisonCard> createState() =>
      _PeriodComparisonCardState();
}

class _PeriodComparisonCardState extends ConsumerState<PeriodComparisonCard> {
  PeriodComparison? _comparison;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadComparison();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Note: ref.listen must be called in build(), not didChangeDependencies
  }

  Future<void> _loadComparison() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final periodState = ref.read(periodFilterNotifierProvider);
      final entityId = ref.read(entityContextProvider);
      final range = periodState.dateRange;

      // Calculate the equivalent previous period
      final duration = range.end.difference(range.start);
      final previousEnd = range.start.subtract(const Duration(days: 1));
      final previousStart = previousEnd.subtract(duration);

      final comparison = await PeriodComparisonService.fetchComparison(
        currentStart: range.start,
        currentEnd: range.end,
        previousStart: previousStart,
        previousEnd: previousEnd,
        entityId: entityId,
      );

      if (mounted) {
        setState(() {
          _comparison = comparison;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    // Listen for period and entity changes to reload data
    ref.listen(periodFilterNotifierProvider, (_, __) => _loadComparison());
    ref.listen(entityContextProvider, (_, __) => _loadComparison());

    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.cardPadding),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withOpacity(0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Icon(
                    Icons.compare_arrows,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppTheme.spaceMd),
                TextAnimator(
                  'Period Comparison',
                  incomingEffect:
                      WidgetTransitionEffects.incomingSlideInFromLeft(
                    duration: const Duration(milliseconds: 500),
                  ),
                  characterDelay: const Duration(milliseconds: 20),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.cardPadding),
            const Center(child: CircularProgressIndicator()),
          ],
        ),
      )
          .animate()
          .fadeIn(duration: Duration(milliseconds: reduceMotion ? 0 : 400));
    }

    if (_error != null || _comparison == null) {
      return const SizedBox.shrink();
    }

    final c = _comparison!;
    final periodState = ref.read(periodFilterNotifierProvider);
    final periodLabel = _getPeriodLabel(periodState.period);

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: AppTheme.shadowSubtle,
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
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Icon(
                  Icons.compare_arrows,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextAnimator(
                      'Period Comparison',
                      incomingEffect:
                          WidgetTransitionEffects.incomingSlideInFromLeft(
                        duration: const Duration(milliseconds: 500),
                      ),
                      characterDelay: const Duration(milliseconds: 20),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'vs previous $periodLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.cardPadding),

          // Delta cards
          Row(
            children: [
              Expanded(
                child: _DeltaTile(
                  label: 'Income',
                  delta: c.incomeDelta,
                  deltaPercent: c.incomeDeltaPercent,
                  isPositiveGood: true,
                  theme: theme,
                ),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: _DeltaTile(
                  label: 'Expenses',
                  delta: c.expenseDelta,
                  deltaPercent: c.expenseDeltaPercent,
                  isPositiveGood: false,
                  theme: theme,
                ),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: _DeltaTile(
                  label: 'Savings Rate',
                  delta: c.savingsRateDelta,
                  deltaPercent: c.savingsRateDelta,
                  isPositiveGood: true,
                  isPercentage: true,
                  theme: theme,
                ),
              ),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(
            duration: Duration(milliseconds: reduceMotion ? 0 : 400),
            curve: Curves.easeOutCubic)
        .slideY(
            begin: 0.15,
            end: 0,
            duration: Duration(milliseconds: reduceMotion ? 0 : 400),
            curve: Curves.easeOutCubic);
  }

  String _getPeriodLabel(PeriodFilter period) {
    switch (period) {
      case PeriodFilter.day:
        return 'day';
      case PeriodFilter.week:
        return 'week';
      case PeriodFilter.month:
        return 'month';
      case PeriodFilter.year:
        return 'year';
    }
  }
}

/// A single delta tile showing the change for one metric.
class _DeltaTile extends StatelessWidget {
  final String label;
  final double delta;
  final double deltaPercent;
  final bool isPositiveGood;
  final bool isPercentage;
  final ThemeData theme;

  const _DeltaTile({
    required this.label,
    required this.delta,
    required this.deltaPercent,
    required this.isPositiveGood,
    required this.theme,
    this.isPercentage = false,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = delta > 0;
    final isNegative = delta < 0;
    // "Good" means the change is favorable
    final isGood = isPositive == isPositiveGood;
    final color = isGood
        ? Colors.green
        : isNegative
            ? Colors.red
            : theme.colorScheme.onSurfaceVariant;

    final arrowIcon = isPositive
        ? Icons.arrow_upward
        : isNegative
            ? Icons.arrow_downward
            : Icons.remove;

    final deltaStr = isPercentage
        ? '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)}%'
        : '${delta >= 0 ? '+' : ''}${CurrencyFormatter.format(delta)}';

    final percentStr =
        '${deltaPercent >= 0 ? '+' : ''}${deltaPercent.toStringAsFixed(1)}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(arrowIcon, size: 16, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                deltaStr,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (!isPercentage) ...[
          const SizedBox(height: 2),
          Text(
            percentStr,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color.withOpacity(0.8),
            ),
          ),
        ],
      ],
    );
  }
}

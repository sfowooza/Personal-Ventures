import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/utils/currency_formatter.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../core/constants/text_styles.dart';
import '../../../../../../../core/animations/animation_utils.dart';
import '../../../../../../../services/database/drift_service.dart';
import '../../../../../../../services/database/financial_years_table.dart';
import '../../providers/financial_year_provider.dart';

/// Bottom sheet showing detailed breakdown of a financial year
class YearDetailBottomSheet extends ConsumerStatefulWidget {
  final FinancialYearData year;

  const YearDetailBottomSheet({
    super.key,
    required this.year,
  });

  @override
  ConsumerState<YearDetailBottomSheet> createState() =>
      _YearDetailBottomSheetState();
}

class _YearDetailBottomSheetState extends ConsumerState<YearDetailBottomSheet> {
  bool _isLoadingDetails = true;
  List<Map<String, dynamic>> _monthlyBreakdown = [];
  ArchivedFinancialData? _archivedData;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoadingDetails = true);

    try {
      final breakdown = await ref
          .read(financialYearsNotifierProvider.notifier)
          .getMonthlyBreakdown(widget.year.id);

      // If closed year, also load archived data
      if (widget.year.status != FinancialYearStatus.active.name) {
        _archivedData = await ref
            .read(financialYearsNotifierProvider.notifier)
            .getArchivedYearData(widget.year.id);
      }

      if (mounted) {
        setState(() {
          _monthlyBreakdown = breakdown;
          _isLoadingDetails = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingDetails = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isClosed = widget.year.status != FinancialYearStatus.active.name;
    final reduceMotion = useReducedMotion(context);

    Widget enter(
      Widget child, {
      int delay = 0,
      bool scaleY = false,
      double begin = 0.1,
    }) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      if (scaleY) {
        return animated.scaleY(
          begin: 0.0,
          end: 1.0,
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
      }
      return animated.slideY(
          begin: begin, end: 0, curve: AppTheme.easeOutCurve);
    }

    return enter(
      Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXl),
          ),
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withOpacity(0.3),
            ),
          ),
        ),
        child: Column(
          children: [
            // Handle
            enter(
              Container(
                margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceMd),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              scaleY: true,
            ),

            // Header
            enter(
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.screenPadding),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spaceSm),
                      decoration: BoxDecoration(
                        color: isClosed
                            ? Colors.orange.shade100
                            : Colors.green.shade100,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(
                        isClosed ? Icons.lock : Icons.calendar_today,
                        color: isClosed
                            ? Colors.orange.shade700
                            : Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.year.name,
                            style: AppTextStyles.headline(context),
                          ),
                          Text(
                            _formatDateRange(
                                widget.year.startDate, widget.year.endDate),
                            style: AppTextStyles.body(context).copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              delay: 50,
            ),

            const Divider(),

            // Content
            Expanded(
              child: _isLoadingDetails
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      children: [
                        // Summary Cards
                        enter(
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  label: 'Income',
                                  value: widget.year.totalIncome,
                                  icon: Icons.arrow_downward,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: AppTheme.spaceMd),
                              Expanded(
                                child: _StatCard(
                                  label: 'Expenses',
                                  value: widget.year.totalExpense,
                                  icon: Icons.arrow_upward,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                          delay: 100,
                        ),
                        const SizedBox(height: AppTheme.spaceMd),
                        enter(
                          _StatCard(
                            label: 'Net Profit',
                            value: widget.year.netProfit,
                            icon: widget.year.netProfit >= 0
                                ? Icons.trending_up
                                : Icons.trending_down,
                            color: widget.year.netProfit >= 0
                                ? Colors.green
                                : Colors.red,
                            fullWidth: true,
                          ),
                          delay: 150,
                        ),

                        const SizedBox(height: AppTheme.sectionGap),

                        // Monthly Breakdown
                        enter(
                          Text(
                            'Monthly Breakdown',
                            style: AppTextStyles.headline(context),
                          ),
                          delay: 200,
                        ),
                        const SizedBox(height: AppTheme.spaceLg),

                        if (_monthlyBreakdown.isEmpty)
                          enter(
                            Container(
                              padding:
                                  const EdgeInsets.all(AppTheme.cardPadding),
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusMd),
                              ),
                              child: Center(
                                child: Text(
                                  'No transaction data available',
                                  style: AppTextStyles.body(context).copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            delay: 250,
                          )
                        else
                          ...(_monthlyBreakdown.asMap().entries.map((entry) {
                            final index = entry.key;
                            final month = entry.value;
                            return enter(
                              _MonthCard(
                                month: month,
                                onTap: () => _showMonthDetails(context, month),
                              ),
                              delay: 250 + index * 50,
                            );
                          })),

                        const SizedBox(height: AppTheme.sectionGap),

                        // Archived Data Info
                        if (isClosed) ...[
                          enter(
                            Container(
                              padding: const EdgeInsets.all(AppTheme.spaceMd),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.lock,
                                          color: Colors.blue.shade700,
                                          size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Archived Data',
                                        style:
                                            AppTextStyles.sectionTitle(context)
                                                .copyWith(
                                                    color:
                                                        Colors.blue.shade900),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'This financial year has been closed and all data is encrypted.',
                                    style: AppTextStyles.body(context).copyWith(
                                      color: Colors.blue.shade900,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  if (_archivedData != null) ...[
                                    _ArchivedStat(
                                      label: 'Incomes',
                                      count: _archivedData!.incomes.length,
                                    ),
                                    _ArchivedStat(
                                      label: 'Expenses',
                                      count: _archivedData!.expenses.length,
                                    ),
                                    _ArchivedStat(
                                      label: 'Investments',
                                      count: _archivedData!.investments.length,
                                    ),
                                    _ArchivedStat(
                                      label: 'Savings',
                                      count: _archivedData!.savings.length,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            delay: 300,
                          ),
                        ],
                      ],
                    ),
            ),

            // Export Button
            if (isClosed)
              enter(
                Padding(
                  padding: const EdgeInsets.all(AppTheme.spaceMd),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _exportYear(context),
                      icon: const Icon(Icons.download),
                      label: const Text('Export Data'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                      ),
                    ),
                  ),
                ),
                delay: 350,
              ),
          ],
        ),
      ),
      begin: 0.05,
    );
  }

  void _showMonthDetails(BuildContext context, Map<String, dynamic> month) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${month['monthName']} ${month['year']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow('Income', CurrencyFormatter.format(month['income']),
                Colors.green),
            _DetailRow('Expenses', CurrencyFormatter.format(month['expense']),
                Colors.red),
            _DetailRow(
                'Net Profit',
                CurrencyFormatter.format(month['netProfit']),
                month['netProfit'] >= 0 ? Colors.green : Colors.red),
            const SizedBox(height: 12),
            Text('Transactions: ${month['transactionCount']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportYear(BuildContext context) async {
    try {
      final data = await ref
          .read(financialYearsNotifierProvider.notifier)
          .exportFinancialYear(widget.year.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Data exported: ${data.length} characters'),
          action: SnackBarAction(
            label: 'OK',
            onPressed: () {},
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDateRange(DateTime start, DateTime end) {
    return '${start.day}/${start.month}/${start.year} - ${end.day}/${end.month}/${end.year}';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final bool fullWidth;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spaceSm),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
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
                  CurrencyFormatter.format(value),
                  style: AppTextStyles.headline(context).copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  final Map<String, dynamic> month;
  final VoidCallback? onTap;

  const _MonthCard({
    super.key,
    required this.month,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isProfitable = month['netProfit'] >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isProfitable
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        month['monthName'].toString().substring(0, 3),
                        style: AppTextStyles.label(context)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        month['transactionCount'].toString(),
                        style: AppTextStyles.label(context).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.spaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        month['monthName'],
                        style: AppTextStyles.sectionTitle(context),
                      ),
                      const SizedBox(height: AppTheme.spaceXs),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppTheme.spaceXs,
                        runSpacing: AppTheme.spaceXs,
                        children: [
                          Icon(Icons.arrow_downward,
                              size: 14, color: Colors.green),
                          Text(
                            CurrencyFormatter.format(month['income']),
                            style: AppTextStyles.label(context).copyWith(
                              color: Colors.green,
                            ),
                          ),
                          Icon(Icons.arrow_upward, size: 14, color: Colors.red),
                          Text(
                            CurrencyFormatter.format(month['expense']),
                            style: AppTextStyles.label(context).copyWith(
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(month['netProfit']),
                      style: AppTextStyles.sectionTitle(context).copyWith(
                        color: isProfitable ? Colors.green : Colors.red,
                      ),
                    ),
                    Text(
                      isProfitable ? 'Profit' : 'Loss',
                      style: AppTextStyles.label(context).copyWith(
                        color: isProfitable ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchivedStat extends StatelessWidget {
  final String label;
  final int count;

  const _ArchivedStat({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.label(context)),
          Text('$count records',
              style: AppTextStyles.label(context)
                  .copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DetailRow(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.body(context)),
        Text(value,
            style: AppTextStyles.body(context)
                .copyWith(color: color, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

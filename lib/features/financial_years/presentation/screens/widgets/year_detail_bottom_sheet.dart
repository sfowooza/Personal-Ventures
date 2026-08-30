import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/utils/currency_formatter.dart';
import '../../../../../../../core/theme/app_theme.dart';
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

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.colorScheme.surface,
            theme.colorScheme.surfaceContainerLowest,
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          )
              .animate()
              .fadeIn(duration: AppTheme.normalAnimation)
              .scaleY(
                begin: 0.0,
                end: 1.0,
                curve: AppTheme.easeOutCurve,
                duration: AppTheme.normalAnimation,
              ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isClosed
                        ? Colors.orange.shade100
                        : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isClosed ? Icons.lock : Icons.calendar_today,
                    color: isClosed
                        ? Colors.orange.shade700
                        : Colors.green.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.year.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatDateRange(widget.year.startDate, widget.year.endDate),
                        style: theme.textTheme.bodyMedium?.copyWith(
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
          )
              .animate(delay: 50.ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

          const Divider(),

          // Content
          Expanded(
            child: _isLoadingDetails
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Summary Cards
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              label: 'Expenses',
                              value: widget.year.totalExpense,
                              icon: Icons.arrow_upward,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      )
                          .animate(delay: 100.ms)
                          .fadeIn(duration: AppTheme.normalAnimation)
                          .slideY(
                              begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                      const SizedBox(height: 12),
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
                      )
                          .animate(delay: 150.ms)
                          .fadeIn(duration: AppTheme.normalAnimation)
                          .slideY(
                              begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

                      const SizedBox(height: 24),

                      // Monthly Breakdown
                      const Text(
                        'Monthly Breakdown',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                          .animate(delay: 200.ms)
                          .fadeIn(duration: AppTheme.normalAnimation)
                          .slideY(
                              begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                      const SizedBox(height: 16),

                      if (_monthlyBreakdown.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('No transaction data available'),
                          ),
                        )
                            .animate(delay: 250.ms)
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .slideY(
                                begin: 0.1,
                                end: 0,
                                curve: AppTheme.easeOutCurve)
                      else
                        ...(_monthlyBreakdown.asMap().entries.map((entry) {
                          final index = entry.key;
                          final month = entry.value;
                          return _MonthCard(
                            month: month,
                            onTap: () => _showMonthDetails(context, month),
                          )
                              .animate(delay: (250 + index * 50).ms)
                              .fadeIn(duration: AppTheme.normalAnimation)
                              .slideY(
                                  begin: 0.1,
                                  end: 0,
                                  curve: AppTheme.easeOutCurve);
                        })),

                      const SizedBox(height: 24),

                      // Archived Data Info
                      if (isClosed) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.lock,
                                      color: Colors.blue.shade700, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Archived Data',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'This financial year has been closed and all data is encrypted.',
                                style: TextStyle(
                                  fontSize: 13,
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
                        )
                            .animate(delay: 300.ms)
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .slideY(
                                begin: 0.1,
                                end: 0,
                                curve: AppTheme.easeOutCurve),
                      ],
                    ],
                  ),
          ),

          // Export Button
          if (isClosed)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _exportYear(context),
                  icon: const Icon(Icons.download),
                  label: const Text('Export Data'),
                ),
              ),
            )
                .animate(delay: 350.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.05, end: 0, curve: AppTheme.easeOutCurve);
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
            _DetailRow('Income', CurrencyFormatter.format(month['income']), Colors.green),
            _DetailRow('Expenses', CurrencyFormatter.format(month['expense']), Colors.red),
            _DetailRow('Net Profit', CurrencyFormatter.format(month['netProfit']),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.format(value),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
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
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isProfitable
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        month['monthName'].toString().substring(0, 3),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        month['transactionCount'].toString(),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        month['monthName'],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.arrow_downward,
                              size: 14, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            CurrencyFormatter.format(month['income']),
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(Icons.arrow_upward, size: 14, color: Colors.red),
                          const SizedBox(width: 4),
                          Text(
                            CurrencyFormatter.format(month['expense']),
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w500,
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isProfitable ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      isProfitable ? 'Profit' : 'Loss',
                      style: theme.textTheme.bodySmall?.copyWith(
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text('$count records',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              )),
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
        Text(label),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../services/database/drift_service.dart';
import '../../providers/financial_year_provider.dart';

/// Dialog for closing a financial year
/// Shows summary and confirmation before archiving
class CloseYearDialog extends ConsumerStatefulWidget {
  final FinancialYearData year;
  final VoidCallback onClosed;

  const CloseYearDialog({
    super.key,
    required this.year,
    required this.onClosed,
  });

  @override
  ConsumerState<CloseYearDialog> createState() => _CloseYearDialogState();
}

class _CloseYearDialogState extends ConsumerState<CloseYearDialog> {
  bool _isClosing = false;
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _closeYear() async {
    setState(() => _isClosing = true);

    final success = await ref.read(financialYearsNotifierProvider.notifier).closeFinancialYear(
          yearId: widget.year.id,
          closedBy: 'User',
          notes: _notesController.text.isEmpty ? null : _notesController.text,
        );

    if (mounted) {
      setState(() => _isClosing = false);
    }

    if (!mounted) return;

    if (success) {
      Navigator.pop(context);
      widget.onClosed();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Financial year closed successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to close financial year'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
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
        mainAxisSize: MainAxisSize.min,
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.lock,
                    color: Colors.orange.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Close Financial Year',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.year.name,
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
          Flexible(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Warning
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
                          const SizedBox(width: 12),
                          const Text(
                            'Important',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Closing a financial year will:',
                        style: TextStyle(
                          color: Colors.orange.shade900,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...[
                        '• Archive all transactions within this period',
                        '• Encrypt all data with AES-256 encryption',
                        '• Generate a final financial summary',
                        '• Make the year read-only (no more edits)',
                      ].map((text) => Padding(
                            padding: const EdgeInsets.only(left: 8, bottom: 4),
                            child: Text(
                              text,
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontSize: 13,
                              ),
                            ),
                          )),
                    ],
                  ),
                )
                    .animate(delay: 100.ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                const SizedBox(height: 24),

                // Summary
                const Text(
                  'Financial Summary',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                )
                    .animate(delay: 150.ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: 'Total Income',
                        amount: widget.year.totalIncome,
                        icon: Icons.arrow_downward,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Total Expenses',
                        amount: widget.year.totalExpense,
                        icon: Icons.arrow_upward,
                        color: Colors.red,
                      ),
                    ),
                  ],
                )
                    .animate(delay: 200.ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                const SizedBox(height: 12),
                _SummaryCard(
                  label: 'Net Profit',
                  amount: widget.year.netProfit,
                  icon: widget.year.netProfit >= 0
                      ? Icons.trending_up
                      : Icons.trending_down,
                  color: widget.year.netProfit >= 0
                      ? Colors.green
                      : Colors.red,
                  fullWidth: true,
                )
                    .animate(delay: 250.ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

                const SizedBox(height: 24),

                // Notes
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Add any notes about closing this financial year...',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.note),
                  ),
                )
                    .animate(delay: 300.ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
              ],
            ),
          ),

          // Actions
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isClosing ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: _isClosing ? null : _closeYear,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isClosing
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Close Year'),
                  ),
                ),
              ],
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
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;
  final bool fullWidth;

  const _SummaryCard({
    required this.label,
    required this.amount,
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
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
                  _formatCurrency(amount),
                  style: theme.textTheme.titleMedium?.copyWith(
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

  String _formatCurrency(double value) {
    return 'UGX ${value.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )}';
  }
}

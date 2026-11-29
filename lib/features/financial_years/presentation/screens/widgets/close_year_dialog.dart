import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../core/constants/text_styles.dart';
import '../../../../../../../core/animations/animation_utils.dart';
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

    final success = await ref
        .read(financialYearsNotifierProvider.notifier)
        .closeFinancialYear(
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
    final reduceMotion = useReducedMotion(context);

    Widget enter(
      Widget child, {
      int delay = 0,
      bool scale = false,
      bool scaleY = false,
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
      if (scale) {
        return animated.scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
      }
      return animated.slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
    }

    return enter(
      Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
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
          mainAxisSize: MainAxisSize.min,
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
                        color: Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(
                        Icons.lock,
                        color: Colors.orange.shade700,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Close Financial Year',
                            style: AppTextStyles.headline(context),
                          ),
                          Text(
                            widget.year.name,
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
            Flexible(
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.screenPadding),
                children: [
                  // Warning
                  enter(
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spaceMd),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  color: Colors.orange.shade700),
                              const SizedBox(width: AppTheme.spaceMd),
                              Text(
                                'Important',
                                style: AppTextStyles.sectionTitle(context)
                                    .copyWith(
                                  color: Colors.orange.shade900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          Text(
                            'Closing a financial year will:',
                            style: AppTextStyles.body(context).copyWith(
                              color: Colors.orange.shade900,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spaceSm),
                          ...[
                            '• Archive all transactions within this period',
                            '• Encrypt all data with AES-256 encryption',
                            '• Generate a final financial summary',
                            '• Make the year read-only (no more edits)',
                          ].map((text) => Padding(
                                padding: const EdgeInsets.only(
                                  left: AppTheme.spaceSm,
                                  bottom: AppTheme.spaceXs,
                                ),
                                child: Text(
                                  text,
                                  style: AppTextStyles.label(context).copyWith(
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              )),
                        ],
                      ),
                    ),
                    delay: 100,
                  ),
                  const SizedBox(height: AppTheme.sectionGap),

                  // Summary
                  enter(
                    Text(
                      'Financial Summary',
                      style: AppTextStyles.sectionTitle(context),
                    ),
                    delay: 150,
                  ),
                  const SizedBox(height: AppTheme.spaceLg),

                  enter(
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
                        const SizedBox(width: AppTheme.spaceMd),
                        Expanded(
                          child: _SummaryCard(
                            label: 'Total Expenses',
                            amount: widget.year.totalExpense,
                            icon: Icons.arrow_upward,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                    delay: 200,
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  enter(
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
                    ),
                    delay: 250,
                  ),

                  const SizedBox(height: AppTheme.sectionGap),

                  // Notes
                  enter(
                    TextField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Notes (Optional)',
                        hintText:
                            'Add any notes about closing this financial year...',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.note),
                      ),
                    ),
                    delay: 300,
                  ),
                ],
              ),
            ),

            // Actions
            enter(
              Padding(
                padding: const EdgeInsets.all(AppTheme.screenPadding),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isClosing ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: AppTheme.spaceMd),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isClosing ? null : _closeYear,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(
                              vertical: AppTheme.spaceMd),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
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
              ),
              delay: 350,
            ),
          ],
        ),
      ),
      scale: true,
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
            child: Icon(icon, color: color, size: 20),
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
                  _formatCurrency(amount),
                  style: AppTextStyles.sectionTitle(context).copyWith(
                    color: color,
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

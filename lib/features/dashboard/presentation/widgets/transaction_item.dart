import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import 'transaction_details_sheet.dart';

class TransactionItem extends ConsumerWidget {
  final int id;
  final String type; // 'income' or 'expense'
  final DateTime date;
  final double amount;
  final String description;
  final String category;
  final bool isIncoming;

  /// Currency of [amount] as entered; shown on the row label.
  final String currencyCode;

  const TransactionItem({
    super.key,
    required this.id,
    required this.type,
    required this.date,
    required this.amount,
    required this.description,
    required this.category,
    required this.isIncoming,
    this.currencyCode = 'UGX',
  });

  /// Shared splits stream; no call-site changes needed for existing lists.
  int _splitCategoryCount(WidgetRef ref) =>
      ref
          .watch(transactionSplitsProvider)
          .value
          ?.where((s) =>
              s.parentKind == SplitAllocationService.expenseParentKind &&
              s.parentId == id)
          .map((s) => s.category)
          .toSet()
          .length ??
      0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final splitCategories = _splitCategoryCount(ref);

    return Dismissible(
      key: Key('$type-$id'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmation(context);
      },
      onDismissed: (direction) {
        _deleteTransaction(context);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.primaryRed,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: const Icon(
          Icons.delete,
          color: AppColors.white,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spaceSm),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(
            color: theme.colorScheme.primary.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.surface.withOpacity(0.7),
                    theme.colorScheme.surface.withOpacity(0.4),
                  ],
                ),
              ),
              child: InkWell(
                onTap: () => _showDetails(context),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.cardPadding),
                  child: Row(
                    children: [
                      // Icon
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isIncoming
                              ? AppColors.secondaryGreen.withOpacity(0.1)
                              : AppColors.primaryRed.withOpacity(0.1),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Icon(
                          isIncoming
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                          color: isIncoming
                              ? AppColors.secondaryGreen
                              : AppColors.primaryRed,
                        ),
                      ),
                      const SizedBox(width: AppTheme.cardPadding),

                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              description,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                // Category tag
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusXs),
                                  ),
                                  child: Text(
                                    _formatCategory(category),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppTheme.spaceSm),
                                // Time
                                Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('HH:mm').format(date),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Amount
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.formatWithCode(amount,
                                currencyCode: currencyCode),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isIncoming
                                  ? AppColors.secondaryGreen
                                  : AppColors.primaryRed,
                            ),
                          ),
                          Text(
                            isIncoming ? 'Income' : 'Expense',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (!isIncoming && splitCategories > 0)
                            Text(
                              'Split: $splitCategories categories',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      )
          .animate()
          .fadeIn(
              duration: Duration(milliseconds: reduceMotion ? 0 : 300),
              curve: Curves.easeOutCubic)
          .slideX(
              begin: -0.2,
              end: 0,
              duration: Duration(milliseconds: reduceMotion ? 0 : 300),
              curve: Curves.easeOutCubic),
    );
  }

  String _formatCategory(String category) {
    // Convert camelCase to Title Case
    final buffer = StringBuffer();
    for (int i = 0; i < category.length; i++) {
      final char = category[i];
      if (char.toUpperCase() == char && i > 0) {
        buffer.write(' ${char.toLowerCase()}');
      } else {
        buffer.write(char);
      }
    }
    final result = buffer.toString();
    return result
        .split(' ')
        .map((word) =>
            word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Are you sure you want to delete this $type?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryRed,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTransaction(BuildContext context) async {
    try {
      final db = DriftService.instance;

      if (type == 'income') {
        await (db.delete(db.incomes)..where((tbl) => tbl.id.equals(id))).go();
      } else {
        // Remove child splits with the parent expense.
        await (db.delete(db.transactionSplits)
              ..where((tbl) => tbl.parentKind
                  .equals(SplitAllocationService.expenseParentKind))
              ..where((tbl) => tbl.parentId.equals(id)))
            .go();
        await (db.delete(db.expenses)..where((tbl) => tbl.id.equals(id))).go();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$type deleted successfully'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                // TODO: Implement undo functionality
              },
            ),
          ),
        );
        // Navigate back to refresh the list
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting $type: $e')),
        );
      }
    }
  }

  /// Open the shared full detail sheet. The Dismissible keeps swipe-to-delete;
  /// a plain tap is safe to handle here.
  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailsSheet(
        id: id,
        entityTable: type == 'income' ? 'incomes' : 'expenses',
      ),
    );
  }
}

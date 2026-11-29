import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/theme/page_routes.dart';
import '../providers/dashboard_provider.dart';
import '../screens/transactions_screen.dart';
import 'transaction_details_sheet.dart';

class RecentTransactions extends ConsumerWidget {
  const RecentTransactions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final dashboardAsync = ref.watch(dashboardNotifierProvider);

    return Container(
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
          // Header — fade-in on load
          Padding(
            padding: const EdgeInsets.all(AppTheme.cardPadding),
            child: Row(
              children: [
                Container(
                  width: AppTheme.touchTargetMin,
                  height: AppTheme.touchTargetMin,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Icon(
                    Icons.receipt_long,
                    size: 22,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppTheme.spaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextAnimator(
                        'Recent Transactions',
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
                        'Latest activity',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    NavigatorExtension.pushSlideRight(
                      context,
                      const TransactionsScreen(),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('See all'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            )
                .animate()
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 400),
                    curve: Curves.easeOutCubic)
                .slideX(
                    begin: -0.3,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 400),
                    curve: Curves.easeOutCubic),
          ),

          // Transaction list
          dashboardAsync.when(
            data: (data) {
              if (data.recentTransactions.isEmpty) {
                return _buildEmptyState(theme, context);
              }

              return Column(
                children: [
                  ...data.recentTransactions
                      .take(5)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                    final index = entry.key;
                    final transaction = entry.value;
                    return _TransactionListItem(
                      transaction: transaction,
                      index: index,
                    );
                  }),
                  const SizedBox(height: AppTheme.spaceSm),
                ],
              );
            },
            loading: () => Padding(
              padding: const EdgeInsets.all(AppTheme.spaceXxl),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
            error: (_, __) => Padding(
              padding: const EdgeInsets.all(AppTheme.spaceXxl),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: AppTheme.spaceMd),
                    Text(
                      'Failed to load transactions',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceXxl),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              'No transactions yet',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spaceSm),
            TextButton.icon(
              onPressed: () {
                NavigatorExtension.pushSlideRight(
                  context,
                  const TransactionsScreen(),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add your first transaction'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionListItem extends ConsumerWidget {
  final UnifiedTransaction transaction;
  final int index;

  const _TransactionListItem({
    required this.transaction,
    required this.index,
  });

  /// Open the full detail sheet for this row (tap or swipe "Edit").
  void _openDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailsSheet(
        id: transaction.id,
        entityTable: transaction.entityTable,
      ),
    );
  }

  Future<void> _deleteTransaction(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text(
            'Are you sure you want to delete "${transaction.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final db = DriftService.instance;

        // Delete from the appropriate table based on entityTable
        if (transaction.entityTable == 'incomes') {
          await (db.delete(db.incomes)
                ..where((tbl) => tbl.id.equals(transaction.id)))
              .go();
        } else if (transaction.entityTable == 'expenses') {
          // Remove child splits with the parent expense.
          await (db.delete(db.transactionSplits)
                ..where((t) => t.parentKind
                    .equals(SplitAllocationService.expenseParentKind))
                ..where((t) => t.parentId.equals(transaction.id)))
              .go();
          await (db.delete(db.expenses)
                ..where((tbl) => tbl.id.equals(transaction.id)))
              .go();
        }

        // Refresh dashboard to update recent transactions
        await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Transaction deleted'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting transaction: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final isCredit = transaction.type == 'income';
    final color =
        isCredit ? theme.colorScheme.primary : theme.colorScheme.error;

    // Staggered entrance animation per item
    final staggerDelay = Duration(milliseconds: 60 * index);

    return Slidable(
      endActionPane: ActionPane(
        motion: const StretchMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _openDetails(context),
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.primary,
            icon: Icons.edit,
            label: 'Edit',
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          SlidableAction(
            onPressed: (_) => _deleteTransaction(context, ref),
            backgroundColor: theme.colorScheme.errorContainer,
            foregroundColor: theme.colorScheme.error,
            icon: Icons.delete,
            label: 'Delete',
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _openDetails(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Container(
          margin: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd, vertical: AppTheme.spaceSm),
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.cardPadding, vertical: AppTheme.spaceMd),
          decoration: BoxDecoration(
            color: color.withOpacity(0.05),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: color.withOpacity(0.15),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Icon(
                  _getIconForTransaction(transaction),
                  color: color,
                  size: 24,
                ),
              ),

              const SizedBox(width: AppTheme.spaceMd),

              // Details — Expanded prevents right overflow
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main line: description + type badge
                    Row(
                      children: [
                        // Description text (flexible — truncates on overflow)
                        Flexible(
                          child: Text(
                            transaction.description,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spaceSm),
                        // Income / Expense badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusXs),
                          ),
                          child: Text(
                            isCredit ? 'INCOME' : 'EXPENSE',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Subtitle line: date + category
                    Row(
                      children: [
                        // Date icon + formatted date
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppDateUtils.formatDisplay(transaction.date),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),

                        if (transaction.category != null) ...[
                          const SizedBox(width: AppTheme.spaceSm),
                          // Category chip
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.12),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusXs),
                                border: Border.all(
                                  color: color.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                transaction.category!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: color,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppTheme.spaceMd),

              // Amount — wrapped in Flexible to prevent overflow
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(
                      color: color.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${isCredit ? '+' : '-'}${CurrencyFormatter.formatWithCode(transaction.amount, currencyCode: transaction.currencyCode)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate(delay: reduceMotion ? Duration.zero : staggerDelay)
        .fadeIn(
            duration: Duration(milliseconds: reduceMotion ? 0 : 400),
            curve: Curves.easeOutCubic)
        .slideX(
            begin: -0.2,
            end: 0,
            duration: Duration(milliseconds: reduceMotion ? 0 : 400),
            curve: Curves.easeOutCubic);
  }

  IconData _getIconForTransaction(UnifiedTransaction transaction) {
    // Income icons
    if (transaction.type == 'income') {
      return Icons.arrow_downward;
    }

    // Expense icons based on category
    if (transaction.category != null) {
      switch (transaction.category?.toLowerCase()) {
        case 'food':
          return Icons.restaurant;
        case 'transport':
          return Icons.directions_car;
        case 'family':
          return Icons.home;
        case 'healthcare':
          return Icons.medical_services;
        case 'entertainment':
          return Icons.movie;
        case 'shopping':
          return Icons.shopping_cart;
        case 'education':
          return Icons.school;
        case 'utilities':
          return Icons.lightbulb;
        case 'business':
          return Icons.business;
        case 'investment':
          return Icons.trending_up;
        case 'charity':
          return Icons.volunteer_activism;
        case 'taxes':
          return Icons.receipt;
        case 'insurance':
          return Icons.security;
        case 'debt':
          return Icons.account_balance;
        default:
          return Icons.arrow_upward;
      }
    }

    return Icons.arrow_upward;
  }
}

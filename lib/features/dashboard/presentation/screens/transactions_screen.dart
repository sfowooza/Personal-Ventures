import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../services/database/drift_service.dart';
import '../widgets/transaction_item.dart';
import '../widgets/period_selector.dart';
import '../providers/period_filter_provider.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/theme/app_theme.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  TransactionTypeFilter _filter = TransactionTypeFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final periodState = ref.watch(periodFilterNotifierProvider);
    final entityId = ref.watch(entityContextProvider);
    final businessName = ref.watch(currentBusinessProvider).value?.name;
    final entityLabel =
        entityId == null ? 'Personal' : (businessName ?? 'Business #$entityId');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Transactions'),
            Text(
              entityLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          // Type filter button (income / expense / all)
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showTypeFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Period selector — Day / Week / Month / Year with prev/next
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.spaceSm,
            ),
            child: PeriodSelector(),
          ),
          // Summary Header
          _buildSummaryHeader(theme, periodState.label),

          // Transactions List
          Expanded(
            child: _TransactionsList(
              dateRange: periodState.dateRange,
              filter: _filter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(ThemeData theme, String periodLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.spaceLg,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: _SummaryItem(
              label: 'Period',
              value: periodLabel,
              icon: Icons.calendar_month,
              color: theme.colorScheme.primary,
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Income',
              value: 'UGX ...',
              icon: Icons.arrow_downward,
              color: const Color(0xFF4CAF50),
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Expenses',
              value: 'UGX ...',
              icon: Icons.arrow_upward,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  void _showTypeFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => _TypeFilterDialog(
        initialFilter: _filter,
        onApply: (filter) {
          setState(() {
            _filter = filter;
          });
        },
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          value,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TransactionsList extends ConsumerWidget {
  final AppDateTimeRange dateRange;
  final TransactionTypeFilter filter;

  const _TransactionsList({
    required this.dateRange,
    required this.filter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = DriftService.instance;

    // Date range from the period filter (day/week/month/year)
    final startDate = dateRange.start;
    final endDate = dateRange.end;

    // Query for incomes
    final entityId = ref.watch(entityContextProvider);
    final incomeQuery = db.select(db.incomes)
      ..where((tbl) => tbl.dateEarned
          .isBiggerThanValue(startDate.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateEarned
          .isSmallerThanValue(endDate.add(const Duration(days: 1))))
      ..orderBy([(tbl) => drift.OrderingTerm.desc(tbl.dateEarned)]);
    if (entityId == null) {
      incomeQuery.where((tbl) => tbl.entityId.isNull());
    } else {
      incomeQuery.where((tbl) => tbl.entityId.equals(entityId));
    }

    // Query for expenses
    final expenseQuery = db.select(db.expenses)
      ..where((tbl) => tbl.dateSpent
          .isBiggerThanValue(startDate.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateSpent
          .isSmallerThanValue(endDate.add(const Duration(days: 1))))
      ..orderBy([(tbl) => drift.OrderingTerm.desc(tbl.dateSpent)]);
    if (entityId == null) {
      expenseQuery.where((tbl) => tbl.entityId.isNull());
    } else {
      expenseQuery.where((tbl) => tbl.entityId.equals(entityId));
    }

    return FutureBuilder(
      future: Future.wait([incomeQuery.get(), expenseQuery.get()]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final incomes = snapshot.data![0] as List<IncomeData>;
        final expenses = snapshot.data![1] as List<ExpenseData>;

        // Combine and sort by date
        final allTransactions = <_TransactionItem>[];

        for (final income in incomes) {
          if (filter == TransactionTypeFilter.all ||
              filter == TransactionTypeFilter.income) {
            allTransactions.add(_TransactionItem(
              id: income.id,
              type: _TransactionType.income,
              date: income.dateEarned,
              amount: income.amount,
              baseAmount: income.baseAmount ?? income.amount,
              currencyCode: income.currencyCode ?? 'UGX',
              description: income.description,
              category: income.type,
              isIncoming: true,
            ));
          }
        }

        for (final expense in expenses) {
          if (filter == TransactionTypeFilter.all ||
              filter == TransactionTypeFilter.expense) {
            allTransactions.add(_TransactionItem(
              id: expense.id,
              type: _TransactionType.expense,
              date: expense.dateSpent,
              amount: expense.amount,
              baseAmount: expense.baseAmount ?? expense.amount,
              currencyCode: expense.currencyCode ?? 'UGX',
              description: expense.description,
              category: expense.category,
              isIncoming: false,
            ));
          }
        }

        // Sort by date descending
        allTransactions.sort((a, b) => b.date.compareTo(a.date));

        // Group by date
        final grouped = <String, List<_TransactionItem>>{};
        for (final transaction in allTransactions) {
          final dateKey = DateFormat('yyyy-MM-dd').format(transaction.date);
          if (!grouped.containsKey(dateKey)) {
            grouped[dateKey] = [];
          }
          grouped[dateKey]!.add(transaction);
        }

        if (allTransactions.isEmpty) {
          final accent = Theme.of(context).colorScheme.primary;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(Icons.receipt_long, size: 34, color: accent),
                  ),
                  const SizedBox(height: AppTheme.spaceXl),
                  Text(
                    'No transactions found',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                  Text(
                    'Try changing the filter or add a new transaction',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          itemCount: grouped.keys.length,
          itemBuilder: (context, index) {
            final dateKey = grouped.keys.elementAt(index);
            final dayTransactions = grouped[dateKey]!;
            final date = DateTime.parse(dateKey);
            // Daily net is a UGX total, not a mix of original currencies.
            final dayTotal = dayTransactions.fold<double>(
              0,
              (sum, t) => sum + (t.isIncoming ? t.baseAmount : -t.baseAmount),
            );

            return _DateGroup(
              date: date,
              transactions: dayTransactions,
              dayTotal: dayTotal,
            );
          },
        );
      },
    );
  }
}

class _DateGroup extends StatelessWidget {
  final DateTime date;
  final List<_TransactionItem> transactions;
  final double dayTotal;

  const _DateGroup({
    required this.date,
    required this.transactions,
    required this.dayTotal,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isToday =
        date.day == now.day && date.month == now.month && date.year == now.year;
    final isYesterday = date.day == now.day - 1 &&
        date.month == now.month &&
        date.year == now.year;

    String dateLabel;
    if (isToday) {
      dateLabel = 'Today';
    } else if (isYesterday) {
      dateLabel = 'Yesterday';
    } else {
      dateLabel = DateFormat('MMMM d, yyyy').format(date);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date Header
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Net: ${_formatCurrency(dayTotal)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: dayTotal >= 0 ? const Color(0xFF4CAF50) : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        // Transactions for this date
        ...transactions.map((t) => TransactionItem(
              id: t.id,
              type: t.type == _TransactionType.income ? 'income' : 'expense',
              date: t.date,
              amount: t.amount,
              currencyCode: t.currencyCode,
              description: t.description,
              category: t.category,
              isIncoming: t.isIncoming,
            )),
        const SizedBox(height: AppTheme.spaceLg),
      ],
    );
  }

  String _formatCurrency(double amount) {
    return 'UGX ${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )}';
  }
}

class _TransactionItem {
  final int id;
  final _TransactionType type;
  final DateTime date;

  /// Original amount and its currency, shown on the row.
  final double amount;
  final String currencyCode;

  /// UGX equivalent, used only for the daily net total.
  final double baseAmount;

  final String description;
  final String category;
  final bool isIncoming;

  _TransactionItem({
    required this.id,
    required this.type,
    required this.date,
    required this.amount,
    required this.currencyCode,
    required this.baseAmount,
    required this.description,
    required this.category,
    required this.isIncoming,
  });
}

enum _TransactionType { income, expense }

enum TransactionTypeFilter { all, income, expense }

/// Simplified type-only filter dialog. The period (day/week/month/year)
/// is now controlled by the [PeriodSelector] widget, so this dialog only
/// handles the income/expense/all type filter.
class _TypeFilterDialog extends StatefulWidget {
  final TransactionTypeFilter initialFilter;
  final Function(TransactionTypeFilter filter) onApply;

  const _TypeFilterDialog({
    required this.initialFilter,
    required this.onApply,
  });

  @override
  State<_TypeFilterDialog> createState() => _TypeFilterDialogState();
}

class _TypeFilterDialogState extends State<_TypeFilterDialog> {
  late TransactionTypeFilter _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Filter by Type'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Type', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _selectedFilter == TransactionTypeFilter.all,
                onSelected: (selected) {
                  setState(() => _selectedFilter = TransactionTypeFilter.all);
                },
                selectedColor: theme.colorScheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              ChoiceChip(
                label: const Text('Income'),
                selected: _selectedFilter == TransactionTypeFilter.income,
                onSelected: (selected) {
                  setState(
                      () => _selectedFilter = TransactionTypeFilter.income);
                },
                selectedColor: const Color(0xFF4CAF50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              ChoiceChip(
                label: const Text('Expenses'),
                selected: _selectedFilter == TransactionTypeFilter.expense,
                onSelected: (selected) {
                  setState(
                      () => _selectedFilter = TransactionTypeFilter.expense);
                },
                selectedColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onApply(_selectedFilter);
            Navigator.pop(context);
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

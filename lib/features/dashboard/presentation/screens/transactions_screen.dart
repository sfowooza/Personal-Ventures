import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';
import '../widgets/transaction_item.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  TransactionTypeFilter _filter = TransactionTypeFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        elevation: 0,
        actions: [
          // Month/Year Filter Button
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Header
          _buildSummaryHeader(theme),

          // Transactions List
          Expanded(
            child: _TransactionsList(
              selectedMonth: _selectedMonth,
              selectedYear: _selectedYear,
              filter: _filter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryItem(
            label: 'Period',
            value: _formatPeriod(),
            icon: Icons.calendar_month,
            color: theme.colorScheme.primary,
          ),
          _SummaryItem(
            label: 'Income',
            value: 'UGX ...',
            icon: Icons.arrow_downward,
            color: const Color(0xFF4CAF50),
          ),
          _SummaryItem(
            label: 'Expenses',
            value: 'UGX ...',
            icon: Icons.arrow_upward,
            color: Colors.red,
          ),
        ],
      ),
    );
  }

  String _formatPeriod() {
    return DateFormat.MMMM('en_US').format(DateTime(_selectedYear, _selectedMonth));
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => _FilterDialog(
        initialMonth: _selectedMonth,
        initialYear: _selectedYear,
        initialFilter: _filter,
        onApply: (month, year, filter) {
          setState(() {
            _selectedMonth = month;
            _selectedYear = year;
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
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}

class _TransactionsList extends ConsumerWidget {
  final int selectedMonth;
  final int selectedYear;
  final TransactionTypeFilter filter;

  const _TransactionsList({
    required this.selectedMonth,
    required this.selectedYear,
    required this.filter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = DriftService.instance;

    // Calculate date range for selected month
    final startDate = DateTime(selectedYear, selectedMonth, 1);
    final endDate = selectedMonth < 12
        ? DateTime(selectedYear, selectedMonth + 1, 1)
        : DateTime(selectedYear + 1, 1, 1);

    // Query for incomes
    final incomeQuery = db.select(db.incomes)
      ..where((tbl) => tbl.dateEarned.isBiggerThanValue(startDate.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateEarned.isSmallerThanValue(endDate))
      ..orderBy([(tbl) => drift.OrderingTerm.desc(tbl.dateEarned)]);

    // Query for expenses
    final expenseQuery = db.select(db.expenses)
      ..where((tbl) => tbl.dateSpent.isBiggerThanValue(startDate.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateSpent.isSmallerThanValue(endDate))
      ..orderBy([(tbl) => drift.OrderingTerm.desc(tbl.dateSpent)]);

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
          if (filter == TransactionTypeFilter.all || filter == TransactionTypeFilter.income) {
            allTransactions.add(_TransactionItem(
              id: income.id,
              type: _TransactionType.income,
              date: income.dateEarned,
              amount: income.amount,
              description: income.description,
              category: income.type,
              isIncoming: true,
            ));
          }
        }

        for (final expense in expenses) {
          if (filter == TransactionTypeFilter.all || filter == TransactionTypeFilter.expense) {
            allTransactions.add(_TransactionItem(
              id: expense.id,
              type: _TransactionType.expense,
              date: expense.dateSpent,
              amount: expense.amount,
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
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.receipt_long,
                  size: 64,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'No transactions found',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Try changing the filter or add a new transaction',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: grouped.keys.length,
          itemBuilder: (context, index) {
            final dateKey = grouped.keys.elementAt(index);
            final dayTransactions = grouped[dateKey]!;
            final date = DateTime.parse(dateKey);
            final dayTotal = dayTransactions.fold<double>(
              0,
              (sum, t) => sum + (t.isIncoming ? t.amount : -t.amount),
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
    final isToday = date.day == now.day &&
        date.month == now.month &&
        date.year == now.year;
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
          padding: const EdgeInsets.symmetric(vertical: 8),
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
              description: t.description,
              category: t.category,
              isIncoming: t.isIncoming,
            )),
        const SizedBox(height: 16),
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
  final double amount;
  final String description;
  final String category;
  final bool isIncoming;

  _TransactionItem({
    required this.id,
    required this.type,
    required this.date,
    required this.amount,
    required this.description,
    required this.category,
    required this.isIncoming,
  });
}

enum _TransactionType { income, expense }

enum TransactionTypeFilter { all, income, expense }

class _FilterDialog extends StatefulWidget {
  final int initialMonth;
  final int initialYear;
  final TransactionTypeFilter initialFilter;
  final Function(int month, int year, TransactionTypeFilter filter) onApply;

  const _FilterDialog({
    required this.initialMonth,
    required this.initialYear,
    required this.initialFilter,
    required this.onApply,
  });

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late int _selectedMonth;
  late int _selectedYear;
  late TransactionTypeFilter _selectedFilter;

  final List<int> _years = List.generate(10, (i) => DateTime.now().year - i);

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.initialMonth;
    _selectedYear = widget.initialYear;
    _selectedFilter = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Filter Transactions'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month Selector
          Text(
            'Month',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(12, (index) {
              final month = index + 1;
              final isSelected = _selectedMonth == month;
              return ChoiceChip(
                label: Text(DateFormat.MMM('en_US').format(DateTime(2024, month))),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() => _selectedMonth = month);
                },
                selectedColor: theme.colorScheme.primary,
              );
            }),
          ),
          const SizedBox(height: 16),

          // Year Selector
          Text(
            'Year',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _years.map((year) {
              final isSelected = _selectedYear == year;
              return ChoiceChip(
                label: Text(year.toString()),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() => _selectedYear = year);
                },
                selectedColor: theme.colorScheme.primary,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Type Filter
          Text(
            'Type',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _selectedFilter == TransactionTypeFilter.all,
                onSelected: (selected) {
                  setState(() => _selectedFilter = TransactionTypeFilter.all);
                },
                selectedColor: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Income'),
                selected: _selectedFilter == TransactionTypeFilter.income,
                onSelected: (selected) {
                  setState(() => _selectedFilter = TransactionTypeFilter.income);
                },
                selectedColor: const Color(0xFF4CAF50),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Expenses'),
                selected: _selectedFilter == TransactionTypeFilter.expense,
                onSelected: (selected) {
                  setState(() => _selectedFilter = TransactionTypeFilter.expense);
                },
                selectedColor: Colors.red,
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
            widget.onApply(_selectedMonth, _selectedYear, _selectedFilter);
            Navigator.pop(context);
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

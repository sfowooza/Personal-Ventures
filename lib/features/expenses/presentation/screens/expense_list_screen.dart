import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/widgets/add_expense_sheet.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/animations/animation_utils.dart';

enum ExpenseSortOption { dateDesc, dateAsc, amountDesc, amountAsc, category }

class ExpenseListScreen extends ConsumerStatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  ConsumerState<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends ConsumerState<ExpenseListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  ExpenseSortOption _sortOption = ExpenseSortOption.dateDesc;
  ExpenseCategory? _filterCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;
    final entityId = ref.watch(entityContextProvider);
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () => _showSortDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search expenses...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceLg,
                  vertical: AppTheme.spaceMd,
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
              ),
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
            ),
          ),

          // Summary Card
          StreamBuilder(
            stream: (db.select(db.expenses)
                  ..where((tbl) => entityId == null
                      ? tbl.entityId.isNull()
                      : tbl.entityId.equals(entityId!)))
                .watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final allExpenses = snapshot.data!;
              final filteredExpenses = _filterAndSortExpenses(allExpenses);
              final totalExpense = filteredExpenses.fold<double>(
                0,
                (sum, e) => sum + (e.baseAmount ?? e.amount),
              );
              final count = filteredExpenses.length;

              final card = Container(
                margin: const EdgeInsets.all(AppTheme.screenPadding),
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: AppColors.expenseColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _SummaryItem(
                        label: 'Total Expenses',
                        value: CurrencyFormatter.format(totalExpense),
                        icon: Icons.arrow_upward,
                      ),
                    ),
                    Expanded(
                      child: _SummaryItem(
                        label: 'Entries',
                        value: count.toString(),
                        icon: Icons.receipt_long,
                      ),
                    ),
                  ],
                ),
              );
              if (reduceMotion) return card;
              return card
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
            },
          ),

          // Expense List
          Expanded(
            child: StreamBuilder(
              stream: (db.select(db.expenses)
                    ..where((tbl) => entityId == null
                        ? tbl.entityId.isNull()
                        : tbl.entityId.equals(entityId!)))
                  .watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allExpenses = snapshot.data!;
                final expenses = _filterAndSortExpenses(allExpenses);

                if (expenses.isEmpty) {
                  final accent = AppColors.expenseColor;
                  final tile = Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(Icons.money_off, size: 34, color: accent),
                  );
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (reduceMotion)
                            tile
                          else
                            tile
                                .animate()
                                .fadeIn(duration: 500.ms)
                                .scale(begin: const Offset(0.9, 0.9)),
                          const SizedBox(height: AppTheme.spaceXl),
                          Text(
                            'No expenses recorded',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTheme.spaceSm),
                          Text(
                            'Tap + to add an expense',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: expenses.length,
                  itemBuilder: (context, index) {
                    final expense = expenses[index];
                    final card = _ExpenseCard(expense: expense);
                    if (reduceMotion) return card;
                    return card
                        .animate(delay: (index * 80).ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideX(
                            begin: -0.2,
                            end: 0,
                            duration: 300.ms,
                            curve: Curves.easeOutCubic);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: () {
        final fab = FloatingActionButton.extended(
          onPressed: () => _showAddExpenseSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Expense'),
          backgroundColor: AppColors.expenseColor,
          foregroundColor: Colors.white,
          elevation: AppTheme.elevationLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        );
        if (reduceMotion) return fab;
        return fab
            .animate()
            .fadeIn(delay: 300.ms, duration: AppTheme.normalAnimation)
            .scale(
              begin: const Offset(0.5, 0.5),
              end: const Offset(1.0, 1.0),
              curve: AppTheme.easeOutCurve,
              duration: AppTheme.normalAnimation,
            );
      }(),
    );
  }

  List<ExpenseData> _filterAndSortExpenses(List<ExpenseData> expenses) {
    var filtered = expenses;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((e) {
        return e.description.toLowerCase().contains(_searchQuery) ||
            e.category.toLowerCase().contains(_searchQuery) ||
            (e.vendor ?? '').toLowerCase().contains(_searchQuery) ||
            (e.notes ?? '').toLowerCase().contains(_searchQuery);
      }).toList();
    }

    if (_filterCategory != null) {
      filtered =
          filtered.where((e) => e.category == _filterCategory!.name).toList();
    }

    switch (_sortOption) {
      case ExpenseSortOption.dateDesc:
        filtered.sort((a, b) => b.dateSpent.compareTo(a.dateSpent));
        break;
      case ExpenseSortOption.dateAsc:
        filtered.sort((a, b) => a.dateSpent.compareTo(b.dateSpent));
        break;
      case ExpenseSortOption.amountDesc:
        filtered.sort((a, b) =>
            (b.baseAmount ?? b.amount).compareTo(a.baseAmount ?? a.amount));
        break;
      case ExpenseSortOption.amountAsc:
        filtered.sort((a, b) =>
            (a.baseAmount ?? a.amount).compareTo(b.baseAmount ?? b.amount));
        break;
      case ExpenseSortOption.category:
        filtered.sort((a, b) => a.category.compareTo(b.category));
        break;
    }

    return filtered;
  }

  void _showSortDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sort By'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SortTile(
              label: 'Date (Newest First)',
              selected: _sortOption == ExpenseSortOption.dateDesc,
              onTap: () {
                setState(() => _sortOption = ExpenseSortOption.dateDesc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Date (Oldest First)',
              selected: _sortOption == ExpenseSortOption.dateAsc,
              onTap: () {
                setState(() => _sortOption = ExpenseSortOption.dateAsc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Amount (Highest)',
              selected: _sortOption == ExpenseSortOption.amountDesc,
              onTap: () {
                setState(() => _sortOption = ExpenseSortOption.amountDesc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Amount (Lowest)',
              selected: _sortOption == ExpenseSortOption.amountAsc,
              onTap: () {
                setState(() => _sortOption = ExpenseSortOption.amountAsc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Category',
              selected: _sortOption == ExpenseSortOption.category,
              onTap: () {
                setState(() => _sortOption = ExpenseSortOption.category);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.filter_alt_off),
                title: const Text('All Categories'),
                trailing: _filterCategory == null
                    ? const Icon(Icons.check, color: AppColors.incomeColor)
                    : null,
                onTap: () {
                  setState(() => _filterCategory = null);
                  Navigator.pop(context);
                },
              ),
              ...ExpenseCategory.values.map((category) {
                return ListTile(
                  leading: const Icon(Icons.category),
                  title: Text(category.displayName),
                  trailing: _filterCategory == category
                      ? const Icon(Icons.check, color: AppColors.incomeColor)
                      : null,
                  onTap: () {
                    setState(() => _filterCategory = category);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddExpenseSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddExpenseSheet(),
    );
  }

  void _showEditExpenseSheet(BuildContext context, ExpenseData expense) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddExpenseSheet(expenseToEdit: expense),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: AppTheme.spaceXs / 2),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class _SortTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: selected
          ? const Icon(Icons.check, color: AppColors.incomeColor)
          : null,
      onTap: onTap,
    );
  }
}

class _ExpenseCard extends ConsumerWidget {
  final ExpenseData expense;

  const _ExpenseCard({required this.expense});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Slidable(
      key: Key(expense.id.toString()),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _showEditExpense(context),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
            icon: Icons.edit,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => _deleteExpense(context, ref),
            backgroundColor: AppColors.expenseColor,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Delete',
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withOpacity(0.5),
          ),
        ),
        child: InkWell(
          onTap: () => _showEditExpense(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.expenseColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(
                        _getCategoryIcon(expense.category),
                        color: AppColors.expenseColor,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            expense.description,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (expense.vendor != null &&
                              expense.vendor!.isNotEmpty)
                            Text(
                              expense.vendor!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(expense.amount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.expenseColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spaceMd),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        _getCategoryDisplayName(expense.category),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    if (expense.isPlanned) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.1),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Text(
                          'Planned',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('MMM d, yyyy').format(expense.dateSpent),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'food':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'utilities':
        return Icons.power;
      case 'healthcare':
        return Icons.medical_services;
      case 'education':
        return Icons.school;
      case 'entertainment':
        return Icons.movie;
      case 'shopping':
        return Icons.shopping_bag;
      case 'business':
        return Icons.business;
      case 'family':
        return Icons.family_restroom;
      case 'personal':
        return Icons.person;
      case 'investment':
        return Icons.trending_up;
      case 'charity':
        return Icons.volunteer_activism;
      case 'taxes':
        return Icons.receipt_long;
      case 'insurance':
        return Icons.security;
      case 'debt':
        return Icons.money_off;
      default:
        return Icons.category;
    }
  }

  String _getCategoryDisplayName(String category) {
    try {
      final cat = ExpenseCategory.values.firstWhere(
        (c) => c.name == category,
        orElse: () => ExpenseCategory.other,
      );
      return cat.displayName;
    } catch (e) {
      return category;
    }
  }

  void _showEditExpense(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddExpenseSheet(expenseToEdit: expense),
    );
  }

  void _deleteExpense(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content:
            Text('Are you sure you want to delete "${expense.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expenseColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = DriftService.instance;
      // Remove child splits with the parent expense.
      await (db.delete(db.transactionSplits)
            ..where((t) =>
                t.parentKind.equals(SplitAllocationService.expenseParentKind) &
                t.parentId.equals(expense.id)))
          .go();
      await (db.delete(db.expenses)..where((tbl) => tbl.id.equals(expense.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense deleted successfully')),
        );
      }
    }
  }
}

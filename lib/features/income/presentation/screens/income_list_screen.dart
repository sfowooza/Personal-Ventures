import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/widgets/add_income_sheet.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/animations/animation_utils.dart';

enum IncomeSortOption { dateDesc, dateAsc, amountDesc, amountAsc, type }

class IncomeListScreen extends ConsumerStatefulWidget {
  const IncomeListScreen({super.key});

  @override
  ConsumerState<IncomeListScreen> createState() => _IncomeListScreenState();
}

class _IncomeListScreenState extends ConsumerState<IncomeListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  IncomeSortOption _sortOption = IncomeSortOption.dateDesc;
  IncomeType? _filterType;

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
        title: const Text('Income'),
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
                hintText: 'Search income...',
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
            stream: (db.select(db.incomes)
                  ..where((tbl) => entityId == null
                      ? tbl.entityId.isNull()
                      : tbl.entityId.equals(entityId!)))
                .watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final allIncomes = snapshot.data!;
              final filteredIncomes = _filterAndSortIncomes(allIncomes);
              final totalIncome = filteredIncomes.fold<double>(
                0,
                (sum, i) => sum + (i.baseAmount ?? i.amount),
              );
              final count = filteredIncomes.length;

              final card = Container(
                margin: const EdgeInsets.all(AppTheme.screenPadding),
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: AppColors.incomeColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _SummaryItem(
                        label: 'Total Income',
                        value: CurrencyFormatter.format(totalIncome),
                        icon: Icons.arrow_downward,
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

          // Income List
          Expanded(
            child: StreamBuilder(
              stream: (db.select(db.incomes)
                    ..where((tbl) => entityId == null
                        ? tbl.entityId.isNull()
                        : tbl.entityId.equals(entityId!)))
                  .watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allIncomes = snapshot.data!;
                final incomes = _filterAndSortIncomes(allIncomes);

                if (incomes.isEmpty) {
                  final accent = AppColors.incomeColor;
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
                            'No income recorded',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTheme.spaceSm),
                          Text(
                            'Tap + to add income',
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
                  itemCount: incomes.length,
                  itemBuilder: (context, index) {
                    final income = incomes[index];
                    final card = _IncomeCard(income: income);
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
          onPressed: () => _showAddIncomeSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Income'),
          backgroundColor: AppColors.incomeColor,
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

  List<IncomeData> _filterAndSortIncomes(List<IncomeData> incomes) {
    var filtered = incomes;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((i) {
        return i.description.toLowerCase().contains(_searchQuery) ||
            i.type.toLowerCase().contains(_searchQuery) ||
            (i.incomeStreamName ?? '').toLowerCase().contains(_searchQuery) ||
            (i.notes ?? '').toLowerCase().contains(_searchQuery);
      }).toList();
    }

    if (_filterType != null) {
      filtered = filtered.where((i) => i.type == _filterType!.name).toList();
    }

    switch (_sortOption) {
      case IncomeSortOption.dateDesc:
        filtered.sort((a, b) => b.dateEarned.compareTo(a.dateEarned));
        break;
      case IncomeSortOption.dateAsc:
        filtered.sort((a, b) => a.dateEarned.compareTo(b.dateEarned));
        break;
      case IncomeSortOption.amountDesc:
        filtered.sort((a, b) =>
            (b.baseAmount ?? b.amount).compareTo(a.baseAmount ?? a.amount));
        break;
      case IncomeSortOption.amountAsc:
        filtered.sort((a, b) =>
            (a.baseAmount ?? a.amount).compareTo(b.baseAmount ?? b.amount));
        break;
      case IncomeSortOption.type:
        filtered.sort((a, b) => a.type.compareTo(b.type));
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
              selected: _sortOption == IncomeSortOption.dateDesc,
              onTap: () {
                setState(() => _sortOption = IncomeSortOption.dateDesc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Date (Oldest First)',
              selected: _sortOption == IncomeSortOption.dateAsc,
              onTap: () {
                setState(() => _sortOption = IncomeSortOption.dateAsc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Amount (Highest)',
              selected: _sortOption == IncomeSortOption.amountDesc,
              onTap: () {
                setState(() => _sortOption = IncomeSortOption.amountDesc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Amount (Lowest)',
              selected: _sortOption == IncomeSortOption.amountAsc,
              onTap: () {
                setState(() => _sortOption = IncomeSortOption.amountAsc);
                Navigator.pop(context);
              },
            ),
            _SortTile(
              label: 'Type',
              selected: _sortOption == IncomeSortOption.type,
              onTap: () {
                setState(() => _sortOption = IncomeSortOption.type);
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
        title: const Text('Filter by Type'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.filter_alt_off),
                title: const Text('All Types'),
                trailing: _filterType == null
                    ? const Icon(Icons.check, color: AppColors.incomeColor)
                    : null,
                onTap: () {
                  setState(() => _filterType = null);
                  Navigator.pop(context);
                },
              ),
              ...IncomeType.values.map((type) {
                return ListTile(
                  leading: const Icon(Icons.category),
                  title: Text(_formatEnum(type.name)),
                  trailing: _filterType == type
                      ? const Icon(Icons.check, color: AppColors.incomeColor)
                      : null,
                  onTap: () {
                    setState(() => _filterType = type);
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

  void _showAddIncomeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddIncomeSheet(),
    );
  }

  void _showEditIncomeSheet(BuildContext context, IncomeData income) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddIncomeSheet(incomeToEdit: income),
    );
  }

  String _formatEnum(String enumName) {
    final buffer = StringBuffer();
    for (int i = 0; i < enumName.length; i++) {
      final char = enumName[i];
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

class _IncomeCard extends ConsumerWidget {
  final IncomeData income;

  const _IncomeCard({required this.income});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Slidable(
      key: Key(income.id.toString()),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _showEditIncome(context),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
            icon: Icons.edit,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => _deleteIncome(context, ref),
            backgroundColor: AppColors.primaryRed,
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
          onTap: () => _showEditIncome(context),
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
                        color: AppColors.incomeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Icon(
                        _getIncomeTypeIcon(income.type),
                        color: AppColors.incomeColor,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            income.description,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (income.incomeStreamName != null &&
                              income.incomeStreamName!.isNotEmpty)
                            Text(
                              income.incomeStreamName!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(income.amount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.incomeColor,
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
                        _formatEnum(income.type),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: income.status == 'received'
                            ? AppColors.statusSuccess.withOpacity(0.1)
                            : income.status == 'pending'
                                ? AppColors.statusWarning.withOpacity(0.1)
                                : AppColors.statusError.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        _formatEnum(income.status),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: income.status == 'received'
                              ? AppColors.statusSuccess
                              : income.status == 'pending'
                                  ? AppColors.statusWarning
                                  : AppColors.statusError,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('MMM d, yyyy').format(income.dateEarned),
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

  IconData _getIncomeTypeIcon(String type) {
    switch (type) {
      case 'salary':
        return Icons.work;
      case 'freelance':
        return Icons.computer;
      case 'business':
        return Icons.store;
      case 'investmentReturn':
        return Icons.trending_up;
      case 'rental':
        return Icons.home;
      case 'gift':
        return Icons.card_giftcard;
      default:
        return Icons.attach_money;
    }
  }

  String _formatEnum(String enumName) {
    final buffer = StringBuffer();
    for (int i = 0; i < enumName.length; i++) {
      final char = enumName[i];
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

  void _showEditIncome(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddIncomeSheet(incomeToEdit: income),
    );
  }

  void _deleteIncome(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Income'),
        content:
            Text('Are you sure you want to delete "${income.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = DriftService.instance;
      await (db.delete(db.incomes)..where((tbl) => tbl.id.equals(income.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Income deleted successfully')),
        );
      }
    }
  }
}

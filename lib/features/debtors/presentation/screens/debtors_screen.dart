import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../../core/state/state_refresh_service.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/add_debtor_sheet.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/constants/colors.dart';

class DebtorsScreen extends ConsumerStatefulWidget {
  const DebtorsScreen({super.key});

  @override
  ConsumerState<DebtorsScreen> createState() => _DebtorsScreenState();
}

class _DebtorsScreenState extends ConsumerState<DebtorsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;
    final entityId = ref.watch(entityContextProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Owed (Debtors)'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Card
          StreamBuilder(
            stream: (db.select(db.debtors)
                  ..where((tbl) => entityId == null
                      ? tbl.entityId.isNull()
                      : tbl.entityId.equals(entityId!)))
                .watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final debtors = snapshot.data!;
              final totalOwed = debtors.fold<double>(
                0,
                (sum, d) => sum + (d.amountOwed - d.amountRepaid),
              );
              final totalRepaid = debtors.fold<double>(
                0,
                (sum, d) => sum + d.amountRepaid,
              );
              final overdueCount = debtors.where((d) {
                if (d.repaymentDate == null) return false;
                return DateTime.now().isAfter(d.repaymentDate!) && (d.amountOwed - d.amountRepaid) > 0;
              }).length;

              return Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryPurple,
                      AppColors.primaryPurple.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SummaryItem(
                      label: 'Total Owed',
                      value: CurrencyFormatter.format(totalOwed),
                      icon: Icons.account_balance_wallet,
                    ),
                    _SummaryItem(
                      label: 'Repaid',
                      value: CurrencyFormatter.format(totalRepaid),
                      icon: Icons.check_circle,
                    ),
                    _SummaryItem(
                      label: 'Overdue',
                      value: overdueCount.toString(),
                      icon: Icons.warning,
                      color: AppColors.primaryOrange,
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve);
            },
          ),

          // Debtors List
          Expanded(
            child: StreamBuilder(
              stream: (db.select(db.debtors)
                  ..where((tbl) => entityId == null
                      ? tbl.entityId.isNull()
                      : tbl.entityId.equals(entityId!)))
                .watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final debtors = snapshot.data!;

                if (debtors.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.sentiment_satisfied,
                          size: 64,
                          color: theme.colorScheme.outlineVariant,
                        )
                            .animate()
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .scale(
                              begin: const Offset(0.8, 0.8),
                              end: const Offset(1.0, 1.0),
                              duration: AppTheme.slowAnimation,
                              curve: AppTheme.easeOutCurve,
                            ),
                        const SizedBox(height: 16),
                        Text(
                          'No one owes you',
                          style: theme.textTheme.titleMedium,
                        )
                            .animate(delay: 100.ms)
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              curve: AppTheme.easeOutCurve,
                            ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap + to add a debtor',
                          style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                        )
                            .animate(delay: 200.ms)
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .slideY(
                              begin: 0.2,
                              end: 0,
                              curve: AppTheme.easeOutCurve,
                            ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: debtors.length,
                  itemBuilder: (context, index) {
                    final debtor = debtors[index];
                    return _DebtorCard(debtor: debtor, index: index)
                        .animate(delay: (index * 80).ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
                        .slideX(
                            begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDebtorSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Debtor'),
        backgroundColor: AppColors.primaryPurple,
        foregroundColor: Colors.white,
      )
          .animate()
          .scale(
            begin: const Offset(0.0, 0.0),
            end: const Offset(1.0, 1.0),
            duration: AppTheme.normalAnimation,
            curve: AppTheme.easeOutCurve,
          )
          .fadeIn(duration: AppTheme.normalAnimation),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Debtors'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.list),
              title: const Text('All Debtors'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.warning, color: AppColors.primaryOrange),
              title: const Text('Overdue Only'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: AppColors.secondaryGreen),
              title: const Text('Fully Repaid'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDebtorSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddDebtorSheet(),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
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

class _DebtorCard extends ConsumerWidget {
  final DebtorData debtor;
  final int index;

  const _DebtorCard({required this.debtor, required this.index});

  Future<void> _deleteDebtor(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Debtor'),
        content: Text('Are you sure you want to delete "${debtor.name}"?'),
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
      await (db.delete(db.debtors)..where((tbl) => tbl.id.equals(debtor.id))).go();

      // Refresh dashboard to update totals
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Debtor deleted successfully'),
            backgroundColor: AppColors.primaryOrange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final remaining = debtor.amountOwed - debtor.amountRepaid;
    final progress = debtor.amountOwed > 0
        ? debtor.amountRepaid / debtor.amountOwed
        : 0.0;
    final isOverdue = debtor.repaymentDate != null &&
        DateTime.now().isAfter(debtor.repaymentDate!) &&
        remaining > 0;
    final isPaidOff = remaining <= 0;

    return Slidable(
      key: Key(debtor.id.toString()),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _editDebtor(context, debtor),
            backgroundColor: AppColors.primaryPurple,
            foregroundColor: Colors.white,
            icon: Icons.edit,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => _deleteDebtor(context, ref),
            backgroundColor: AppColors.primaryRed,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Delete',
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOverdue
                ? AppColors.primaryOrange
                : theme.colorScheme.outlineVariant.withOpacity(0.3),
            width: isOverdue ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => _showDebtorDetails(context, debtor),
          borderRadius: BorderRadius.circular(16),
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
                        color: isPaidOff
                            ? AppColors.secondaryGreen.withOpacity(0.1)
                            : isOverdue
                                ? AppColors.primaryOrange.withOpacity(0.1)
                                : AppColors.primaryPurple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isPaidOff ? Icons.check_circle : Icons.person,
                        color: isPaidOff
                            ? AppColors.secondaryGreen
                            : isOverdue
                                ? AppColors.primaryOrange
                                : AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            debtor.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (debtor.description != null && debtor.description!.isNotEmpty)
                            Text(
                              debtor.description!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          CurrencyFormatter.format(remaining),
                          style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.secondaryGreen,
                              ),
                        ),
                        Text(
                          'of ${CurrencyFormatter.format(debtor.amountOwed)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Progress Bar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(progress * 100).toInt()}% Repaid',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (debtor.repaymentDate != null)
                          Row(
                            children: [
                              Icon(
                                Icons.event,
                                size: 14,
                                color: isOverdue ? AppColors.primaryOrange : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                DateFormat('MMM d, yyyy').format(debtor.repaymentDate!),
                                style: theme.textTheme.bodySmall?.copyWith(
                                      color: isOverdue ? AppColors.primaryOrange : null,
                                      fontWeight: isOverdue ? FontWeight.bold : null,
                                    ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        valueColor: const AlwaysStoppedAnimation(AppColors.primaryPurple),
                        minHeight: 6,
                      ),
                    )
                        .animate(delay: (index * 80 + 200).ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .scaleX(
                          begin: 0.0,
                          end: 1.0,
                          duration: AppTheme.slowAnimation,
                          curve: AppTheme.easeOutCurve,
                          alignment: Alignment.centerLeft,
                        ),
                    if (debtor.collateral != null && debtor.collateral!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.inventory_2,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Collateral: ${debtor.collateral}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate(delay: (index * 80).ms)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
  }

  void _editDebtor(BuildContext context, DebtorData debtor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddDebtorSheet(debtor: debtor),
    );
  }

  void _showDebtorDetails(BuildContext context, DebtorData debtor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DebtorDetailsSheet(debtor: debtor),
    );
  }
}

class _DebtorDetailsSheet extends ConsumerStatefulWidget {
  final DebtorData debtor;

  const _DebtorDetailsSheet({required this.debtor});

  @override
  ConsumerState<_DebtorDetailsSheet> createState() => _DebtorDetailsSheetState();
}

class _DebtorDetailsSheetState extends ConsumerState<_DebtorDetailsSheet> {
  late final TextEditingController _repaymentController;

  @override
  void initState() {
    super.initState();
    _repaymentController = TextEditingController();
  }

  @override
  void dispose() {
    _repaymentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = widget.debtor.amountOwed - widget.debtor.amountRepaid;
    final progress = widget.debtor.amountOwed > 0
        ? widget.debtor.amountRepaid / widget.debtor.amountOwed
        : 0.0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primaryPurple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 32,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.debtor.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (widget.debtor.description != null)
                            Text(
                              widget.debtor.description!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Total Owed',
                        value: CurrencyFormatter.format(widget.debtor.amountOwed),
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Amount Repaid',
                        value: CurrencyFormatter.format(widget.debtor.amountRepaid),
                        valueColor: AppColors.secondaryGreen,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Remaining',
                        value: CurrencyFormatter.format(remaining),
                        valueColor: AppColors.secondaryGreen,
                        valueBold: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Repayment Progress', style: theme.textTheme.titleSmall),
                        Text('${(progress * 100).toInt()}%', style: theme.textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        valueColor: const AlwaysStoppedAnimation(AppColors.primaryPurple),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                if (widget.debtor.repaymentDate != null) ...[
                  _DetailTile(
                    icon: Icons.event,
                    label: 'Repayment Date',
                    value: DateFormat('MMMM d, yyyy').format(widget.debtor.repaymentDate!),
                    valueColor: DateTime.now().isAfter(widget.debtor.repaymentDate!) && remaining > 0
                        ? AppColors.primaryOrange
                        : null,
                  ),
                  const SizedBox(height: 8),
                ],

                if (widget.debtor.contactInfo != null) ...[
                  _DetailTile(
                    icon: Icons.phone,
                    label: 'Contact',
                    value: widget.debtor.contactInfo!,
                  ),
                  const SizedBox(height: 8),
                ],

                if (widget.debtor.collateral != null && widget.debtor.collateral!.isNotEmpty) ...[
                  _DetailTile(
                    icon: Icons.inventory_2,
                    label: 'Collateral',
                    value: widget.debtor.collateral!,
                  ),
                  const SizedBox(height: 8),
                ],

                if (widget.debtor.notes != null) ...[
                  _DetailTile(
                    icon: Icons.note,
                    label: 'Notes',
                    value: widget.debtor.notes!,
                  ),
                  const SizedBox(height: 8),
                ],

                const SizedBox(height: 24),

                Text(
                  'Record Repayment',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _repaymentController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Repayment Amount',
                          prefixText: 'UGX ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () => _recordRepayment(context),
                      child: const Text('Record'),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _quickRepayment(context, remaining),
                      child: const Text('Full Repayment'),
                    ),
                    OutlinedButton(
                      onPressed: () => _quickRepayment(context, remaining / 2),
                      child: const Text('Half Repayment'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _recordRepayment(BuildContext context) async {
    final amount = double.tryParse(_repaymentController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final db = DriftService.instance;
    final newRepaid = widget.debtor.amountRepaid + amount;

    await db.update(db.debtors).replace(
      DebtorData(
        id: widget.debtor.id,
        name: widget.debtor.name,
        amountOwed: widget.debtor.amountOwed,
        amountRepaid: newRepaid,
        lentDate: widget.debtor.lentDate,
        repaymentDate: widget.debtor.repaymentDate,
        contactInfo: widget.debtor.contactInfo,
        collateral: widget.debtor.collateral,
        description: widget.debtor.description,
        notes: widget.debtor.notes,
        documents: widget.debtor.documents,
        status: newRepaid >= widget.debtor.amountOwed ? 'paid' : 'active',
        createdAt: widget.debtor.createdAt,
        updatedAt: DateTime.now(),
      ),
    );

    final odoo = OdooService.instance;
    if (odoo.isAuthenticated) {
      await odoo.pushSingleDebtor(widget.debtor.id);
    }

    await ref.read(stateRefreshServiceProvider).refreshAll(ref);

    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Repayment of ${CurrencyFormatter.format(amount)} recorded')),
      );
    }
  }

  void _quickRepayment(BuildContext context, double amount) {
    _repaymentController.text = amount.toStringAsFixed(0);
    _recordRepayment(context);
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool valueBold;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: valueColor,
                fontWeight: valueBold ? FontWeight.bold : null,
              ),
        ),
      ],
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w500,
                ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

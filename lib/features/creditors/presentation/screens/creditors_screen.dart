import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
import '../widgets/add_creditor_sheet.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/state/state_refresh_service.dart';

class CreditorsScreen extends ConsumerStatefulWidget {
  const CreditorsScreen({super.key});

  @override
  ConsumerState<CreditorsScreen> createState() => _CreditorsScreenState();
}

class _CreditorsScreenState extends ConsumerState<CreditorsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;
    final entityId = ref.watch(entityContextProvider);
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debts Owed (Creditors)'),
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
            stream: (db.select(db.creditors)
                  ..where((tbl) => entityId == null
                      ? tbl.entityId.isNull()
                      : tbl.entityId.equals(entityId!)))
                .watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final creditors = snapshot.data!;
              final totalOwed = creditors.fold<double>(
                0,
                (sum, c) => sum + (c.amountOwed - c.amountPaid),
              );
              final totalPaid = creditors.fold<double>(
                0,
                (sum, c) => sum + c.amountPaid,
              );
              final overdueCount = creditors.where((c) {
                if (c.dueDate == null) return false;
                return DateTime.now().isAfter(c.dueDate!) &&
                    (c.amountOwed - c.amountPaid) > 0;
              }).length;

              final summary = Container(
                margin: const EdgeInsets.all(AppTheme.screenPadding),
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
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
                      label: 'Paid',
                      value: CurrencyFormatter.format(totalPaid),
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
              );
              if (reduceMotion) return summary;
              return summary
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve);
            },
          ),

          // Creditors List
          Expanded(
            child: StreamBuilder(
              stream: (db.select(db.creditors)
                    ..where((tbl) => entityId == null
                        ? tbl.entityId.isNull()
                        : tbl.entityId.equals(entityId!)))
                  .watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final creditors = snapshot.data!;

                if (creditors.isEmpty) {
                  final icon = Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(Icons.money_off,
                        size: 34, color: theme.colorScheme.primary),
                  );
                  final title = Text('No debts recorded',
                      style: AppTextStyles.headline(context),
                      textAlign: TextAlign.center);
                  final hint = Text('Tap + to add a debt you owe',
                      style: AppTextStyles.body(context).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center);
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (reduceMotion)
                            icon
                          else
                            icon
                                .animate()
                                .fadeIn(duration: AppTheme.normalAnimation)
                                .scale(
                                  begin: const Offset(0.9, 0.9),
                                  end: const Offset(1.0, 1.0),
                                  duration: AppTheme.slowAnimation,
                                  curve: AppTheme.easeOutCurve,
                                ),
                          const SizedBox(height: AppTheme.spaceXl),
                          if (reduceMotion)
                            title
                          else
                            title
                                .animate(delay: 100.ms)
                                .fadeIn(duration: AppTheme.normalAnimation)
                                .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    curve: AppTheme.easeOutCurve),
                          const SizedBox(height: AppTheme.spaceSm),
                          if (reduceMotion)
                            hint
                          else
                            hint
                                .animate(delay: 200.ms)
                                .fadeIn(duration: AppTheme.normalAnimation)
                                .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    curve: AppTheme.easeOutCurve),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.screenPadding),
                  itemCount: creditors.length,
                  itemBuilder: (context, index) {
                    final creditor = creditors[index];
                    final card =
                        _CreditorCard(creditor: creditor, index: index);
                    if (reduceMotion) return card;
                    return card
                        .animate(delay: (index * 80).ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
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
          onPressed: () => _showAddCreditorSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Debt'),
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          elevation: AppTheme.elevationLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        );
        if (reduceMotion) return fab;
        return fab
            .animate()
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1.0, 1.0),
              duration: AppTheme.normalAnimation,
              curve: AppTheme.easeOutCurve,
            )
            .fadeIn(duration: AppTheme.normalAnimation);
      }(),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Debts'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.filter_list),
              title: const Text('All Debts'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.warning, color: Colors.orange),
              title: const Text('Overdue Only'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Paid Off'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCreditorSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddCreditorSheet(),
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
        const SizedBox(height: AppTheme.spaceXs),
        Text(
          label,
          style: AppTextStyles.label(context).copyWith(
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.body(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _CreditorCard extends ConsumerWidget {
  final CreditorData creditor;
  final int index;

  const _CreditorCard({required this.creditor, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final remaining = creditor.amountOwed - creditor.amountPaid;
    final progress = creditor.amountOwed > 0
        ? creditor.amountPaid / creditor.amountOwed
        : 0.0;
    final isOverdue = creditor.dueDate != null &&
        DateTime.now().isAfter(creditor.dueDate!) &&
        remaining > 0;
    final isPaidOff = remaining <= 0;
    final reduceMotion = useReducedMotion(context);

    return () {
      final card = Slidable(
        key: Key(creditor.id.toString()),
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          children: [
            SlidableAction(
              onPressed: (_) => _editCreditor(context, creditor),
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              icon: Icons.edit,
              label: 'Edit',
            ),
            SlidableAction(
              onPressed: (_) => _deleteCreditor(context, ref, creditor),
              backgroundColor: Colors.red,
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
              color: isOverdue
                  ? Colors.orange
                  : theme.colorScheme.outlineVariant.withOpacity(0.3),
              width: isOverdue ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: () => _showCreditorDetails(context, creditor),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceLg),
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
                              ? Colors.green.withOpacity(0.1)
                              : isOverdue
                                  ? Colors.orange.withOpacity(0.1)
                                  : theme.colorScheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Icon(
                          isPaidOff ? Icons.check_circle : Icons.person,
                          color: isPaidOff
                              ? Colors.green
                              : isOverdue
                                  ? Colors.orange
                                  : theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spaceLg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              creditor.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (creditor.description != null &&
                                creditor.description!.isNotEmpty)
                              Text(
                                creditor.description!,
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
                              color: isPaidOff
                                  ? Colors.green
                                  : isOverdue
                                      ? Colors.orange
                                      : theme.colorScheme.error,
                            ),
                          ),
                          Text(
                            'of ${CurrencyFormatter.format(creditor.amountOwed)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceMd),

                  // Progress Bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${(progress * 100).toInt()}% Paid',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (creditor.dueDate != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.event,
                                  size: 14,
                                  color: isOverdue
                                      ? Colors.orange
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppTheme.spaceXs),
                                Text(
                                  DateFormat('MMM d, yyyy')
                                      .format(creditor.dueDate!),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isOverdue ? Colors.orange : null,
                                    fontWeight:
                                        isOverdue ? FontWeight.bold : null,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      () {
                        final bar = ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation(
                              isPaidOff
                                  ? AppColors.secondaryGreen
                                  : theme.colorScheme.primary,
                            ),
                            minHeight: 6,
                          ),
                        );
                        if (reduceMotion) return bar;
                        return bar
                            .animate(delay: (index * 80 + 200).ms)
                            .fadeIn(duration: AppTheme.normalAnimation)
                            .scaleX(
                              begin: 0.0,
                              end: 1.0,
                              duration: AppTheme.slowAnimation,
                              curve: AppTheme.easeOutCurve,
                              alignment: Alignment.centerLeft,
                            );
                      }(),
                      if (creditor.interestRate != null &&
                          creditor.interestRate! > 0) ...[
                        const SizedBox(height: AppTheme.spaceSm),
                        Row(
                          children: [
                            Icon(
                              Icons.percent,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppTheme.spaceXs),
                            Text(
                              '${creditor.interestRate}% interest',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (creditor.interestType != null) ...[
                              const SizedBox(width: AppTheme.spaceSm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  creditor.interestType!,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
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
      );
      if (reduceMotion) return card;
      return card
          .animate(delay: (index * 80).ms)
          .fadeIn(duration: AppTheme.normalAnimation)
          .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
    }();
  }

  void _editCreditor(BuildContext context, CreditorData creditor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddCreditorSheet(creditor: creditor),
    );
  }

  void _deleteCreditor(
      BuildContext context, WidgetRef ref, CreditorData creditor) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Debt'),
        content: Text('Are you sure you want to delete "${creditor.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = DriftService.instance;
      await (db.delete(db.creditors)
            ..where((tbl) => tbl.id.equals(creditor.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Debt deleted successfully')),
        );
      }
    }
  }

  void _showCreditorDetails(BuildContext context, CreditorData creditor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CreditorDetailsSheet(creditor: creditor),
    );
  }
}

class _CreditorDetailsSheet extends ConsumerStatefulWidget {
  final CreditorData creditor;

  const _CreditorDetailsSheet({required this.creditor});

  @override
  ConsumerState<_CreditorDetailsSheet> createState() =>
      _CreditorDetailsSheetState();
}

class _CreditorDetailsSheetState extends ConsumerState<_CreditorDetailsSheet> {
  late final TextEditingController _paymentController;

  @override
  void initState() {
    super.initState();
    _paymentController = TextEditingController();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = widget.creditor.amountOwed - widget.creditor.amountPaid;
    final progress = widget.creditor.amountOwed > 0
        ? widget.creditor.amountPaid / widget.creditor.amountOwed
        : 0.0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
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
          ),

          // Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppTheme.spaceXl),
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(
                        Icons.person,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.creditor.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.creditor.description != null)
                            Text(
                              widget.creditor.description!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppTheme.spaceXl),

                // Amount Details
                Container(
                  padding: const EdgeInsets.all(AppTheme.spaceLg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Total Owed',
                        value: CurrencyFormatter.format(
                            widget.creditor.amountOwed),
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Amount Paid',
                        value: CurrencyFormatter.format(
                            widget.creditor.amountPaid),
                        valueColor: Colors.green,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Remaining',
                        value: CurrencyFormatter.format(remaining),
                        valueColor: remaining > 0 ? Colors.red : Colors.green,
                        valueBold: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.spaceLg),

                // Progress Bar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Progress', style: theme.textTheme.titleSmall),
                        Text('${(progress * 100).toInt()}%',
                            style: theme.textTheme.titleSmall),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        valueColor:
                            AlwaysStoppedAnimation(theme.colorScheme.primary),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppTheme.spaceXl),

                // Due Date
                if (widget.creditor.dueDate != null) ...[
                  _DetailTile(
                    icon: Icons.event,
                    label: 'Due Date',
                    value: DateFormat('MMMM d, yyyy')
                        .format(widget.creditor.dueDate!),
                    valueColor:
                        DateTime.now().isAfter(widget.creditor.dueDate!) &&
                                remaining > 0
                            ? Colors.orange
                            : null,
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                ],

                // Contact
                if (widget.creditor.contactInfo != null) ...[
                  _DetailTile(
                    icon: Icons.phone,
                    label: 'Contact',
                    value: widget.creditor.contactInfo!,
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                ],

                // Interest
                if (widget.creditor.interestRate != null &&
                    widget.creditor.interestRate! > 0) ...[
                  _DetailTile(
                    icon: Icons.percent,
                    label: 'Interest Rate',
                    value:
                        '${widget.creditor.interestRate}%${widget.creditor.interestType != null ? " (${widget.creditor.interestType})" : ""}',
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                ],

                // Notes
                if (widget.creditor.notes != null) ...[
                  _DetailTile(
                    icon: Icons.note,
                    label: 'Notes',
                    value: widget.creditor.notes!,
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                ],

                const SizedBox(height: AppTheme.spaceXl),

                // Make Payment Section
                Text(
                  'Record Payment',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spaceLg),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _paymentController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Payment Amount',
                          prefixText: 'UGX ',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    ElevatedButton(
                      onPressed: () => _recordPayment(context),
                      child: const Text('Record'),
                    ),
                  ],
                ),

                const SizedBox(height: AppTheme.spaceLg),

                // Quick payment buttons
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _quickPayment(context, remaining),
                      child: const Text('Pay Full'),
                    ),
                    OutlinedButton(
                      onPressed: () => _quickPayment(context, remaining / 2),
                      child: const Text('Pay Half'),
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

  void _recordPayment(BuildContext context) async {
    final amount = double.tryParse(_paymentController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final db = DriftService.instance;
    final newPaid = widget.creditor.amountPaid + amount;

    await db.update(db.creditors).replace(
          CreditorData(
            id: widget.creditor.id,
            name: widget.creditor.name,
            amountOwed: widget.creditor.amountOwed,
            amountPaid: newPaid,
            borrowDate: widget.creditor.borrowDate,
            dueDate: widget.creditor.dueDate,
            interestRate: widget.creditor.interestRate,
            interestType: widget.creditor.interestType,
            contactInfo: widget.creditor.contactInfo,
            description: widget.creditor.description,
            notes: widget.creditor.notes,
            documents: widget.creditor.documents,
            status: newPaid >= widget.creditor.amountOwed ? 'paid' : 'active',
            createdAt: widget.creditor.createdAt,
            updatedAt: DateTime.now(),
          ),
        );

    final odoo = OdooService.instance;
    if (odoo.isAuthenticated) {
      await odoo.pushSingleCreditor(widget.creditor.id);
    }

    await ref.read(stateRefreshServiceProvider).refreshAll(ref);

    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Payment of ${CurrencyFormatter.format(amount)} recorded')),
      );
    }
  }

  void _quickPayment(BuildContext context, double amount) {
    _paymentController.text = amount.toStringAsFixed(0);
    _recordPayment(context);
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
        const SizedBox(width: AppTheme.spaceMd),
        Text(
          '$label:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(width: AppTheme.spaceSm),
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

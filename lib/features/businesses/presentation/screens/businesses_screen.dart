import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:drift/drift.dart' as drift;
import '../widgets/add_business_sheet.dart';

class BusinessesScreen extends ConsumerStatefulWidget {
  const BusinessesScreen({super.key});

  @override
  ConsumerState<BusinessesScreen> createState() => _BusinessesScreenState();
}

class _BusinessesScreenState extends ConsumerState<BusinessesScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Businesses'),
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
            stream: db.select(db.businesses).watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final businesses = snapshot.data!;
              final totalRevenue = businesses.fold<double>(
                0,
                (sum, b) => sum + b.revenue,
              );
              final totalExpenses = businesses.fold<double>(
                0,
                (sum, b) => sum + b.expenses,
              );
              final activeCount = businesses.where((b) => b.status == 'active').length;

              return Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SummaryItem(
                      label: 'Revenue',
                      value: CurrencyFormatter.format(totalRevenue),
                      icon: Icons.trending_up,
                    ),
                    _SummaryItem(
                      label: 'Expenses',
                      value: CurrencyFormatter.format(totalExpenses),
                      icon: Icons.trending_down,
                    ),
                    _SummaryItem(
                      label: 'Active',
                      value: activeCount.toString(),
                      icon: Icons.business,
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve);
            },
          ),

          // Businesses List
          Expanded(
            child: StreamBuilder(
              stream: db.select(db.businesses).watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final businesses = snapshot.data!;

                if (businesses.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.business_outlined,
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
                          'No businesses tracked yet',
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
                          'Tap + to add a business',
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
                  itemCount: businesses.length,
                  itemBuilder: (context, index) {
                    final business = businesses[index];
                    return _BusinessCard(business: business, index: index);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBusinessSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Business'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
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
        title: const Text('Filter Businesses'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.list),
              title: const Text('All Businesses'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Active Only'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.pause_circle, color: Colors.orange),
              title: const Text('Inactive'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Closed'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBusinessSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddBusinessSheet(),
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

class _BusinessCard extends ConsumerWidget {
  final BusinessData business;
  final int index;

  const _BusinessCard({required this.business, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profit = business.revenue - business.expenses;
    final isActive = business.status == 'active';
    final isClosed = business.status == 'closed';

    final statusColor = isActive
        ? Colors.green
        : isClosed
            ? Colors.red
            : Colors.orange;

    return Slidable(
      key: Key(business.id.toString()),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _editBusiness(context, business),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            icon: Icons.edit,
            label: 'Edit',
          ),
          SlidableAction(
            onPressed: (_) => _deleteBusiness(context, ref),
            backgroundColor: Colors.red,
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
            color: isClosed
                ? Colors.red.withOpacity(0.3)
                : theme.colorScheme.outlineVariant.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: () => _showBusinessDetails(context, business),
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
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.business,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            business.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (business.description != null && business.description!.isNotEmpty)
                            Text(
                              business.description!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        business.status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _FinancialPill(
                      label: 'Revenue',
                      value: CurrencyFormatter.format(business.revenue),
                      color: Colors.green,
                    ),
                    _FinancialPill(
                      label: 'Expenses',
                      value: CurrencyFormatter.format(business.expenses),
                      color: Colors.red,
                    ),
                    _FinancialPill(
                      label: 'Profit',
                      value: CurrencyFormatter.format(profit),
                      color: profit >= 0 ? Colors.green : Colors.red,
                    ),
                  ],
                ),
                if (business.location != null && business.location!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        business.location!,
                        style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    )
        .animate(delay: (index * 80).ms)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideX(begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
  }

  void _editBusiness(BuildContext context, BusinessData business) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddBusinessSheet(business: business),
    );
  }

  Future<void> _deleteBusiness(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Business'),
        content: Text('Are you sure you want to delete "${business.name}"?'),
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
      final businessId = business.id;

      // Clear entityId on all linked local records before deleting the business
      await _clearLinkedEntityIds(db, businessId);

      await (db.delete(db.businesses)..where((tbl) => tbl.id.equals(businessId))).go();

      // Push delete to Odoo (best-effort, never blocks local delete)
      try {
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.deleteSingleBusiness(businessId);
        }
      } catch (e) {
        // Sync is best-effort — local delete already succeeded
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Business deleted successfully'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showBusinessDetails(BuildContext context, BusinessData business) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BusinessDetailsSheet(business: business),
    );
  }

  /// Clear entityId on all linked local records when a business is deleted.
  Future<void> _clearLinkedEntityIds(dynamic db, int businessId) async {
    try {
      final incomes = await (db.select(db.incomes)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final income in incomes) {
        await db.update(db.incomes).replace(income.copyWith(entityId: const drift.Value(null)));
      }

      final expenses = await (db.select(db.expenses)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final expense in expenses) {
        await db.update(db.expenses).replace(expense.copyWith(entityId: const drift.Value(null)));
      }

      final investments = await (db.select(db.investments)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final inv in investments) {
        await db.update(db.investments).replace(inv.copyWith(entityId: const drift.Value(null)));
      }

      final savings = await (db.select(db.savingsAccounts)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final s in savings) {
        await db.update(db.savingsAccounts).replace(s.copyWith(entityId: const drift.Value(null)));
      }

      final creditors = await (db.select(db.creditors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final c in creditors) {
        await db.update(db.creditors).replace(c.copyWith(entityId: const drift.Value(null)));
      }

      final debtors = await (db.select(db.debtors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final d in debtors) {
        await db.update(db.debtors).replace(d.copyWith(entityId: const drift.Value(null)));
      }
    } catch (e) {
      debugPrint('Error clearing linked entityIds: $e');
    }
  }
}

class _FinancialPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FinancialPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _BusinessDetailsSheet extends StatelessWidget {
  final BusinessData business;

  const _BusinessDetailsSheet({required this.business});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profit = business.revenue - business.expenses;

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
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.business,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            business.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          if (business.description != null)
                            Text(
                              business.description!,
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
                        label: 'Revenue',
                        value: CurrencyFormatter.format(business.revenue),
                        valueColor: Colors.green,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Expenses',
                        value: CurrencyFormatter.format(business.expenses),
                        valueColor: Colors.red,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Net Profit',
                        value: CurrencyFormatter.format(profit),
                        valueColor: profit >= 0 ? Colors.green : Colors.red,
                        valueBold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DetailTile(
                  icon: Icons.category,
                  label: 'Type',
                  value: business.type,
                ),
                const SizedBox(height: 8),
                _DetailTile(
                  icon: Icons.info,
                  label: 'Status',
                  value: business.status,
                ),
                if (business.location != null && business.location!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailTile(
                    icon: Icons.location_on,
                    label: 'Location',
                    value: business.location!,
                  ),
                ],
                if (business.contactInfo != null && business.contactInfo!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailTile(
                    icon: Icons.phone,
                    label: 'Contact',
                    value: business.contactInfo!,
                  ),
                ],
                if (business.registrationNumber != null && business.registrationNumber!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailTile(
                    icon: Icons.app_registration,
                    label: 'Registration No.',
                    value: business.registrationNumber!,
                  ),
                ],
                if (business.taxId != null && business.taxId!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailTile(
                    icon: Icons.receipt,
                    label: 'Tax ID',
                    value: business.taxId!,
                  ),
                ],
                if (business.notes != null && business.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailTile(
                    icon: Icons.note,
                    label: 'Notes',
                    value: business.notes!,
                  ),
                ],
                const SizedBox(height: 8),
                _DetailTile(
                  icon: Icons.calendar_today,
                  label: 'Created',
                  value: DateFormat('MMMM d, yyyy').format(business.createdAt),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          value,
          style: TextStyle(
            fontWeight: valueBold ? FontWeight.bold : FontWeight.normal,
            color: valueColor,
            fontSize: 16,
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

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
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
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

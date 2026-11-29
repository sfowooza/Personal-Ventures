import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../dashboard/presentation/screens/transactions_screen.dart';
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
    final reduceMotion = useReducedMotion(context);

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
              final activeCount =
                  businesses.where((b) => b.status == 'active').length;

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
              );
              if (reduceMotion) return summary;
              return summary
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
                  final icon = Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(Icons.business_outlined,
                        size: 34, color: theme.colorScheme.primary),
                  );
                  final title = Text('No businesses tracked yet',
                      style: AppTextStyles.headline(context),
                      textAlign: TextAlign.center);
                  final hint = Text('Tap + to add a business',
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
      floatingActionButton: () {
        final fab = FloatingActionButton.extended(
          onPressed: () => _showAddBusinessSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Business'),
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
        ? AppColors.secondaryGreen
        : isClosed
            ? AppColors.primaryRed
            : AppColors.primaryOrange;
    final reduceMotion = useReducedMotion(context);

    return () {
      final card = Slidable(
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
          margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: isClosed
                  ? Colors.red.withOpacity(0.3)
                  : theme.colorScheme.outlineVariant.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: () => _showBusinessDetails(context, business),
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
                          color: theme.colorScheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Icon(
                          Icons.business,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spaceLg),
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
                            if (business.description != null &&
                                business.description!.isNotEmpty)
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusLg),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spaceSm,
                            vertical: AppTheme.spaceXs,
                          ),
                          child: Text(
                            business.status,
                            style: AppTextStyles.label(context).copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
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
                  if (business.location != null &&
                      business.location!.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spaceSm),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppTheme.spaceXs),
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
      );
      if (reduceMotion) return card;
      return card
          .animate(delay: (index * 80).ms)
          .fadeIn(duration: AppTheme.normalAnimation)
          .slideX(
              begin: -0.2,
              end: 0,
              duration: 300.ms,
              curve: Curves.easeOutCubic);
    }();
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
    final db = DriftService.instance;
    final businessId = business.id;

    // Count linked records first: a business with records must never be
    // silently reclassified to Personal — the user chooses the destination.
    final linkedCount = await _countLinkedRecords(db, businessId);
    if (!context.mounted) return;

    if (linkedCount == 0) {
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
      if (!context.mounted || confirmed != true) return;

      await _hardDeleteBusiness(context, ref, db, businessId, null);
      return;
    }

    final result = await showDialog<_LinkedDeleteResult>(
      context: context,
      builder: (context) => _LinkedRecordsDeleteDialog(
        businessName: business.name,
        linkedCount: linkedCount,
        db: db,
        excludeBusinessId: businessId,
      ),
    );
    if (!context.mounted || result == null) return;

    if (result.action == _LinkedDeleteAction.close) {
      await (db.update(db.businesses)..where((t) => t.id.equals(businessId)))
          .write(BusinessesCompanion(
        status: const drift.Value('closed'),
        updatedAt: drift.Value(DateTime.now()),
      ));
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business closed. Linked records were kept.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (result.action == _LinkedDeleteAction.move) {
      await _hardDeleteBusiness(context, ref, db, businessId, result);
    }
  }

  /// Reassign linked records, delete the business locally, push the best-effort
  /// Odoo delete, refresh the dashboard and report where the records went.
  Future<void> _hardDeleteBusiness(
    BuildContext context,
    WidgetRef ref,
    AppDatabase db,
    int businessId,
    _LinkedDeleteResult? result,
  ) async {
    if (result != null) {
      await _reassignLinkedEntityIds(db, businessId, result.targetEntityId);
    }

    await (db.delete(db.businesses)..where((tbl) => tbl.id.equals(businessId)))
        .go();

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
    if (!context.mounted) return;

    final message = result == null
        ? 'Business deleted successfully'
        : 'Business deleted. ${result.linkedCount} linked record(s) moved to ${result.targetLabel}.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showBusinessDetails(BuildContext context, BusinessData business) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BusinessDetailsSheet(business: business),
    );
  }

  /// Count records across every table that can be linked to a business.
  Future<int> _countLinkedRecords(AppDatabase db, int businessId) async {
    try {
      final incomes = await (db.select(db.incomes)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final expenses = await (db.select(db.expenses)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final investments = await (db.select(db.investments)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final savings = await (db.select(db.savingsAccounts)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final creditors = await (db.select(db.creditors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final debtors = await (db.select(db.debtors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      final netWorth = await (db.select(db.netWorthHistory)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      return incomes.length +
          expenses.length +
          investments.length +
          savings.length +
          creditors.length +
          debtors.length +
          netWorth.length;
    } catch (e) {
      debugPrint('Error counting linked records: $e');
      return 0;
    }
  }

  /// Move all records linked to [businessId] to [targetEntityId].
  /// A null [targetEntityId] means Personal. Returns silently on failure so a
  /// local delete can never be blocked by a reassignment error.
  Future<void> _reassignLinkedEntityIds(
    AppDatabase db,
    int businessId,
    int? targetEntityId,
  ) async {
    final target = drift.Value(targetEntityId);
    try {
      await (db.update(db.incomes)..where((t) => t.entityId.equals(businessId)))
          .write(IncomesCompanion(entityId: target));
      await (db.update(db.expenses)
            ..where((t) => t.entityId.equals(businessId)))
          .write(ExpensesCompanion(entityId: target));
      await (db.update(db.investments)
            ..where((t) => t.entityId.equals(businessId)))
          .write(InvestmentsCompanion(entityId: target));
      await (db.update(db.savingsAccounts)
            ..where((t) => t.entityId.equals(businessId)))
          .write(SavingsAccountsCompanion(entityId: target));
      await (db.update(db.creditors)
            ..where((t) => t.entityId.equals(businessId)))
          .write(CreditorsCompanion(entityId: target));
      await (db.update(db.debtors)..where((t) => t.entityId.equals(businessId)))
          .write(DebtorsCompanion(entityId: target));
      await (db.update(db.netWorthHistory)
            ..where((t) => t.entityId.equals(businessId)))
          .write(NetWorthHistoryCompanion(entityId: target));
    } catch (e) {
      debugPrint('Error reassigning linked entityIds: $e');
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
          style: AppTextStyles.label(context).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.body(context).copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _BusinessDetailsSheet extends ConsumerWidget {
  final BusinessData business;

  const _BusinessDetailsSheet({required this.business});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profit = business.revenue - business.expenses;

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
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
              padding: const EdgeInsets.all(AppTheme.spaceXl),
              children: [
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
                        Icons.business,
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
                const SizedBox(height: AppTheme.spaceLg),
                OutlinedButton.icon(
                  onPressed: () {
                    // Reuse the existing edit path — do not rewrite the form.
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) =>
                          AddBusinessSheet(business: business),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit profile'),
                ),
                const SizedBox(height: AppTheme.spaceSm),
                ElevatedButton.icon(
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    ref
                        .read(entityContextProvider.notifier)
                        .switchToBusiness(business.id);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute(
                        builder: (context) => const TransactionsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('View business transactions'),
                ),
                const SizedBox(height: AppTheme.spaceXl),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spaceLg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Revenue (manual)',
                        value: CurrencyFormatter.format(business.revenue),
                        valueColor: Colors.green,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Expenses (manual)',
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
                const SizedBox(height: AppTheme.spaceLg),
                _buildLinkedRecordsSection(context, business.id),
                const SizedBox(height: AppTheme.spaceLg),
                _DetailTile(
                  icon: Icons.category,
                  label: 'Type',
                  value: business.type,
                ),
                const SizedBox(height: AppTheme.spaceSm),
                _DetailTile(
                  icon: Icons.info,
                  label: 'Status',
                  value: business.status,
                ),
                if (business.location != null &&
                    business.location!.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spaceSm),
                  _DetailTile(
                    icon: Icons.location_on,
                    label: 'Location',
                    value: business.location!,
                  ),
                ],
                if (business.contactInfo != null &&
                    business.contactInfo!.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spaceSm),
                  _DetailTile(
                    icon: Icons.phone,
                    label: 'Contact',
                    value: business.contactInfo!,
                  ),
                ],
                if (business.registrationNumber != null &&
                    business.registrationNumber!.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spaceSm),
                  _DetailTile(
                    icon: Icons.app_registration,
                    label: 'Registration No.',
                    value: business.registrationNumber!,
                  ),
                ],
                if (business.taxId != null && business.taxId!.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spaceSm),
                  _DetailTile(
                    icon: Icons.receipt,
                    label: 'Tax ID',
                    value: business.taxId!,
                  ),
                ],
                if (business.notes != null && business.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spaceSm),
                  _DetailTile(
                    icon: Icons.note,
                    label: 'Notes',
                    value: business.notes!,
                  ),
                ],
                const SizedBox(height: AppTheme.spaceSm),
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

  Widget _buildLinkedRecordsSection(BuildContext context, int businessId) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.link, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: AppTheme.spaceSm),
            Text(
              'Linked records',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        FutureBuilder<_LinkedRecordsSummary>(
          future: _loadLinkedRecordsSummary(businessId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return const _DetailTile(
                icon: Icons.error_outline,
                label: 'Linked records',
                value: 'Could not load linked records',
              );
            }
            final summary = snapshot.data!;
            if (summary.totalCount == 0) {
              return const _DetailTile(
                icon: Icons.link_off,
                label: 'Linked records',
                value: 'No records linked to this business',
              );
            }
            return Container(
              padding: const EdgeInsets.all(AppTheme.spaceLg),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    label: 'Incomes',
                    value: '${summary.incomeCount}',
                  ),
                  _DetailRow(
                    label: 'Expenses',
                    value: '${summary.expenseCount}',
                  ),
                  _DetailRow(
                    label: 'Investments',
                    value: '${summary.investmentCount}',
                  ),
                  _DetailRow(
                    label: 'Savings accounts',
                    value: '${summary.savingsCount}',
                  ),
                  _DetailRow(
                    label: 'Creditors',
                    value: '${summary.creditorCount}',
                  ),
                  _DetailRow(
                    label: 'Debtors',
                    value: '${summary.debtorCount}',
                  ),
                  _DetailRow(
                    label: 'Net worth snapshots',
                    value: '${summary.netWorthCount}',
                  ),
                  const Divider(height: 16),
                  _DetailRow(
                    label: 'Derived income',
                    value: CurrencyFormatter.format(summary.incomeTotal),
                    valueColor: Colors.green,
                  ),
                  _DetailRow(
                    label: 'Derived expenses',
                    value: CurrencyFormatter.format(summary.expenseTotal),
                    valueColor: Colors.red,
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                  Text(
                    'Derived from linked transactions — separate from the manual figures above.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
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
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AppTheme.radiusXs),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppTheme.spaceMd),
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

/// Counts and transaction-derived totals for one business.
class _LinkedRecordsSummary {
  final int incomeCount;
  final int expenseCount;
  final int investmentCount;
  final int savingsCount;
  final int creditorCount;
  final int debtorCount;
  final int netWorthCount;
  final double incomeTotal;
  final double expenseTotal;

  const _LinkedRecordsSummary({
    required this.incomeCount,
    required this.expenseCount,
    required this.investmentCount,
    required this.savingsCount,
    required this.creditorCount,
    required this.debtorCount,
    required this.netWorthCount,
    required this.incomeTotal,
    required this.expenseTotal,
  });

  int get totalCount =>
      incomeCount +
      expenseCount +
      investmentCount +
      savingsCount +
      creditorCount +
      debtorCount +
      netWorthCount;
}

Future<_LinkedRecordsSummary> _loadLinkedRecordsSummary(int businessId) async {
  final db = DriftService.instance;
  final incomes = await (db.select(db.incomes)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final expenses = await (db.select(db.expenses)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final investments = await (db.select(db.investments)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final savings = await (db.select(db.savingsAccounts)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final creditors = await (db.select(db.creditors)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final debtors = await (db.select(db.debtors)
        ..where((t) => t.entityId.equals(businessId)))
      .get();
  final netWorth = await (db.select(db.netWorthHistory)
        ..where((t) => t.entityId.equals(businessId)))
      .get();

  return _LinkedRecordsSummary(
    incomeCount: incomes.length,
    expenseCount: expenses.length,
    investmentCount: investments.length,
    savingsCount: savings.length,
    creditorCount: creditors.length,
    debtorCount: debtors.length,
    netWorthCount: netWorth.length,
    incomeTotal: incomes.fold<double>(
        0, (sum, row) => sum + (row.baseAmount ?? row.amount)),
    expenseTotal: expenses.fold<double>(
        0, (sum, row) => sum + (row.baseAmount ?? row.amount)),
  );
}

enum _LinkedDeleteAction { move, close }

class _LinkedDeleteResult {
  final _LinkedDeleteAction action;
  final int? targetEntityId;
  final String targetLabel;
  final int linkedCount;

  const _LinkedDeleteResult._({
    required this.action,
    this.targetEntityId,
    required this.targetLabel,
    required this.linkedCount,
  });

  factory _LinkedDeleteResult.move({
    required int? targetEntityId,
    required String targetLabel,
    required int linkedCount,
  }) {
    return _LinkedDeleteResult._(
      action: _LinkedDeleteAction.move,
      targetEntityId: targetEntityId,
      targetLabel: targetLabel,
      linkedCount: linkedCount,
    );
  }

  factory _LinkedDeleteResult.close(int linkedCount) {
    return _LinkedDeleteResult._(
      action: _LinkedDeleteAction.close,
      targetLabel: '',
      linkedCount: linkedCount,
    );
  }
}

/// Lets the owner choose an explicit destination for linked records instead of
/// silently reclassifying them to Personal when a business is deleted.
class _LinkedRecordsDeleteDialog extends StatefulWidget {
  final String businessName;
  final int linkedCount;
  final AppDatabase db;
  final int excludeBusinessId;

  const _LinkedRecordsDeleteDialog({
    required this.businessName,
    required this.linkedCount,
    required this.db,
    required this.excludeBusinessId,
  });

  @override
  State<_LinkedRecordsDeleteDialog> createState() =>
      _LinkedRecordsDeleteDialogState();
}

class _LinkedRecordsDeleteDialogState
    extends State<_LinkedRecordsDeleteDialog> {
  int? _destinationId; // null = Personal
  String _destinationLabel = 'Personal';
  late final Future<List<BusinessData>> _businessesFuture;

  @override
  void initState() {
    super.initState();
    _businessesFuture = (widget.db.select(widget.db.businesses)
          ..where((t) => t.id.isNotValue(widget.excludeBusinessId)))
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Business has linked records'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${widget.businessName}" has ${widget.linkedCount} linked record(s). '
              'Choose where to move them before deleting this business.',
            ),
            const SizedBox(height: AppTheme.spaceLg),
            FutureBuilder<List<BusinessData>>(
              future: _businessesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final others = snapshot.data ?? <BusinessData>[];
                return DropdownButtonFormField<int?>(
                  // A keyed field keeps the displayed value in sync with the
                  // selection after setState (initialValue is applied on build).
                  key: ValueKey<String>('destination-$_destinationId'),
                  initialValue: _destinationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Move linked records to',
                    border: OutlineInputBorder(),
                  ),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Personal'),
                    ),
                    ...others.map(
                      (business) => DropdownMenuItem<int?>(
                        value: business.id,
                        child: Text(business.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _destinationId = value;
                      _destinationLabel = value == null
                          ? 'Personal'
                          : others.firstWhere((b) => b.id == value).name;
                    });
                  },
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            _LinkedDeleteResult.close(widget.linkedCount),
          ),
          style: TextButton.styleFrom(foregroundColor: Colors.orange),
          child: const Text('Close business instead'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(
            context,
            _LinkedDeleteResult.move(
              targetEntityId: _destinationId,
              targetLabel: _destinationLabel,
              linkedCount: widget.linkedCount,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Move & Delete'),
        ),
      ],
    );
  }
}

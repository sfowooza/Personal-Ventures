import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/database/drift_service.dart';
import '../../services/account_balance_service.dart';
import '../providers/accounts_provider.dart';
import '../widgets/add_account_sheet.dart';
import '../widgets/record_transfer_sheet.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entityId = ref.watch(entityContextProvider);
    final accountsAsync = ref.watch(visibleAccountsProvider);
    final balances = ref.watch(accountBalancesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts & Wallets'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Record Transfer',
            onPressed: () => _showTransferSheet(context),
          ),
        ],
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
        data: (accounts) {
          final total = accounts.fold<double>(
            0.0,
            (sum, account) => sum + (balances[account.id] ?? 0.0),
          );

          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(AppTheme.screenPadding),
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entityId == null
                          ? 'Personal Accounts'
                          : 'Business Accounts',
                      style: AppTextStyles.label(context).copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Text(
                      CurrencyFormatter.format(total),
                      style: AppTextStyles.display(context).copyWith(
                        fontSize: AppTheme.fontSizeHeadline + 2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceXs),
                    Text(
                      'Opening balance + income − expenses + transfers in − transfers out',
                      style: AppTextStyles.label(context).copyWith(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: accounts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                              ),
                              child: Icon(Icons.account_balance_wallet_outlined,
                                  size: 34, color: theme.colorScheme.primary),
                            ),
                            const SizedBox(height: AppTheme.spaceLg),
                            Text('No accounts yet',
                                style: theme.textTheme.titleMedium),
                            const SizedBox(height: AppTheme.spaceSm),
                            Text('Tap + to add your first account',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                )),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        itemCount: accounts.length,
                        itemBuilder: (context, index) {
                          final account = accounts[index];
                          return _AccountCard(
                            account: account,
                            balance: balances[account.id] ?? 0.0,
                            onEdit: () => _showAccountSheet(context, account),
                            onDelete: () => _deleteAccount(context, account),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAccountSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Account'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: AppTheme.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
      ),
    );
  }

  void _showAccountSheet(BuildContext context, [AccountData? account]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddAccountSheet(account: account),
    );
  }

  void _showTransferSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const RecordTransferSheet(),
    );
  }

  Future<void> _deleteAccount(BuildContext context, AccountData account) async {
    final referenced =
        await AccountBalanceService.instance.isReferenced(account.id);
    if (referenced) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cannot delete this account: linked incomes, expenses or transfers reference it.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: Text('Delete "${account.name}"?'),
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
      await (db.delete(db.accounts)..where((tbl) => tbl.id.equals(account.id)))
          .go();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account deleted')),
        );
      }
    }
  }
}

class _AccountCard extends StatelessWidget {
  final AccountData account;
  final double balance;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AccountCard({
    required this.account,
    required this.balance,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      child: ListTile(
        leading: Container(
          width: AppTheme.touchTargetMin,
          height: AppTheme.touchTargetMin,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(Icons.account_balance_wallet,
              color: theme.colorScheme.onPrimaryContainer),
        ),
        title: Text(account.name, style: AppTextStyles.sectionTitle(context)),
        subtitle: Text([
          account.type,
          if (account.institution != null && account.institution!.isNotEmpty)
            account.institution!,
          if (account.accountNumber != null &&
              account.accountNumber!.isNotEmpty)
            'No. ${account.accountNumber}',
          account.entityId == null
              ? 'Personal'
              : 'Business #${account.entityId}',
          if (!account.isActive) 'Inactive',
        ].join(' · ')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.format(balance,
                      currencyCode: account.currencyCode),
                  style: AppTextStyles.body(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: balance < 0 ? Colors.red : theme.colorScheme.primary,
                  ),
                ),
                Text(account.currencyCode, style: AppTextStyles.label(context)),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

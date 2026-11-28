import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../services/database/drift_service.dart';
import '../../services/account_balance_service.dart';

/// Account types offered in the picker. The string is stored as-is on the
/// account row so it can be shown verbatim in the accounts list.
const List<String> accountTypes = [
  'Cash',
  'Bank',
  'MTN MoMo',
  'Airtel Money',
  'Card',
  'SACCO',
];

class AddAccountSheet extends ConsumerStatefulWidget {
  final AccountData? account;

  const AddAccountSheet({super.key, this.account});

  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _institutionController = TextEditingController();
  final _openingBalanceController = TextEditingController();
  final _notesController = TextEditingController();

  late String _type;
  late String _currencyCode;
  late bool _isActive;

  bool get _isEditMode => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _nameController.text = account?.name ?? '';
    _numberController.text = account?.accountNumber ?? '';
    _institutionController.text = account?.institution ?? '';
    _openingBalanceController.text =
        account == null ? '' : account.openingBalance.toStringAsFixed(0);
    _notesController.text = account?.notes ?? '';
    _type = account != null && accountTypes.contains(account.type)
        ? account.type
        : accountTypes.first;
    _currencyCode = account?.currencyCode ?? 'UGX';
    _isActive = account?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _institutionController.dispose();
    _openingBalanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final openingText = _openingBalanceController.text.replaceAll(',', '');
    final openingBalance =
        openingText.isEmpty ? 0.0 : double.tryParse(openingText) ?? 0.0;
    final now = DateTime.now();
    final db = DriftService.instance;

    try {
      if (_isEditMode) {
        final existing = widget.account!;
        await db.update(db.accounts).replace(
              AccountData(
                id: existing.id,
                userId: existing.userId,
                entityId: existing.entityId,
                name: _nameController.text.trim(),
                type: _type,
                accountNumber: _numberController.text.trim().isEmpty
                    ? null
                    : _numberController.text.trim(),
                institution: _institutionController.text.trim().isEmpty
                    ? null
                    : _institutionController.text.trim(),
                currencyCode: _currencyCode,
                openingBalance: openingBalance,
                isActive: _isActive,
                notes: _notesController.text.trim().isEmpty
                    ? null
                    : _notesController.text.trim(),
                createdAt: existing.createdAt,
                updatedAt: now,
              ),
            );
      } else {
        final entityId = ref.read(entityContextProvider);
        await db.into(db.accounts).insert(
              AccountsCompanion.insert(
                entityId: entityId != null
                    ? drift.Value(entityId)
                    : const drift.Value.absent(),
                name: _nameController.text.trim(),
                type: _type,
                accountNumber: _numberController.text.trim().isEmpty
                    ? const drift.Value.absent()
                    : drift.Value(_numberController.text.trim()),
                institution: _institutionController.text.trim().isEmpty
                    ? const drift.Value.absent()
                    : drift.Value(_institutionController.text.trim()),
                currencyCode: drift.Value(_currencyCode),
                openingBalance: drift.Value(openingBalance),
                isActive: drift.Value(_isActive),
                notes: _notesController.text.trim().isEmpty
                    ? const drift.Value.absent()
                    : drift.Value(_notesController.text.trim()),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Account updated successfully'
                : 'Account added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _delete() async {
    final account = widget.account;
    if (account == null) return;

    final referenced =
        await AccountBalanceService.instance.isReferenced(account.id);
    if (!mounted) return;
    if (referenced) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Cannot delete this account: linked incomes, expenses or transfers reference it.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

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
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyCodes = CurrencyFormatter.supportedCurrencies.keys.toList();

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Icon(_isEditMode ? Icons.edit : Icons.account_balance_wallet,
                      color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    _isEditMode ? 'Edit Account' : 'Add Account',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Account Name',
                        hintText: 'e.g., Main Bank Account',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.label),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Please enter a name'
                              : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _type,
                      decoration: const InputDecoration(
                        labelText: 'Type',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: accountTypes
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _type = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _numberController,
                      decoration: const InputDecoration(
                        labelText: 'Account Number (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.numbers),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _institutionController,
                      decoration: const InputDecoration(
                        labelText: 'Institution (Optional)',
                        hintText: 'e.g., Stanbic Bank',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _currencyCode,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.currency_exchange),
                      ),
                      items: currencyCodes
                          .map((code) => DropdownMenuItem(
                                value: code,
                                child: Text(code),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _currencyCode = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _openingBalanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Opening Balance (Optional)',
                        hintText: '0',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.money),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return null;
                        final parsed =
                            double.tryParse(value.replaceAll(',', ''));
                        return parsed == null ? 'Enter a valid amount' : null;
                      },
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Active'),
                      subtitle: const Text('Include this account in balances'),
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomButton(
                    text: _isEditMode ? 'Update Account' : 'Save Account',
                    onPressed: _save,
                    icon: _isEditMode ? Icons.update : Icons.check,
                  ),
                  if (_isEditMode) ...[
                    const SizedBox(height: 12),
                    CustomButton(
                      text: 'Delete Account',
                      onPressed: _delete,
                      icon: Icons.delete,
                      color: Colors.red,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

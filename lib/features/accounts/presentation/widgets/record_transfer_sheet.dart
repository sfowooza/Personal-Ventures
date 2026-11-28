import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import '../../../../core/state/entity_context_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../services/database/drift_service.dart';
import '../providers/accounts_provider.dart';

/// Records a movement of money between two accounts. Nothing is written to
/// incomes or expenses: a transfer is not revenue and not spending.
class RecordTransferSheet extends ConsumerStatefulWidget {
  const RecordTransferSheet({super.key});

  @override
  ConsumerState<RecordTransferSheet> createState() =>
      _RecordTransferSheetState();
}

class _RecordTransferSheetState extends ConsumerState<RecordTransferSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  int? _fromAccountId;
  int? _toAccountId;
  String _currencyCode = 'UGX';
  DateTime _transferDate = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_fromAccountId == _toAccountId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose two different accounts'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Transfers must stay inside one entity and one currency. The dropdowns
    // are already scoped, but validate again so stale selections cannot
    // create a cross-entity or cross-currency transfer.
    AccountData? from;
    AccountData? to;
    for (final account in ref.read(selectableAccountsProvider).value ?? []) {
      if (account.id == _fromAccountId) from = account;
      if (account.id == _toAccountId) to = account;
    }
    if (from == null || to == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select two active accounts in the current scope'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (from.entityId != to.entityId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfers must stay within the same entity'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (from.currencyCode != to.currencyCode ||
        from.currencyCode != _currencyCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Both accounts must use the same currency'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final now = DateTime.now();
    try {
      final db = DriftService.instance;
      final entityId = ref.read(entityContextProvider);
      await db.into(db.transfers).insert(
            TransfersCompanion.insert(
              entityId: entityId != null
                  ? drift.Value(entityId)
                  : const drift.Value.absent(),
              fromAccountId: _fromAccountId!,
              toAccountId: _toAccountId!,
              amount: amount,
              currencyCode: drift.Value(_currencyCode),
              transferDate: _transferDate,
              notes: _notesController.text.trim().isEmpty
                  ? const drift.Value.absent()
                  : drift.Value(_notesController.text.trim()),
              createdAt: now,
              updatedAt: now,
            ),
          );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transfer recorded'),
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

  List<DropdownMenuItem<int>> _accountItems(List<AccountData> accounts) {
    return accounts
        .map((account) => DropdownMenuItem<int>(
              value: account.id,
              child: Text(
                '${account.name} · ${account.currencyCode}',
                overflow: TextOverflow.ellipsis,
              ),
            ))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = ref.watch(selectableAccountsProvider).value ?? [];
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
                  Icon(Icons.swap_horiz, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    'Record Transfer',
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
                    if (accounts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Add at least two accounts before recording a transfer.',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    DropdownButtonFormField<int>(
                      value: _fromAccountId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'From Account',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance_wallet),
                      ),
                      hint: const Text('Select source account'),
                      items: _accountItems(accounts),
                      validator: (value) {
                        if (value == null) return 'Select a source account';
                        if (value == _toAccountId) {
                          return 'Source and destination must differ';
                        }
                        return null;
                      },
                      onChanged: (value) =>
                          setState(() => _fromAccountId = value),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: _toAccountId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'To Account',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance),
                      ),
                      hint: const Text('Select destination account'),
                      items: _accountItems(accounts),
                      validator: (value) {
                        if (value == null) {
                          return 'Select a destination account';
                        }
                        if (value == _fromAccountId) {
                          return 'Source and destination must differ';
                        }
                        return null;
                      },
                      onChanged: (value) =>
                          setState(() => _toAccountId = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        hintText: '0',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.money),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter an amount';
                        }
                        final parsed =
                            double.tryParse(value.replaceAll(',', ''));
                        if (parsed == null || parsed <= 0) {
                          return 'Amount must be greater than zero';
                        }
                        return null;
                      },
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
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _transferDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _transferDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Transfer Date',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          '${_transferDate.day}/${_transferDate.month}/${_transferDate.year}',
                        ),
                      ),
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
              child: CustomButton(
                text: 'Record Transfer',
                onPressed: _save,
                icon: Icons.swap_horiz,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/widgets/widgets.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/currency/exchange_rate_service.dart';
import '../../../categories/data/category_tag_service.dart';
import '../../../categories/presentation/widgets/transaction_fields.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

class AddIncomeSheet extends ConsumerStatefulWidget {
  final IncomeData? incomeToEdit;

  const AddIncomeSheet({super.key, this.incomeToEdit});

  @override
  ConsumerState<AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends ConsumerState<AddIncomeSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _accountRefController = TextEditingController();
  final _transactionRefController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  // Persisted category value: enum name for seeded rows, custom name for v10
  // categories. The enum fallback is used when the table is empty/inactive.
  String _selectedTypeName = IncomeType.salary.name;
  Set<String> _selectedTags = <String>{};
  IncomeStatus _selectedStatus = IncomeStatus.received;
  PaymentMedium _selectedMedium = PaymentMedium.bankTransfer;
  String _selectedCurrency = baseCurrencyCode;
  int? _selectedAccountId;
  bool _isRecurring = false;
  int? _recurringDay;
  List<String> _receiptPaths = [];
  final ImagePicker _picker = ImagePicker();

  bool get _isEditMode => widget.incomeToEdit != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final income = widget.incomeToEdit!;
      _amountController.text = income.amount.toStringAsFixed(0);
      _descriptionController.text = income.description;
      _accountRefController.text = income.accountReference ?? '';
      _transactionRefController.text = income.transactionReference ?? '';
      _notesController.text = income.notes ?? '';
      _selectedDate = income.dateEarned;
      // Keep a custom v10 category name intact; only enum names are used for
      // the legacy fallback picker.
      _selectedTypeName =
          income.type.isEmpty ? IncomeType.other.name : income.type;
      // TagConverter maps the CSV column to a List<String> in the data class.
      _selectedTags = income.tags.toSet();
      _selectedStatus = IncomeStatus.values.firstWhere(
        (s) => s.name == income.status,
        orElse: () => IncomeStatus.pending,
      );
      _selectedMedium = PaymentMedium.values.firstWhere(
        (m) => m.name == income.medium,
        orElse: () => PaymentMedium.other,
      );
      _selectedAccountId = income.accountId;
      _selectedCurrency = income.currencyCode ?? baseCurrencyCode;
      _isRecurring = income.isRecurring;
      _recurringDay = income.recurringDay;
      _receiptPaths = List.from(income.receiptPaths);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _accountRefController.dispose();
    _transactionRefController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveIncome() async {
    if (!_formKey.currentState!.validate()) return;

    final amountText = _amountController.text.replaceAll(',', '');
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid amount'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final now = DateTime.now();

    try {
      final db = DriftService.instance;
      // Capture the UGX-equivalent at write time. Aggregates read this value
      // instead of converting on read, so a later rate edit never rewrites
      // historical totals. UGX is the identity rate.
      final baseAmount =
          await ExchangeRateService.instance.toBase(amount, _selectedCurrency);

      // CSV tag names and v10 link rows commit together with the parent, so
      // a failure can never leave one of the two representations behind.
      final tagNames = _selectedTags.toList();
      if (_isEditMode) {
        final id = widget.incomeToEdit!.id;
        await db.transaction(() async {
          await db.update(db.incomes).replace(
                IncomeData(
                  id: id,
                  entityId: widget.incomeToEdit!.entityId,
                  dateEarned: _selectedDate,
                  amount: amount,
                  baseAmount: baseAmount,
                  description: _descriptionController.text,
                  type: _selectedTypeName,
                  status: _selectedStatus.name,
                  medium: _selectedMedium.name,
                  accountReference: _accountRefController.text.isEmpty
                      ? null
                      : _accountRefController.text,
                  transactionReference: _transactionRefController.text.isEmpty
                      ? null
                      : _transactionRefController.text,
                  notes: _notesController.text.isEmpty
                      ? null
                      : _notesController.text,
                  tags: tagNames,
                  accountId: _selectedAccountId,
                  currencyCode: _selectedCurrency,
                  isRecurring: _isRecurring,
                  recurringDay: _isRecurring && _recurringDay != null
                      ? _recurringDay
                      : null,
                  recurringFrequency: _isRecurring ? 'monthly' : null,
                  receiptPaths: _receiptPaths,
                  createdAt: widget.incomeToEdit!.createdAt,
                  updatedAt: now,
                ),
              );
          await CategoryTagService.replaceTransactionTags(
            parentKind: CategoryTagService.incomeKind,
            parentId: id,
            tagNames: tagNames,
          );
        });

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleIncome(id);
        }
      } else {
        final income = IncomesCompanion.insert(
          entityId: ref.read(entityContextProvider) != null
              ? drift.Value(ref.read(entityContextProvider)!)
              : const drift.Value.absent(),
          dateEarned: _selectedDate,
          amount: amount,
          baseAmount: drift.Value(baseAmount),
          description: _descriptionController.text,
          type: _selectedTypeName,
          status: _selectedStatus.name,
          medium: _selectedMedium.name,
          accountReference: _accountRefController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_accountRefController.text),
          transactionReference: _transactionRefController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_transactionRefController.text),
          notes: _notesController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_notesController.text),
          tags: tagNames,
          accountId: _selectedAccountId != null
              ? drift.Value(_selectedAccountId)
              : const drift.Value.absent(),
          currencyCode: drift.Value(_selectedCurrency),
          isRecurring: _isRecurring,
          recurringDay: _isRecurring && _recurringDay != null
              ? drift.Value(_recurringDay)
              : const drift.Value.absent(),
          recurringFrequency: _isRecurring
              ? const drift.Value('monthly')
              : const drift.Value.absent(),
          receiptPaths: _receiptPaths,
          createdAt: now,
          updatedAt: now,
        );

        final newId = await db.transaction(() async {
          final insertedId = await db.into(db.incomes).insert(income);
          await CategoryTagService.replaceTransactionTags(
            parentKind: CategoryTagService.incomeKind,
            parentId: insertedId,
            tagNames: tagNames,
          );
          return insertedId;
        });

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleIncome(newId);
        }
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Income updated successfully'
                : 'Income added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteIncome() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Income'),
        content: Text(
            'Are you sure you want to delete "${widget.incomeToEdit!.description}"?'),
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
      await (db.delete(db.incomes)
            ..where((tbl) => tbl.id.equals(widget.incomeToEdit!.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Income deleted successfully')),
        );
      }
    }
  }

  Future<void> _pickReceiptImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() {
        _receiptPaths.add(image.path);
      });
    }
  }

  void _removeReceipt(int index) {
    setState(() {
      _receiptPaths.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final accounts =
        ref.watch(selectableAccountsProvider).value ?? const <AccountData>[];

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg),
          ),
          boxShadow: AppTheme.shadowSubtle,
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            )
                .animate()
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 200))
                .slideY(
                    begin: -0.3,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 300)),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.screenPadding),
              child: Row(
                children: [
                  Container(
                    width: AppTheme.touchTargetMin,
                    height: AppTheme.touchTargetMin,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      _isEditMode ? Icons.edit : Icons.add_circle,
                      color: Colors.green,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _isEditMode ? 'Edit Income' : 'Add Income',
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
            )
                .animate(delay: Duration(milliseconds: reduceMotion ? 0 : 50))
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 250))
                .slideY(
                    begin: -0.2,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 300)),

            const Divider()
                .animate(delay: Duration(milliseconds: reduceMotion ? 0 : 100))
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 200)),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  children: [
                    // Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        hintText: '0',
                        border: const OutlineInputBorder(),
                        prefixText: '$_selectedCurrency ',
                        prefixIcon: const Icon(Icons.money),
                        helperText: 'Amount entered in $_selectedCurrency',
                        helperStyle: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter an amount';
                        }
                        return null;
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 150))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Currency of the entered amount (reports convert to UGX)
                    DropdownButtonFormField<String>(
                      value: _selectedCurrency,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.currency_exchange),
                      ),
                      items: _currencyCodes.map((code) {
                        final info =
                            CurrencyFormatter.supportedCurrencies[code];
                        return DropdownMenuItem<String>(
                          value: code,
                          child: Text(
                            info == null ? code : '$code — ${info.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCurrency = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'e.g., Monthly Salary',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a description';
                        }
                        return null;
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 200))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Date Picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date Earned',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(_formatDate(_selectedDate)),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 250))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Live category list (enum fallback when empty/inactive).
                    CategoryPicker(
                      kind: CategoryTagService.incomeKind,
                      label: 'Income Category',
                      value: _selectedTypeName,
                      onChanged: (choice) =>
                          setState(() => _selectedTypeName = choice.name),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Status Dropdown
                    DropdownButtonFormField<IncomeStatus>(
                      value: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.check_circle),
                      ),
                      items: IncomeStatus.values.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(_formatEnum(status.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedStatus = value);
                        }
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 350))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Payment Medium Dropdown
                    DropdownButtonFormField<PaymentMedium>(
                      value: _selectedMedium,
                      decoration: const InputDecoration(
                        labelText: 'Payment Medium',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.payment),
                      ),
                      items: PaymentMedium.values.map((medium) {
                        return DropdownMenuItem(
                          value: medium,
                          child: Text(_formatEnum(medium.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedMedium = value);
                        }
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 400))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Account Reference
                    TextFormField(
                      controller: _accountRefController,
                      decoration: const InputDecoration(
                        labelText: 'Account Reference (Optional)',
                        hintText: 'e.g., EQB-001',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 450))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Linked account / wallet (optional)
                    DropdownButtonFormField<int?>(
                      value: _selectedAccountId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Account (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance_wallet),
                      ),
                      items: _accountItems(accounts),
                      onChanged: (value) =>
                          setState(() => _selectedAccountId = value),
                    ),
                    const SizedBox(height: 16),

                    // Transaction Reference
                    TextFormField(
                      controller: _transactionRefController,
                      decoration: const InputDecoration(
                        labelText: 'Transaction Reference (Optional)',
                        hintText: 'e.g., SAL-2024-12',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 500))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Recurring Toggle
                    SwitchListTile(
                      title: const Text('Recurring Income'),
                      subtitle:
                          const Text('Enable if this is a recurring payment'),
                      value: _isRecurring,
                      onChanged: (value) {
                        setState(() => _isRecurring = value);
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 550))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    if (_isRecurring) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _recurringDay,
                        decoration: const InputDecoration(
                          labelText: 'Recurring Day',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.event_repeat),
                        ),
                        items:
                            List.generate(28, (index) => index + 1).map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text('Day $day'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _recurringDay = value);
                        },
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 600))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                    ],
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 650))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Cross-cutting tags (v10) — also written as link rows.
                    TagMultiSelect(
                      selected: _selectedTags,
                      onChanged: (tags) => setState(() => _selectedTags = tags),
                    ),
                    const SizedBox(height: 16),

                    // Receipt Attachments
                    Row(
                      children: [
                        const Icon(Icons.receipt, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Receipts (${_receiptPaths.length})',
                          style: theme.textTheme.titleSmall,
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _pickReceiptImage,
                          icon: const Icon(Icons.add_a_photo, size: 18),
                          label: const Text('Add'),
                        ),
                      ],
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 700))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    if (_receiptPaths.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _receiptPaths.length,
                          itemBuilder: (context, index) {
                            return Stack(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      File(_receiptPaths[index]),
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 12,
                                  child: GestureDetector(
                                    onTap: () => _removeReceipt(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Save Button
            Padding(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomButton(
                    text: _isEditMode ? 'Update Income' : 'Save Income',
                    onPressed: _saveIncome,
                    icon: _isEditMode ? Icons.update : Icons.check,
                  )
                      .animate(
                          delay: Duration(milliseconds: reduceMotion ? 0 : 750))
                      .fadeIn(
                          duration:
                              Duration(milliseconds: reduceMotion ? 0 : 300))
                      .slideY(
                          begin: 0.2,
                          end: 0,
                          duration:
                              Duration(milliseconds: reduceMotion ? 0 : 300)),
                  if (_isEditMode) ...[
                    const SizedBox(height: 12),
                    CustomButton(
                      text: 'Delete Income',
                      onPressed: _deleteIncome,
                      icon: Icons.delete,
                      color: Colors.red,
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 800))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.2,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Keep an edited record's currency selectable even if it is no longer in
  /// the standard list, so the dropdown never fails its value assertion.
  List<String> get _currencyCodes {
    final codes = CurrencyFormatter.selectableCurrencyCodes;
    return codes.contains(_selectedCurrency)
        ? codes
        : [...codes, _selectedCurrency];
  }

  /// Includes the currently linked account even if it is no longer in the
  /// selectable list, so an edit never fails a DropdownButton value assertion.
  List<DropdownMenuItem<int?>> _accountItems(List<AccountData> accounts) {
    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('No account')),
      ...accounts.map(
        (account) => DropdownMenuItem<int?>(
          value: account.id,
          child: Text(
            '${account.name} (${account.currencyCode})',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (_selectedAccountId != null &&
        !accounts.any((account) => account.id == _selectedAccountId)) {
      items.add(DropdownMenuItem<int?>(
        value: _selectedAccountId,
        child: Text('Account #$_selectedAccountId'),
      ));
    }
    return items;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatEnum(String enumName) {
    // Convert camelCase to Title Case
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

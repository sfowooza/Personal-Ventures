import 'package:flutter/material.dart';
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
import '../../../../services/budget_tracker_service.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/currency/exchange_rate_service.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

class AddExpenseSheet extends ConsumerStatefulWidget {
  final ExpenseData? expenseToEdit;

  const AddExpenseSheet({super.key, this.expenseToEdit});

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _vendorController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  ExpenseCategory _selectedCategory = ExpenseCategory.other;
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  String _selectedCurrency = baseCurrencyCode;
  int? _selectedAccountId;
  String? _selectedSubcategory;
  bool _isPlanned = false;
  bool _isRecurring = false;
  int? _recurringDay;
  List<String> _receiptPaths = [];
  final ImagePicker _picker = ImagePicker();

  bool get _isEditMode => widget.expenseToEdit != null;

  final Map<ExpenseCategory, List<String>> _subcategories = {
    ExpenseCategory.family: [
      'Rent',
      'Utilities',
      'Maintenance',
      'Furniture',
      'Other'
    ],
    ExpenseCategory.personal: ['Clothing', 'Grooming', 'Health', 'Other'],
    ExpenseCategory.business: [
      'Office Supplies',
      'Travel',
      'Marketing',
      'Other'
    ],
    ExpenseCategory.education: ['Tuition', 'Books', 'Courses', 'Other'],
    ExpenseCategory.healthcare: ['Doctor', 'Medicine', 'Insurance', 'Other'],
    ExpenseCategory.transport: [
      'Fuel',
      'Public Transport',
      'Maintenance',
      'Other'
    ],
    ExpenseCategory.utilities: [
      'Electricity',
      'Water',
      'Internet',
      'Phone',
      'Other'
    ],
    ExpenseCategory.food: ['Groceries', 'Dining Out', 'Snacks', 'Other'],
    ExpenseCategory.entertainment: ['Movies', 'Games', 'Events', 'Other'],
    ExpenseCategory.shopping: ['Electronics', 'Clothing', 'Home', 'Other'],
    ExpenseCategory.investment: ['Stocks', 'Crypto', 'Real Estate', 'Other'],
    ExpenseCategory.charity: ['Donations', 'Sponsorships', 'Other'],
    ExpenseCategory.taxes: ['Income Tax', 'Property Tax', 'Other'],
    ExpenseCategory.insurance: ['Health', 'Life', 'Vehicle', 'Other'],
    ExpenseCategory.debt: ['Loan Payment', 'Credit Card', 'Other'],
    ExpenseCategory.other: ['Other'],
  };

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final expense = widget.expenseToEdit!;
      _amountController.text = expense.amount.toStringAsFixed(0);
      _descriptionController.text = expense.description;
      _vendorController.text = expense.vendor ?? '';
      _locationController.text = expense.location ?? '';
      _notesController.text = expense.notes ?? '';
      _selectedDate = expense.dateSpent;
      _selectedCategory = ExpenseCategory.values.firstWhere(
        (c) => c.name == expense.category,
        orElse: () => ExpenseCategory.other,
      );
      _selectedMethod = PaymentMethod.values.firstWhere(
        (m) => m.name == expense.method,
        orElse: () => PaymentMethod.other,
      );
      _selectedAccountId = expense.accountId;
      _selectedCurrency = expense.currencyCode ?? baseCurrencyCode;
      _selectedSubcategory = expense.subcategory;
      _isPlanned = expense.isPlanned;
      _isRecurring = expense.isRecurring;
      _recurringDay = expense.recurringDay;
      _receiptPaths = List.from(expense.receiptPaths);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _vendorController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveExpense() async {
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

      if (_isEditMode) {
        await db.update(db.expenses).replace(
              ExpenseData(
                id: widget.expenseToEdit!.id,
                entityId: widget.expenseToEdit!.entityId,
                dateSpent: _selectedDate,
                amount: amount,
                baseAmount: baseAmount,
                description: _descriptionController.text,
                category: _selectedCategory.name,
                subcategory: _selectedSubcategory,
                method: _selectedMethod.name,
                vendor: _vendorController.text.isEmpty
                    ? null
                    : _vendorController.text,
                location: _locationController.text.isEmpty
                    ? null
                    : _locationController.text,
                notes: _notesController.text.isEmpty
                    ? null
                    : _notesController.text,
                tags: [],
                accountId: _selectedAccountId,
                currencyCode: _selectedCurrency,
                isPlanned: _isPlanned,
                budgetId: widget.expenseToEdit!.budgetId,
                isRecurring: _isRecurring,
                recurringDay: _isRecurring && _recurringDay != null
                    ? _recurringDay
                    : null,
                recurringFrequency: _isRecurring ? 'monthly' : null,
                receiptPaths: _receiptPaths,
                createdAt: widget.expenseToEdit!.createdAt,
                updatedAt: now,
              ),
            );

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleExpense(widget.expenseToEdit!.id);
        }
      } else {
        final expense = ExpensesCompanion.insert(
          entityId: ref.read(entityContextProvider) != null
              ? drift.Value(ref.read(entityContextProvider)!)
              : const drift.Value.absent(),
          dateSpent: _selectedDate,
          amount: amount,
          baseAmount: drift.Value(baseAmount),
          description: _descriptionController.text,
          category: _selectedCategory.name,
          subcategory: _selectedSubcategory != null
              ? drift.Value(_selectedSubcategory)
              : const drift.Value.absent(),
          method: _selectedMethod.name,
          vendor: _vendorController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_vendorController.text),
          location: _locationController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_locationController.text),
          notes: _notesController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_notesController.text),
          tags: [],
          accountId: _selectedAccountId != null
              ? drift.Value(_selectedAccountId)
              : const drift.Value.absent(),
          currencyCode: drift.Value(_selectedCurrency),
          isPlanned: _isPlanned,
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

        final newId = await db.into(db.expenses).insert(expense);

        await BudgetTrackerService.trackExpense(
            db, _selectedCategory.name, amount);

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleExpense(newId);
        }
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Expense updated successfully'
                : 'Expense added successfully'),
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

  Future<void> _deleteExpense() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text(
            'Are you sure you want to delete "${widget.expenseToEdit!.description}"?'),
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
      await (db.delete(db.expenses)
            ..where((tbl) => tbl.id.equals(widget.expenseToEdit!.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense deleted successfully')),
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
    final theme = Theme.of(context);
    final accounts =
        ref.watch(selectableAccountsProvider).value ?? const <AccountData>[];

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.surface,
              theme.colorScheme.surfaceContainerLowest,
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, -5),
            ),
          ],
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
            ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.3, end: 0),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Icon(
                    _isEditMode ? Icons.edit : Icons.remove_circle,
                    color: Colors.red,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _isEditMode ? 'Edit Expense' : 'Add Expense',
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
                .animate(delay: 50.ms)
                .fadeIn(duration: 250.ms)
                .slideY(begin: -0.2, end: 0),

            const Divider().animate(delay: 100.ms).fadeIn(duration: 200.ms),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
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
                        .animate(delay: 150.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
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
                        hintText: 'e.g., Grocery Shopping',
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
                        .animate(delay: 200.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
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
                          labelText: 'Date Spent',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(_formatDate(_selectedDate)),
                      ),
                    )
                        .animate(delay: 250.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),

                    // Category Dropdown
                    DropdownButtonFormField<ExpenseCategory>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: ExpenseCategory.values.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(_formatEnum(category.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategory = value;
                            _selectedSubcategory = null;
                          });
                        }
                      },
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),

                    // Subcategory Dropdown (if available)
                    if (_subcategories[_selectedCategory] != null &&
                        _subcategories[_selectedCategory]!.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: _selectedSubcategory,
                        decoration: const InputDecoration(
                          labelText: 'Subcategory',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.subdirectory_arrow_right),
                        ),
                        items: _subcategories[_selectedCategory]!
                            .map((subcategory) {
                          return DropdownMenuItem(
                            value: subcategory,
                            child: Text(subcategory),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedSubcategory = value);
                        },
                      )
                          .animate(delay: 350.ms)
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.1, end: 0),
                    if (_subcategories[_selectedCategory] != null &&
                        _subcategories[_selectedCategory]!.isNotEmpty)
                      const SizedBox(height: 16),

                    // Payment Method Dropdown
                    DropdownButtonFormField<PaymentMethod>(
                      value: _selectedMethod,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.payment),
                      ),
                      items: PaymentMethod.values.map((method) {
                        return DropdownMenuItem(
                          value: method,
                          child: Text(_formatEnum(method.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedMethod = value);
                        }
                      },
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),

                    // Vendor
                    TextFormField(
                      controller: _vendorController,
                      decoration: const InputDecoration(
                        labelText: 'Vendor (Optional)',
                        hintText: 'e.g., Shoprite',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                    )
                        .animate(delay: 450.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),

                    // Location
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location (Optional)',
                        hintText: 'e.g., Acacia Mall',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 16),

                    // Planned Toggle
                    SwitchListTile(
                      title: const Text('Planned Expense'),
                      subtitle:
                          const Text('Enable if this was a budgeted expense'),
                      value: _isPlanned,
                      onChanged: (value) {
                        setState(() => _isPlanned = value);
                      },
                    )
                        .animate(delay: 550.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 8),

                    // Recurring Toggle
                    SwitchListTile(
                      title: const Text('Recurring Expense'),
                      subtitle:
                          const Text('Enable if this is a recurring payment'),
                      value: _isRecurring,
                      onChanged: (value) {
                        setState(() => _isRecurring = value);
                      },
                    )
                        .animate(delay: 600.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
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
                          .animate(delay: 650.ms)
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.1, end: 0),
                    ],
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
                        .animate(delay: 700.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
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
                        .animate(delay: 750.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.1, end: 0),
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
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GradientButton(
                    text: _isEditMode ? 'Update Expense' : 'Save Expense',
                    onPressed: _saveExpense,
                    icon: _isEditMode ? Icons.update : Icons.check,
                    gradientColors: [
                      theme.colorScheme.error,
                      theme.colorScheme.error.withOpacity(0.8),
                    ],
                  )
                      .animate(delay: 800.ms)
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.2, end: 0),
                  if (_isEditMode) ...[
                    const SizedBox(height: 12),
                    GradientButton(
                      text: 'Delete Expense',
                      onPressed: _deleteExpense,
                      icon: Icons.delete,
                      gradientColors: [Colors.red, Colors.red.withOpacity(0.8)],
                    )
                        .animate(delay: 850.ms)
                        .fadeIn(duration: 300.ms)
                        .slideY(begin: 0.2, end: 0),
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

  /// Keeps the currently linked account selectable even if it was removed
  /// from the accounts list, avoiding a DropdownButton value assertion.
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

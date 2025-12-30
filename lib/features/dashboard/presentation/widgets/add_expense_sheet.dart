import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({super.key});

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
  String? _selectedSubcategory;
  bool _isPlanned = false;
  bool _isRecurring = false;
  int? _recurringDay;

  final Map<ExpenseCategory, List<String>> _subcategories = {
    ExpenseCategory.family: ['Rent', 'Utilities', 'Maintenance', 'Furniture', 'Other'],
    ExpenseCategory.personal: ['Clothing', 'Grooming', 'Health', 'Other'],
    ExpenseCategory.business: ['Office Supplies', 'Travel', 'Marketing', 'Other'],
    ExpenseCategory.education: ['Tuition', 'Books', 'Courses', 'Other'],
    ExpenseCategory.healthcare: ['Doctor', 'Medicine', 'Insurance', 'Other'],
    ExpenseCategory.transport: ['Fuel', 'Public Transport', 'Maintenance', 'Other'],
    ExpenseCategory.utilities: ['Electricity', 'Water', 'Internet', 'Phone', 'Other'],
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

    // Check if amount has valid value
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
    final expense = ExpensesCompanion.insert(
      dateSpent: _selectedDate,
      amount: amount,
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
      isPlanned: _isPlanned,
      isRecurring: _isRecurring,
      recurringDay: _isRecurring && _recurringDay != null
          ? drift.Value(_recurringDay)
          : const drift.Value.absent(),
      recurringFrequency: _isRecurring ? const drift.Value('monthly') : const drift.Value.absent(),
      receiptPaths: [],
      createdAt: now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;
      await db.into(db.expenses).insert(expense);

      // Refresh dashboard to update UI
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expense added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding expense: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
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
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Icon(Icons.remove_circle, color: Colors.red),
                const SizedBox(width: 12),
                Text(
                  'Add Expense',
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
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount (UGX)',
                      prefixText: 'UGX ',
                      hintText: '0',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter an amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'e.g., Grocery Shopping',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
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
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(_formatDate(_selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category Dropdown
                  DropdownButtonFormField<ExpenseCategory>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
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
                  ),
                  const SizedBox(height: 16),

                  // Subcategory Dropdown (if available)
                  if (_subcategories[_selectedCategory] != null &&
                      _subcategories[_selectedCategory]!.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: _selectedSubcategory,
                      decoration: const InputDecoration(
                        labelText: 'Subcategory',
                      ),
                      items: _subcategories[_selectedCategory]!.map((subcategory) {
                        return DropdownMenuItem(
                          value: subcategory,
                          child: Text(subcategory),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedSubcategory = value);
                      },
                    ),
                  if (_subcategories[_selectedCategory] != null &&
                      _subcategories[_selectedCategory]!.isNotEmpty)
                    const SizedBox(height: 16),

                  // Payment Method Dropdown
                  DropdownButtonFormField<PaymentMethod>(
                    value: _selectedMethod,
                    decoration: const InputDecoration(
                      labelText: 'Payment Method',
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
                  ),
                  const SizedBox(height: 16),

                  // Vendor
                  TextFormField(
                    controller: _vendorController,
                    decoration: const InputDecoration(
                      labelText: 'Vendor (Optional)',
                      hintText: 'e.g., Shoprite',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Location
                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Location (Optional)',
                      hintText: 'e.g., Acacia Mall',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Planned Toggle
                  SwitchListTile(
                    title: const Text('Planned Expense'),
                    subtitle: const Text('Enable if this was a budgeted expense'),
                    value: _isPlanned,
                    onChanged: (value) {
                      setState(() => _isPlanned = value);
                    },
                  ),
                  const SizedBox(height: 8),

                  // Recurring Toggle
                  SwitchListTile(
                    title: const Text('Recurring Expense'),
                    subtitle: const Text('Enable if this is a recurring payment'),
                    value: _isRecurring,
                    onChanged: (value) {
                      setState(() => _isRecurring = value);
                    },
                  ),
                  if (_isRecurring) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: _recurringDay,
                      decoration: const InputDecoration(
                        labelText: 'Recurring Day',
                      ),
                      items: List.generate(28, (index) => index + 1).map((day) {
                        return DropdownMenuItem(
                          value: day,
                          child: Text('Day $day'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _recurringDay = value);
                      },
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Notes
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Save Button
          Padding(
            padding: const EdgeInsets.all(24),
            child: CustomButton(
              text: 'Save Expense',
              onPressed: _saveExpense,
              icon: Icons.check,
            ),
          ),
        ],
      ),
    );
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
    return result.split(' ')
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

class _ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final digits = newValue.text.replaceAll(',', '');
    final formatted = int.tryParse(digits)?.toString() ?? digits;

    final buffer = StringBuffer();
    for (int i = 0; i < formatted.length; i++) {
      if (i > 0 && (formatted.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(formatted[i]);
    }

    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';

class AddIncomeSheet extends ConsumerStatefulWidget {
  const AddIncomeSheet({super.key});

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
  IncomeType _selectedType = IncomeType.salary;
  IncomeStatus _selectedStatus = IncomeStatus.received;
  PaymentMedium _selectedMedium = PaymentMedium.bankTransfer;
  bool _isRecurring = false;
  int? _recurringDay;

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

    try {
      final db = DriftService.instance;
      await db.into(db.incomes).insert(
        IncomesCompanion.insert(
          dateEarned: _selectedDate,
          amount: amount,
          description: _descriptionController.text,
          type: _selectedType.name,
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
          tags: const [],
          isRecurring: _isRecurring,
          recurringDay: _isRecurring && _recurringDay != null
              ? drift.Value(_recurringDay)
              : const drift.Value.absent(),
          recurringFrequency: _isRecurring ? const drift.Value('monthly') : const drift.Value.absent(),
          receiptPaths: const [],
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Refresh dashboard to update UI
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Income added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding income: $e'),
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
                Icon(
                  Icons.add_circle,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Add Income',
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
                      ThousandsSeparatorInputFormatter(),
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
                      hintText: 'e.g., Monthly Salary',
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
                        labelText: 'Date Earned',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(_formatDate(_selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Income Type Dropdown
                  DropdownButtonFormField<IncomeType>(
                    value: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Income Type',
                    ),
                    items: IncomeType.values.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(_formatEnum(type.name)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Status Dropdown
                  DropdownButtonFormField<IncomeStatus>(
                    value: _selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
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
                  ),
                  const SizedBox(height: 16),

                  // Payment Medium Dropdown
                  DropdownButtonFormField<PaymentMedium>(
                    value: _selectedMedium,
                    decoration: const InputDecoration(
                      labelText: 'Payment Medium',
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
                  ),
                  const SizedBox(height: 16),

                  // Account Reference
                  TextFormField(
                    controller: _accountRefController,
                    decoration: const InputDecoration(
                      labelText: 'Account Reference (Optional)',
                      hintText: 'e.g., EQB-001',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Transaction Reference
                  TextFormField(
                    controller: _transactionRefController,
                    decoration: const InputDecoration(
                      labelText: 'Transaction Reference (Optional)',
                      hintText: 'e.g., SAL-2024-12',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Recurring Toggle
                  SwitchListTile(
                    title: const Text('Recurring Income'),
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
              text: 'Save Income',
              onPressed: _saveIncome,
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
    return result.split(' ')
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

// Thousands separator formatter
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final digits = newValue.text.replaceAll(',', '');
    final formatted = int.tryParse(digits)?.toString() ?? digits;

    // Add commas as thousands separator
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

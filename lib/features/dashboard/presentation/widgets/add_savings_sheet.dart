import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../core/constants/enums.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';

class AddSavingsSheet extends ConsumerStatefulWidget {
  const AddSavingsSheet({super.key});

  @override
  ConsumerState<AddSavingsSheet> createState() => _AddSavingsSheetState();
}

class _AddSavingsSheetState extends ConsumerState<AddSavingsSheet> {
  final _formKey = GlobalKey<FormState>();
  final _accountNameController = TextEditingController();
  final _currentBalanceController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _institutionController = TextEditingController();
  final _interestRateController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _openingDate = DateTime.now();
  DateTime? _maturityDate;
  SavingsType _selectedType = SavingsType.fixedDeposit;
  SavingsStatus _selectedStatus = SavingsStatus.active;
  String? _selectedInterestFrequency;

  @override
  void dispose() {
    _accountNameController.dispose();
    _currentBalanceController.dispose();
    _targetAmountController.dispose();
    _accountNumberController.dispose();
    _institutionController.dispose();
    _interestRateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveSavings() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final savings = SavingsAccountsCompanion.insert(
      accountName: _accountNameController.text,
      type: _selectedType.name,
      accountNumber: _accountNumberController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_accountNumberController.text),
      institution: _institutionController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_institutionController.text),
      currentBalance: double.parse(_currentBalanceController.text.replaceAll(',', '')),
      targetAmount: _targetAmountController.text.isEmpty
          ? 0.0
          : double.parse(_targetAmountController.text.replaceAll(',', '')),
      interestRate: _interestRateController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(double.tryParse(_interestRateController.text) ?? 0.0),
      interestFrequency: _selectedInterestFrequency != null
          ? drift.Value(_selectedInterestFrequency!)
          : const drift.Value.absent(),
      openingDate: _openingDate,
      maturityDate: _maturityDate != null ? drift.Value(_maturityDate!) : const drift.Value.absent(),
      status: drift.Value(_selectedStatus.name),
      isActive: true,
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      createdAt: now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;
      await db.into(db.savingsAccounts).insert(savings);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Savings account added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding savings: $e')),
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
                  Icons.savings,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Add Savings Account',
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
                  // Account Name
                  TextFormField(
                    controller: _accountNameController,
                    decoration: const InputDecoration(
                      labelText: 'Account Name',
                      hintText: 'e.g., Emergency Fund',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter account name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Current Balance
                  TextFormField(
                    controller: _currentBalanceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Current Balance (UGX)',
                      prefixText: 'UGX ',
                      hintText: '0',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter current balance';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Target Amount
                  TextFormField(
                    controller: _targetAmountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Target Amount (UGX) - Optional',
                      prefixText: 'UGX ',
                      hintText: '0',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Opening Date Picker
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _openingDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() => _openingDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Opening Date',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(_formatDate(_openingDate)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Maturity Date Picker
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _maturityDate ?? DateTime.now().add(const Duration(days: 365)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() => _maturityDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Maturity Date (Optional)',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(_maturityDate != null ? _formatDate(_maturityDate!) : 'Select date'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Savings Type Dropdown
                  DropdownButtonFormField<SavingsType>(
                    value: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Account Type',
                    ),
                    items: SavingsType.values.map((type) {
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
                  DropdownButtonFormField<SavingsStatus>(
                    value: _selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                    ),
                    items: SavingsStatus.values.map((status) {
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

                  // Institution
                  TextFormField(
                    controller: _institutionController,
                    decoration: const InputDecoration(
                      labelText: 'Institution (Optional)',
                      hintText: 'e.g., Equity Bank',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Account Number
                  TextFormField(
                    controller: _accountNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Account Number (Optional)',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interest Rate
                  TextFormField(
                    controller: _interestRateController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Interest Rate % (Optional)',
                      suffixText: '%',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interest Frequency
                  if (_interestRateController.text.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: _selectedInterestFrequency,
                      decoration: const InputDecoration(
                        labelText: 'Interest Frequency',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                        DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                        DropdownMenuItem(value: 'quarterly', child: Text('Quarterly')),
                        DropdownMenuItem(value: 'annually', child: Text('Annually')),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedInterestFrequency = value);
                      },
                    ),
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
              text: 'Save Account',
              onPressed: _saveSavings,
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

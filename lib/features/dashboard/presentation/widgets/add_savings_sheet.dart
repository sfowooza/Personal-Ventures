import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';

class AddSavingsSheet extends ConsumerStatefulWidget {
  final SavingsAccountData? savings;

  const AddSavingsSheet({super.key, this.savings});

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
  void initState() {
    super.initState();
    if (widget.savings != null) {
      _initializeFromSavings(widget.savings!);
    }
  }

  void _initializeFromSavings(SavingsAccountData savings) {
    _accountNameController.text = savings.accountName;
    _currentBalanceController.text = savings.currentBalance.toString();
    _targetAmountController.text = savings.targetAmount.toString();
    _accountNumberController.text = savings.accountNumber ?? '';
    _institutionController.text = savings.institution ?? '';
    _interestRateController.text = savings.interestRate?.toString() ?? '';
    _notesController.text = savings.notes ?? '';
    _openingDate = savings.openingDate;
    _maturityDate = savings.maturityDate;
    _selectedType = SavingsType.values.firstWhere(
      (e) => e.name == savings.type,
      orElse: () => SavingsType.other,
    );
    _selectedStatus = SavingsStatus.values.firstWhere(
      (e) => e.name == savings.status,
      orElse: () => SavingsStatus.active,
    );
    if (savings.interestFrequency != null) {
      _selectedInterestFrequency = savings.interestFrequency;
    }
  }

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
    final amount = double.parse(_currentBalanceController.text.replaceAll(',', ''));
    final targetAmount = _targetAmountController.text.isEmpty
        ? 0.0
        : double.parse(_targetAmountController.text.replaceAll(',', ''));

    final savings = SavingsAccountsCompanion.insert(
      accountName: _accountNameController.text,
      type: _selectedType.name,
      accountNumber: _accountNumberController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_accountNumberController.text),
      institution: _institutionController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_institutionController.text),
      currentBalance: amount,
      targetAmount: targetAmount,
      interestRate: _interestRateController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(double.tryParse(_interestRateController.text) ?? 0.0),
      interestFrequency: _selectedInterestFrequency != null
          ? drift.Value(_selectedInterestFrequency!)
          : const drift.Value.absent(),
      openingDate: _openingDate,
      maturityDate: _maturityDate != null ? drift.Value(_maturityDate!) : const drift.Value.absent(),
      status: drift.Value(_selectedStatus.name),
      isActive: _selectedStatus == SavingsStatus.active,
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      createdAt: widget.savings?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;

      if (widget.savings == null) {
        await db.into(db.savingsAccounts).insert(savings);
      } else {
        await db.update(db.savingsAccounts).replace(
          SavingsAccountData(
            id: widget.savings!.id,
            accountName: _accountNameController.text,
            type: _selectedType.name,
            accountNumber: _accountNumberController.text.isEmpty ? null : _accountNumberController.text,
            institution: _institutionController.text.isEmpty ? null : _institutionController.text,
            currentBalance: amount,
            targetAmount: targetAmount,
            interestRate: _interestRateController.text.isEmpty ? null : double.tryParse(_interestRateController.text),
            interestFrequency: _selectedInterestFrequency,
            openingDate: _openingDate,
            maturityDate: _maturityDate,
            status: _selectedStatus.name,
            isActive: _selectedStatus == SavingsStatus.active,
            notes: _notesController.text.isEmpty ? null : _notesController.text,
            createdAt: widget.savings!.createdAt,
            updatedAt: now,
          ),
        );
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshSavings(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.savings == null ? 'Savings account added successfully' : 'Savings account updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving savings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteSavings() async {
    if (widget.savings == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Savings Account'),
        content: const Text('Are you sure you want to delete this savings account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final db = DriftService.instance;
      await (db.delete(db.savingsAccounts)..where((tbl) => tbl.id.equals(widget.savings!.id))).go();

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshSavings(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Savings account deleted'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting savings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.savings != null;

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
                  isEditing ? 'Edit Savings Account' : 'Add Savings Account',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    color: Colors.red,
                    onPressed: _deleteSavings,
                    tooltip: 'Delete',
                  ),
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
                    decoration: InputDecoration(
                      labelText: 'Account Name',
                      hintText: 'e.g., Emergency Fund',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.account_balance_wallet),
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
                    decoration: InputDecoration(
                      labelText: 'Current Balance',
                      hintText: '0',
                      border: const OutlineInputBorder(),
                      prefixText: 'UGX ',
                      prefixIcon: const Icon(Icons.money),
                      helperText: 'Amount in Ugandan Shillings (UGX)',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
                    decoration: InputDecoration(
                      labelText: 'Target Amount (Optional)',
                      hintText: '0',
                      border: const OutlineInputBorder(),
                      prefixText: 'UGX ',
                      prefixIcon: const Icon(Icons.flag),
                      helperText: 'Savings goal amount in Ugandan Shillings (UGX)',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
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
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.event),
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
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category),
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
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.check_circle),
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
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.business),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Account Number
                  TextFormField(
                    controller: _accountNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Account Number (Optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.numbers),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interest Rate
                  TextFormField(
                    controller: _interestRateController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Interest Rate % (Optional)',
                      border: const OutlineInputBorder(),
                      suffixText: '%',
                      prefixIcon: const Icon(Icons.percent),
                      helperText: 'Annual interest rate as a percentage (e.g., 5.5 for 5.5%)',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interest Frequency
                  if (_interestRateController.text.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: _selectedInterestFrequency,
                      decoration: const InputDecoration(
                        labelText: 'Interest Frequency',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.schedule),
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
                  if (_interestRateController.text.isNotEmpty) const SizedBox(height: 16),

                  // Notes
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

          // Save Button
          Padding(
            padding: const EdgeInsets.all(24),
            child: CustomButton(
              text: isEditing ? 'Update Account' : 'Save Account',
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

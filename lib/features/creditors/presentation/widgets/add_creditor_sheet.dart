import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';

class AddCreditorSheet extends ConsumerStatefulWidget {
  final CreditorData? creditor;

  const AddCreditorSheet({super.key, this.creditor});

  @override
  ConsumerState<AddCreditorSheet> createState() => _AddCreditorSheetState();
}

class _AddCreditorSheetState extends ConsumerState<AddCreditorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _paidController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _interestRateController = TextEditingController();

  DateTime? _dueDate;
  DateTime? _borrowDate;
  String? _interestType;
  DebtStatus _status = DebtStatus.active;

  final List<String> _interestTypes = [
    'simple',
    'compound',
    'flat',
    'reducing_balance',
  ];

  @override
  void initState() {
    super.initState();
    _borrowDate = DateTime.now();
    if (widget.creditor != null) {
      _nameController.text = widget.creditor!.name;
      _amountController.text = widget.creditor!.amountOwed.toString();
      _paidController.text = widget.creditor!.amountPaid.toString();
      _contactController.text = widget.creditor!.contactInfo ?? '';
      _descriptionController.text = widget.creditor!.description ?? '';
      _notesController.text = widget.creditor!.notes ?? '';
      _dueDate = widget.creditor!.dueDate;
      _borrowDate = widget.creditor!.borrowDate;
      _interestType = widget.creditor!.interestType;
      if (widget.creditor!.interestRate != null) {
        _interestRateController.text = widget.creditor!.interestRate!.toString();
      }
      _status = widget.creditor!.status == 'paid' ? DebtStatus.paid : DebtStatus.active;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _paidController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _interestRateController.dispose();
    super.dispose();
  }

  Future<void> _saveCreditor() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();

    // Parse amount with thousands separator handling
    final amountText = _amountController.text.replaceAll(',', '');
    final amountOwed = double.tryParse(amountText);
    if (amountOwed == null || amountOwed <= 0) {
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

    // Parse amount paid with thousands separator handling
    final paidText = _paidController.text.replaceAll(',', '');
    final amountPaid = paidText.isEmpty ? 0.0 : (double.tryParse(paidText) ?? 0.0);

    final interestRate = _interestRateController.text.isEmpty
        ? null
        : double.tryParse(_interestRateController.text);

    final creditor = CreditorsCompanion.insert(
      name: _nameController.text,
      amountOwed: amountOwed,
      amountPaid: amountPaid,
      borrowDate: _borrowDate ?? now,
      dueDate: _dueDate != null ? drift.Value(_dueDate!) : const drift.Value.absent(),
      interestRate: interestRate != null ? drift.Value(interestRate) : const drift.Value.absent(),
      interestType: _interestType != null ? drift.Value(_interestType!) : const drift.Value.absent(),
      contactInfo: _contactController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_contactController.text),
      description: _descriptionController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_descriptionController.text),
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      documents: const [],
      status: _status.name,
      createdAt: widget.creditor?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;

      if (widget.creditor == null) {
        await db.into(db.creditors).insert(creditor);
      } else {
        await db.update(db.creditors).replace(
          CreditorData(
            id: widget.creditor!.id,
            name: _nameController.text,
            amountOwed: amountOwed,
            amountPaid: amountPaid,
            borrowDate: _borrowDate ?? widget.creditor!.borrowDate,
            dueDate: _dueDate,
            interestRate: interestRate,
            interestType: _interestType,
            contactInfo: _contactController.text.isEmpty ? null : _contactController.text,
            description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
            notes: _notesController.text.isEmpty ? null : _notesController.text,
            documents: widget.creditor!.documents,
            status: _status.name,
            createdAt: widget.creditor!.createdAt,
            updatedAt: now,
          ),
        );
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.creditor == null ? 'Debt added successfully' : 'Debt updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving debt: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.creditor != null;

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
                  Icons.account_balance_wallet,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  isEditing ? 'Edit Debt' : 'Add New Debt',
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
                  // Creditor Name
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Creditor Name *',
                      hintText: 'e.g., John Doe, Bank Name',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter creditor name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Amount Owed
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount Owed *',
                      prefixText: 'UGX ',
                      hintText: '0',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Amount Paid (for editing)
                  TextFormField(
                    controller: _paidController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount Paid (Optional)',
                      prefixText: 'UGX ',
                      hintText: '0',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Due Date Picker
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) {
                        setState(() => _dueDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Due Date',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        _dueDate != null
                            ? DateFormat('MMMM d, yyyy').format(_dueDate!)
                            : 'Select due date',
                      ),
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
                      hintText: 'e.g., 5.5',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interest Type Dropdown (show if interest rate is entered)
                  if (_interestRateController.text.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: _interestType,
                      decoration: const InputDecoration(
                        labelText: 'Interest Type',
                      ),
                      items: _interestTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(_formatInterestType(type)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _interestType = value);
                      },
                    ),
                  if (_interestRateController.text.isNotEmpty) const SizedBox(height: 16),

                  // Contact Info
                  TextFormField(
                    controller: _contactController,
                    decoration: const InputDecoration(
                      labelText: 'Contact Information (Optional)',
                      hintText: 'Phone number or email',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description (Optional)',
                      hintText: 'What is this debt for?',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Notes
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Additional Notes (Optional)',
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
              text: isEditing ? 'Update Debt' : 'Add Debt',
              onPressed: _saveCreditor,
              icon: Icons.check,
            ),
          ),
        ],
      ),
    );
  }

  String _formatInterestType(String type) {
    return type.split('_').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }
}

enum DebtStatus { active, paid }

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

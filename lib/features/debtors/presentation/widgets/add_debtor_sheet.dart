import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';

class AddDebtorSheet extends ConsumerStatefulWidget {
  final DebtorData? debtor;

  const AddDebtorSheet({super.key, this.debtor});

  @override
  ConsumerState<AddDebtorSheet> createState() => _AddDebtorSheetState();
}

class _AddDebtorSheetState extends ConsumerState<AddDebtorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _repaidController = TextEditingController();
  final _contactController = TextEditingController();
  final _collateralController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _lentDate;
  DateTime? _repaymentDate;
  DebtorStatus _status = DebtorStatus.active;

  @override
  void initState() {
    super.initState();
    _lentDate = DateTime.now();
    if (widget.debtor != null) {
      _nameController.text = widget.debtor!.name;
      _amountController.text = widget.debtor!.amountOwed.toString();
      _repaidController.text = widget.debtor!.amountRepaid.toString();
      _contactController.text = widget.debtor!.contactInfo ?? '';
      _collateralController.text = widget.debtor!.collateral ?? '';
      _descriptionController.text = widget.debtor!.description ?? '';
      _notesController.text = widget.debtor!.notes ?? '';
      _lentDate = widget.debtor!.lentDate;
      _repaymentDate = widget.debtor!.repaymentDate;
      _status = widget.debtor!.status == 'paid' ? DebtorStatus.paid : DebtorStatus.active;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _repaidController.dispose();
    _contactController.dispose();
    _collateralController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveDebtor() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final amountOwed = double.parse(_amountController.text);
    final amountRepaid = _repaidController.text.isEmpty
        ? 0.0
        : double.parse(_repaidController.text);

    final debtor = DebtorsCompanion.insert(
      name: _nameController.text,
      amountOwed: amountOwed,
      amountRepaid: amountRepaid,
      lentDate: _lentDate ?? now,
      repaymentDate: _repaymentDate != null ? drift.Value(_repaymentDate!) : const drift.Value.absent(),
      contactInfo: _contactController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_contactController.text),
      collateral: _collateralController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_collateralController.text),
      description: _descriptionController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_descriptionController.text),
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      documents: const [],
      status: _status.name,
      createdAt: widget.debtor?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;

      if (widget.debtor == null) {
        await db.into(db.debtors).insert(debtor);
      } else {
        await db.update(db.debtors).replace(
          DebtorData(
            id: widget.debtor!.id,
            name: _nameController.text,
            amountOwed: amountOwed,
            amountRepaid: amountRepaid,
            lentDate: _lentDate ?? widget.debtor!.lentDate,
            repaymentDate: _repaymentDate,
            contactInfo: _contactController.text.isEmpty ? null : _contactController.text,
            collateral: _collateralController.text.isEmpty ? null : _collateralController.text,
            description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
            notes: _notesController.text.isEmpty ? null : _notesController.text,
            documents: widget.debtor!.documents,
            status: _status.name,
            createdAt: widget.debtor!.createdAt,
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
            content: Text(widget.debtor == null ? 'Debtor added successfully' : 'Debtor updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving debtor: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteDebtor() async {
    if (widget.debtor == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Debtor'),
        content: const Text('Are you sure you want to delete this debtor?'),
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
      await (db.delete(db.debtors)..where((tbl) => tbl.id.equals(widget.debtor!.id))).go();

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Debtor deleted'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting debtor: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.debtor != null;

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
                  Icons.sentiment_satisfied,
                  color: const Color(0xFF9C27B0),
                ),
                const SizedBox(width: 12),
                Text(
                  isEditing ? 'Edit Debtor' : 'Add New Debtor',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    color: Colors.red,
                    onPressed: _deleteDebtor,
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
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Debtor Name *',
                      hintText: 'e.g., Jane Doe, Friend Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter debtor name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Amount Owed *',
                      prefixText: 'UGX ',
                      hintText: '0',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.money),
                      helperText: 'Amount in Ugandan Shillings (UGX)',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _repaidController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount Repaid (Optional)',
                      prefixText: 'UGX ',
                      hintText: '0',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.payments),
                    ),
                  ),
                  const SizedBox(height: 16),

                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _repaymentDate ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) {
                        setState(() => _repaymentDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Repayment Date',
                        suffixIcon: Icon(Icons.calendar_today),
                        border: OutlineInputBorder(),
                      ),
                      child: Text(
                        _repaymentDate != null
                            ? DateFormat('MMMM d, yyyy').format(_repaymentDate!)
                            : 'Select repayment date',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _contactController,
                    decoration: const InputDecoration(
                      labelText: 'Contact Information (Optional)',
                      hintText: 'Phone number or email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _collateralController,
                    decoration: const InputDecoration(
                      labelText: 'Collateral (Optional)',
                      hintText: 'e.g., Watch, Laptop, Car documents',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.inventory_2),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description (Optional)',
                      hintText: 'What is this loan for?',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Additional Notes (Optional)',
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
              text: isEditing ? 'Update Debtor' : 'Add Debtor',
              onPressed: _saveDebtor,
              icon: Icons.check,
            ),
          ),
        ],
      ),
    );
  }
}

enum DebtorStatus { active, paid }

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

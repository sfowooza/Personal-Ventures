import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:personal_ventures/core/widgets/styled_form_field.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/notifications/notification_helper.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/state/entity_context_provider.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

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
        _interestRateController.text =
            widget.creditor!.interestRate!.toString();
      }
      _status = widget.creditor!.status == 'paid'
          ? DebtStatus.paid
          : DebtStatus.active;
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
    final amountPaid =
        paidText.isEmpty ? 0.0 : (double.tryParse(paidText) ?? 0.0);

    final interestRate = _interestRateController.text.isEmpty
        ? null
        : double.tryParse(_interestRateController.text);

    final creditor = CreditorsCompanion.insert(
      entityId: ref.read(entityContextProvider) != null
          ? drift.Value(ref.read(entityContextProvider)!)
          : const drift.Value.absent(),
      name: _nameController.text,
      amountOwed: amountOwed,
      amountPaid: amountPaid,
      borrowDate: _borrowDate ?? now,
      dueDate: _dueDate != null
          ? drift.Value(_dueDate!)
          : const drift.Value.absent(),
      interestRate: interestRate != null
          ? drift.Value(interestRate)
          : const drift.Value.absent(),
      interestType: _interestType != null
          ? drift.Value(_interestType!)
          : const drift.Value.absent(),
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
        final newId = await db.into(db.creditors).insert(creditor);

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleCreditor(newId);
        }

        // Personal finance: schedule the creditor's due-date reminder.
        final savedCreditor = await (db.select(db.creditors)
              ..where((tbl) => tbl.id.equals(newId)))
            .getSingleOrNull();
        if (savedCreditor != null) {
          await NotificationHelper.handleCreditorChange(savedCreditor);
        }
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
                contactInfo: _contactController.text.isEmpty
                    ? null
                    : _contactController.text,
                description: _descriptionController.text.isEmpty
                    ? null
                    : _descriptionController.text,
                notes: _notesController.text.isEmpty
                    ? null
                    : _notesController.text,
                documents: widget.creditor!.documents,
                status: _status.name,
                createdAt: widget.creditor!.createdAt,
                updatedAt: now,
              ),
            );

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleCreditor(widget.creditor!.id);
        }

        // Personal finance: reschedule the due-date reminder after edits.
        final savedCreditor = await (db.select(db.creditors)
              ..where((tbl) => tbl.id.equals(widget.creditor!.id)))
            .getSingleOrNull();
        if (savedCreditor != null) {
          await NotificationHelper.handleCreditorChange(savedCreditor);
        }
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.creditor == null
                ? 'Debt added successfully'
                : 'Debt updated successfully'),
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
            ).animate().fadeIn(duration: AppTheme.fastAnimation).scaleY(
                  begin: 0.0,
                  end: 1.0,
                  duration: AppTheme.normalAnimation,
                  curve: AppTheme.easeOutCurve,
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
            )
                .animate(delay: 50.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),

            const Divider(),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    // Creditor Name
                    StyledFormField(
                      controller: _nameController,
                      labelText: 'Creditor Name *',
                      hintText: 'e.g., John Doe, Bank Name',
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter creditor name';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 100.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Amount Owed
                    StyledFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      labelText: 'Amount Owed *',
                      prefixText: 'UGX ',
                      hintText: '0',
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter amount';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 150.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Amount Paid (for editing)
                    StyledFormField(
                      controller: _paidController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      labelText: 'Amount Paid (Optional)',
                      prefixText: 'UGX ',
                      hintText: '0',
                    )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Due Date Picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dueDate ??
                              DateTime.now().add(const Duration(days: 30)),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 3650)),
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
                    )
                        .animate(delay: 250.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Interest Rate
                    StyledFormField(
                      controller: _interestRateController,
                      keyboardType:
                          TextInputType.numberWithOptions(decimal: true),
                      labelText: 'Interest Rate % (Optional)',
                      suffixText: '%',
                      hintText: 'e.g., 5.5',
                      onChanged: (_) => setState(() {}),
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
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
                      )
                          .animate(delay: 350.ms)
                          .fadeIn(duration: AppTheme.normalAnimation)
                          .slideY(
                            begin: 0.2,
                            end: 0,
                            curve: AppTheme.easeOutCurve,
                          ),
                    if (_interestRateController.text.isNotEmpty)
                      const SizedBox(height: 16),

                    // Contact Info
                    StyledFormField(
                      controller: _contactController,
                      labelText: 'Contact Information (Optional)',
                      hintText: 'Phone number or email',
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Description
                    StyledFormField(
                      controller: _descriptionController,
                      maxLines: 2,
                      labelText: 'Description (Optional)',
                      hintText: 'What is this debt for?',
                    )
                        .animate(delay: 450.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Notes
                    StyledFormField(
                      controller: _notesController,
                      maxLines: 3,
                      labelText: 'Additional Notes (Optional)',
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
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
            )
                .animate(delay: 550.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(
                  begin: 0.2,
                  end: 0,
                  curve: AppTheme.easeOutCurve,
                ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.05, end: 0, curve: AppTheme.easeOutCurve);
  }

  String _formatInterestType(String type) {
    return type.split('_').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }
}

enum DebtStatus { active, paid }

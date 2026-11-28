import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/theme/app_theme.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

class AddBusinessSheet extends ConsumerStatefulWidget {
  final BusinessData? business;

  const AddBusinessSheet({super.key, this.business});

  @override
  ConsumerState<AddBusinessSheet> createState() => _AddBusinessSheetState();
}

class _AddBusinessSheetState extends ConsumerState<AddBusinessSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _revenueController = TextEditingController();
  final _expensesController = TextEditingController();
  final _locationController = TextEditingController();
  final _contactController = TextEditingController();
  final _registrationController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _notesController = TextEditingController();

  BusinessType _type = BusinessType.other;
  BusinessStatus _status = BusinessStatus.active;

  @override
  void initState() {
    super.initState();
    if (widget.business != null) {
      _nameController.text = widget.business!.name;
      _descriptionController.text = widget.business!.description ?? '';
      _revenueController.text = widget.business!.revenue.toString();
      _expensesController.text = widget.business!.expenses.toString();
      _locationController.text = widget.business!.location ?? '';
      _contactController.text = widget.business!.contactInfo ?? '';
      _registrationController.text = widget.business!.registrationNumber ?? '';
      _taxIdController.text = widget.business!.taxId ?? '';
      _notesController.text = widget.business!.notes ?? '';
      _type = BusinessType.values.firstWhere(
        (t) => t.name == widget.business!.type,
        orElse: () => BusinessType.other,
      );
      _status = BusinessStatus.values.firstWhere(
        (s) => s.name == widget.business!.status,
        orElse: () => BusinessStatus.active,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _revenueController.dispose();
    _expensesController.dispose();
    _locationController.dispose();
    _contactController.dispose();
    _registrationController.dispose();
    _taxIdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveBusiness() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final revenue =
        double.tryParse(_revenueController.text.replaceAll(',', '')) ?? 0;
    final expenses =
        double.tryParse(_expensesController.text.replaceAll(',', '')) ?? 0;
    final profit = revenue - expenses;

    try {
      final db = DriftService.instance;

      if (widget.business == null) {
        final newId =
            await db.into(db.businesses).insert(BusinessesCompanion.insert(
                  name: _nameController.text,
                  type: _type.name,
                  description: _descriptionController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_descriptionController.text),
                  revenue: drift.Value(revenue),
                  expenses: drift.Value(expenses),
                  profit: drift.Value(profit),
                  location: _locationController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_locationController.text),
                  contactInfo: _contactController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_contactController.text),
                  registrationNumber: _registrationController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_registrationController.text),
                  taxId: _taxIdController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_taxIdController.text),
                  status: drift.Value(_status.name),
                  notes: _notesController.text.isEmpty
                      ? const drift.Value.absent()
                      : drift.Value(_notesController.text),
                  tags: const [],
                  documents: const [],
                  createdAt: now,
                  updatedAt: now,
                ));

        // Push to Odoo immediately if authenticated
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleBusiness(newId);
        }
      } else {
        await db.update(db.businesses).replace(BusinessData(
              id: widget.business!.id,
              name: _nameController.text,
              type: _type.name,
              description: _descriptionController.text.isEmpty
                  ? null
                  : _descriptionController.text,
              revenue: revenue,
              expenses: expenses,
              profit: profit,
              location: _locationController.text.isEmpty
                  ? null
                  : _locationController.text,
              contactInfo: _contactController.text.isEmpty
                  ? null
                  : _contactController.text,
              registrationNumber: _registrationController.text.isEmpty
                  ? null
                  : _registrationController.text,
              taxId:
                  _taxIdController.text.isEmpty ? null : _taxIdController.text,
              status: _status.name,
              notes:
                  _notesController.text.isEmpty ? null : _notesController.text,
              tags: widget.business!.tags,
              documents: widget.business!.documents,
              createdAt: widget.business!.createdAt,
              updatedAt: now,
            ));

        // Push to Odoo immediately if authenticated
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleBusiness(widget.business!.id);
          // Also push any linked transactions for this business
          await odoo.pushBusinessTransactions(widget.business!.id);
        }
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.business == null
                ? 'Business added successfully'
                : 'Business updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving business: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteBusiness() async {
    if (widget.business == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Business'),
        content: const Text('Are you sure you want to delete this business?'),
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
      final businessId = widget.business!.id;

      // Clear entityId on all linked local records before deleting the business
      await _clearLinkedEntityIds(db, businessId);

      await (db.delete(db.businesses)
            ..where((tbl) => tbl.id.equals(businessId)))
          .go();

      // Push delete to Odoo (best-effort, never blocks local delete)
      try {
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.deleteSingleBusiness(businessId);
        }
      } catch (e) {
        // Sync is best-effort — local delete already succeeded
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Business deleted'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting business: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Clear entityId on all linked local records when a business is deleted.
  /// This prevents orphaned entity_id references in the local DB.
  Future<void> _clearLinkedEntityIds(dynamic db, int businessId) async {
    try {
      // Incomes
      final incomes = await (db.select(db.incomes)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final income in incomes) {
        await db
            .update(db.incomes)
            .replace(income.copyWith(entityId: const drift.Value(null)));
      }

      // Expenses
      final expenses = await (db.select(db.expenses)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final expense in expenses) {
        await db
            .update(db.expenses)
            .replace(expense.copyWith(entityId: const drift.Value(null)));
      }

      // Investments
      final investments = await (db.select(db.investments)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final inv in investments) {
        await db
            .update(db.investments)
            .replace(inv.copyWith(entityId: const drift.Value(null)));
      }

      // Savings
      final savings = await (db.select(db.savingsAccounts)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final s in savings) {
        await db
            .update(db.savingsAccounts)
            .replace(s.copyWith(entityId: const drift.Value(null)));
      }

      // Creditors
      final creditors = await (db.select(db.creditors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final c in creditors) {
        await db
            .update(db.creditors)
            .replace(c.copyWith(entityId: const drift.Value(null)));
      }

      // Debtors
      final debtors = await (db.select(db.debtors)
            ..where((t) => t.entityId.equals(businessId)))
          .get();
      for (final d in debtors) {
        await db
            .update(db.debtors)
            .replace(d.copyWith(entityId: const drift.Value(null)));
      }
    } catch (e) {
      // Best-effort — don't block the delete if clearing linked records fails
      debugPrint('Error clearing linked entityIds: $e');
    }
  }

  InputDecoration _modernInputDecoration({
    required String labelText,
    required IconData prefixIcon,
    String? hintText,
    String? prefixText,
  }) {
    final theme = Theme.of(context);
    final faintBlue = theme.colorScheme.primary.withOpacity(0.25);
    final focusedBlue = theme.colorScheme.primary.withOpacity(0.6);

    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixText: prefixText,
      prefixIcon:
          Icon(prefixIcon, color: theme.colorScheme.primary.withOpacity(0.6)),
      labelStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
      hintStyle:
          TextStyle(color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5)),
      filled: true,
      fillColor: theme.colorScheme.primary.withOpacity(0.03),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: faintBlue, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: focusedBlue, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
            color: theme.colorScheme.error.withOpacity(0.4), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.colorScheme.error, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.business != null;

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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Icon(Icons.business, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Edit Business' : 'Add New Business',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (isEditing)
                    IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red,
                      onPressed: _deleteBusiness,
                      tooltip: 'Delete',
                    ),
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
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: _modernInputDecoration(
                        labelText: 'Business Name *',
                        prefixIcon: Icons.business,
                        hintText: 'e.g., My Shop, Frank Farms',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter business name';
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
                    DropdownButtonFormField<BusinessType>(
                      value: _type,
                      decoration: _modernInputDecoration(
                        labelText: 'Business Type',
                        prefixIcon: Icons.category,
                      ),
                      items: BusinessType.values.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(_formatEnum(type.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _type = value);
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
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 2,
                      decoration: _modernInputDecoration(
                        labelText: 'Description (Optional)',
                        prefixIcon: Icons.description,
                        hintText: 'What does this business do?',
                      ),
                    )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _revenueController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: _modernInputDecoration(
                        labelText: 'Revenue (UGX)',
                        prefixIcon: Icons.trending_up,
                        hintText: '0',
                        prefixText: 'UGX ',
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
                    TextFormField(
                      controller: _expensesController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: _modernInputDecoration(
                        labelText: 'Expenses (UGX)',
                        prefixIcon: Icons.trending_down,
                        hintText: '0',
                        prefixText: 'UGX ',
                      ),
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<BusinessStatus>(
                      value: _status,
                      decoration: _modernInputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icons.info,
                      ),
                      items: BusinessStatus.values.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(_formatEnum(status.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _status = value);
                      },
                    )
                        .animate(delay: 350.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _locationController,
                      decoration: _modernInputDecoration(
                        labelText: 'Location (Optional)',
                        prefixIcon: Icons.location_on,
                        hintText: 'e.g., Kampala, Plot 123',
                      ),
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _contactController,
                      decoration: _modernInputDecoration(
                        labelText: 'Contact Info (Optional)',
                        prefixIcon: Icons.phone,
                        hintText: 'Phone or email',
                      ),
                    )
                        .animate(delay: 450.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _registrationController,
                      decoration: _modernInputDecoration(
                        labelText: 'Registration No. (Optional)',
                        prefixIcon: Icons.app_registration,
                      ),
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _taxIdController,
                      decoration: _modernInputDecoration(
                        labelText: 'Tax ID / TIN (Optional)',
                        prefixIcon: Icons.receipt,
                      ),
                    )
                        .animate(delay: 550.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: _modernInputDecoration(
                        labelText: 'Notes (Optional)',
                        prefixIcon: Icons.note,
                      ),
                    )
                        .animate(delay: 600.ms)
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
            Padding(
              padding: const EdgeInsets.all(24),
              child: CustomButton(
                text: isEditing ? 'Update Business' : 'Add Business',
                onPressed: _saveBusiness,
                icon: Icons.check,
              ),
            )
                .animate(delay: 650.ms)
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

  String _formatEnum(String name) {
    return name.split(RegExp(r'(?=[A-Z])')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }
}

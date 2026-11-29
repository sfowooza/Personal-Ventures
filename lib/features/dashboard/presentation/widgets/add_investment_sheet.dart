import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

class AddInvestmentSheet extends ConsumerStatefulWidget {
  final InvestmentData? investment;

  const AddInvestmentSheet({super.key, this.investment});

  @override
  ConsumerState<AddInvestmentSheet> createState() => _AddInvestmentSheetState();
}

class _AddInvestmentSheetState extends ConsumerState<AddInvestmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _institutionController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _interestRateController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _startDate = DateTime.now();
  DateTime? _maturityDate;
  InvestmentType _selectedType = InvestmentType.stocks;
  RiskLevel _selectedRiskLevel = RiskLevel.medium;
  InvestmentStatus _selectedStatus = InvestmentStatus.active;
  String? _selectedInterestFrequency;

  @override
  void initState() {
    super.initState();
    if (widget.investment != null) {
      _initializeFromInvestment(widget.investment!);
    }
  }

  void _initializeFromInvestment(InvestmentData investment) {
    _nameController.text = investment.name;
    _amountController.text = investment.initialInvestment.toString();
    _institutionController.text = investment.institution ?? '';
    _accountNumberController.text = investment.accountNumber ?? '';
    _interestRateController.text = investment.interestRate?.toString() ?? '';
    _notesController.text = investment.notes ?? '';
    _startDate = investment.startDate;
    _maturityDate = investment.maturityDate;
    _selectedType = InvestmentType.values.firstWhere(
      (e) => e.name == investment.type,
      orElse: () => InvestmentType.other,
    );
    _selectedRiskLevel = RiskLevel.values.firstWhere(
      (e) => e.name == investment.riskLevel,
      orElse: () => RiskLevel.medium,
    );
    _selectedStatus = InvestmentStatus.values.firstWhere(
      (e) => e.name == investment.status,
      orElse: () => InvestmentStatus.active,
    );
    if (investment.interestFrequency != null) {
      _selectedInterestFrequency = investment.interestFrequency;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _institutionController.dispose();
    _accountNumberController.dispose();
    _interestRateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveInvestment() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final amount =
        double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0.0;

    final investment = InvestmentsCompanion.insert(
      name: _nameController.text,
      type: _selectedType.name,
      startDate: _startDate,
      maturityDate: _maturityDate != null
          ? drift.Value(_maturityDate!)
          : const drift.Value.absent(),
      initialInvestment: amount,
      currentValue: widget.investment?.currentValue ?? amount,
      expectedReturn: _interestRateController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(double.tryParse(_interestRateController.text) ?? 0.0),
      riskLevel: _selectedRiskLevel.name,
      status: _selectedStatus.name,
      institution: _institutionController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_institutionController.text),
      accountNumber: _accountNumberController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_accountNumberController.text),
      interestRate: _interestRateController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(double.tryParse(_interestRateController.text) ?? 0.0),
      interestFrequency: _selectedInterestFrequency != null
          ? drift.Value(_selectedInterestFrequency!)
          : const drift.Value.absent(),
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      documents: widget.investment?.documents ?? const [],
      createdAt: widget.investment?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;

      if (widget.investment == null) {
        final newId = await db.into(db.investments).insert(investment);

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleInvestment(newId);
        }
      } else {
        await db.update(db.investments).replace(
              InvestmentData(
                id: widget.investment!.id,
                name: _nameController.text,
                type: _selectedType.name,
                startDate: _startDate,
                maturityDate: _maturityDate,
                initialInvestment: widget.investment!.initialInvestment,
                currentValue: widget.investment!.currentValue,
                expectedReturn: _interestRateController.text.isEmpty
                    ? null
                    : double.tryParse(_interestRateController.text),
                riskLevel: _selectedRiskLevel.name,
                status: _selectedStatus.name,
                institution: _institutionController.text.isEmpty
                    ? null
                    : _institutionController.text,
                accountNumber: _accountNumberController.text.isEmpty
                    ? null
                    : _accountNumberController.text,
                interestRate: _interestRateController.text.isEmpty
                    ? null
                    : double.tryParse(_interestRateController.text),
                interestFrequency: _selectedInterestFrequency,
                notes: _notesController.text.isEmpty
                    ? null
                    : _notesController.text,
                documents: widget.investment!.documents,
                createdAt: widget.investment!.createdAt,
                updatedAt: now,
              ),
            );

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleInvestment(widget.investment!.id);
        }
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshInvestments(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.investment == null
                ? 'Investment added successfully'
                : 'Investment updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving investment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteInvestment() async {
    if (widget.investment == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Investment'),
        content: const Text('Are you sure you want to delete this investment?'),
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
      await (db.delete(db.investments)
            ..where((tbl) => tbl.id.equals(widget.investment!.id)))
          .go();

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshInvestments(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Investment deleted'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting investment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final isEditing = widget.investment != null;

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
                      color: theme.colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      Icons.trending_up,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Edit Investment' : 'Add Investment',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (isEditing)
                    IconButton(
                      icon: const Icon(Icons.delete),
                      color: Colors.red,
                      onPressed: _deleteInvestment,
                      tooltip: 'Delete',
                    ),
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
                    // Investment Name
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Investment Name',
                        hintText: 'e.g., MTN Shares',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.show_chart),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter investment name';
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

                    // Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Initial Investment',
                        hintText: '0',
                        border: const OutlineInputBorder(),
                        prefixText: 'UGX ',
                        prefixIcon: const Icon(Icons.money),
                        helperText: 'Amount in Ugandan Shillings (UGX)',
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

                    // Start Date Picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _startDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Start Date',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(_formatDate(_startDate)),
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

                    // Maturity Date Picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _maturityDate ??
                              DateTime.now().add(const Duration(days: 365)),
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
                        child: Text(_maturityDate != null
                            ? _formatDate(_maturityDate!)
                            : 'Select date'),
                      ),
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

                    // Investment Type Dropdown
                    DropdownButtonFormField<InvestmentType>(
                      value: _selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Investment Type',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: InvestmentType.values.map((type) {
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

                    // Risk Level Dropdown
                    DropdownButtonFormField<RiskLevel>(
                      value: _selectedRiskLevel,
                      decoration: const InputDecoration(
                        labelText: 'Risk Level',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.warning),
                      ),
                      items: RiskLevel.values.map((level) {
                        return DropdownMenuItem(
                          value: level,
                          child: Text(_formatEnum(level.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedRiskLevel = value);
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

                    // Status Dropdown
                    DropdownButtonFormField<InvestmentStatus>(
                      value: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.check_circle),
                      ),
                      items: InvestmentStatus.values.map((status) {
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

                    // Institution
                    TextFormField(
                      controller: _institutionController,
                      decoration: const InputDecoration(
                        labelText: 'Institution (Optional)',
                        hintText: 'e.g., Equity Bank',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.business),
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

                    // Account Number
                    TextFormField(
                      controller: _accountNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Account Number (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.numbers),
                      ),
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
                    const SizedBox(height: 16),

                    // Expected Return / Interest Rate
                    TextFormField(
                      controller: _interestRateController,
                      keyboardType:
                          TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Expected Return % (Optional)',
                        border: const OutlineInputBorder(),
                        suffixText: '%',
                        prefixIcon: const Icon(Icons.percent),
                        helperText:
                            'Annual expected return as a percentage (e.g., 10.5 for 10.5%)',
                        helperStyle: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 600))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Interest Frequency
                    if (_interestRateController.text.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: _selectedInterestFrequency,
                        decoration: const InputDecoration(
                          labelText: 'Return Frequency',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.schedule),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'daily', child: Text('Daily')),
                          DropdownMenuItem(
                              value: 'weekly', child: Text('Weekly')),
                          DropdownMenuItem(
                              value: 'monthly', child: Text('Monthly')),
                          DropdownMenuItem(
                              value: 'quarterly', child: Text('Quarterly')),
                          DropdownMenuItem(
                              value: 'annually', child: Text('Annually')),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedInterestFrequency = value);
                        },
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 650))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                    if (_interestRateController.text.isNotEmpty)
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
                                Duration(milliseconds: reduceMotion ? 0 : 700))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Save Button
            Padding(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: CustomButton(
                text: isEditing ? 'Update Investment' : 'Save Investment',
                onPressed: _saveInvestment,
                icon: Icons.check,
              )
                  .animate(
                      delay: Duration(milliseconds: reduceMotion ? 0 : 750))
                  .fadeIn(
                      duration: Duration(milliseconds: reduceMotion ? 0 : 300))
                  .slideY(
                      begin: 0.2,
                      end: 0,
                      duration: Duration(milliseconds: reduceMotion ? 0 : 300)),
            ),
          ],
        ),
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
    return result
        .split(' ')
        .map((word) =>
            word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

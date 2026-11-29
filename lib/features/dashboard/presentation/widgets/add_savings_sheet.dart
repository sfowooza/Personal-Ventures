import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/widgets/styled_form_field.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/notifications/notification_helper.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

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
  // NSSF / pension-specific fields
  final _employerNameController = TextEditingController();
  final _grossSalaryController = TextEditingController();

  DateTime _openingDate = DateTime.now();
  DateTime? _maturityDate;
  SavingsType _selectedType = SavingsType.fixedDeposit;
  SavingsStatus _selectedStatus = SavingsStatus.active;
  String? _selectedInterestFrequency;
  NssfBenefitType? _selectedNssfBenefit;
  // NSSF Uganda default contribution rates
  double _employeeRate = 5.0;
  double _employerRate = 10.0;

  @override
  void initState() {
    super.initState();
    if (widget.savings != null) {
      _initializeFromSavings(widget.savings!);
    }
    // Rebuild when salary changes so contribution estimate updates
    _grossSalaryController.addListener(() {
      if (mounted) setState(() {});
    });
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
    _employerNameController.dispose();
    _grossSalaryController.dispose();
    super.dispose();
  }

  Future<void> _saveSavings() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final amount =
        double.tryParse(_currentBalanceController.text.replaceAll(',', '')) ??
            0.0;
    final targetAmount = _targetAmountController.text.isEmpty
        ? 0.0
        : double.tryParse(_targetAmountController.text.replaceAll(',', '')) ??
            0.0;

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
      maturityDate: _maturityDate != null
          ? drift.Value(_maturityDate!)
          : const drift.Value.absent(),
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
        final newId = await db.into(db.savingsAccounts).insert(savings);

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleSavings(newId);
        }

        // Personal finance: check the savings goal milestone.
        final savedSavings = await (db.select(db.savingsAccounts)
              ..where((tbl) => tbl.id.equals(newId)))
            .getSingleOrNull();
        if (savedSavings != null) {
          await NotificationHelper.handleSavingsChange(savedSavings);
        }
      } else {
        await db.update(db.savingsAccounts).replace(
              SavingsAccountData(
                id: widget.savings!.id,
                accountName: _accountNameController.text,
                type: _selectedType.name,
                accountNumber: _accountNumberController.text.isEmpty
                    ? null
                    : _accountNumberController.text,
                institution: _institutionController.text.isEmpty
                    ? null
                    : _institutionController.text,
                currentBalance: amount,
                targetAmount: targetAmount,
                interestRate: _interestRateController.text.isEmpty
                    ? null
                    : double.tryParse(_interestRateController.text),
                interestFrequency: _selectedInterestFrequency,
                openingDate: _openingDate,
                maturityDate: _maturityDate,
                status: _selectedStatus.name,
                isActive: _selectedStatus == SavingsStatus.active,
                notes: _notesController.text.isEmpty
                    ? null
                    : _notesController.text,
                createdAt: widget.savings!.createdAt,
                updatedAt: now,
              ),
            );

        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleSavings(widget.savings!.id);
        }

        // Personal finance: re-check the savings milestone after edits.
        final savedSavings = await (db.select(db.savingsAccounts)
              ..where((tbl) => tbl.id.equals(widget.savings!.id)))
            .getSingleOrNull();
        if (savedSavings != null) {
          await NotificationHelper.handleSavingsChange(savedSavings);
        }
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshSavings(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.savings == null
                ? 'Savings account added successfully'
                : 'Savings account updated successfully'),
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
        content:
            const Text('Are you sure you want to delete this savings account?'),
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
      await (db.delete(db.savingsAccounts)
            ..where((tbl) => tbl.id.equals(widget.savings!.id)))
          .go();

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
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final isEditing = widget.savings != null;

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
                      Icons.savings,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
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
                    // Account Name
                    StyledFormField(
                      controller: _accountNameController,
                      labelText: 'Account Name',
                      hintText: 'e.g., Emergency Fund',
                      prefixIcon: Icons.account_balance_wallet,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter account name';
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

                    // Current Balance
                    StyledFormField(
                      controller: _currentBalanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      labelText: 'Current Balance',
                      hintText: '0',
                      prefixIcon: Icons.money,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter current balance';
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
                    const SizedBox(height: 24),

                    // Target Amount
                    StyledFormField(
                      controller: _targetAmountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      labelText: 'Target Amount (Optional)',
                      hintText: '0',
                      prefixIcon: Icons.flag,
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
                    const SizedBox(height: 24),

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
                          setState(() {
                            _selectedType = value;
                            // Auto-fill NSSF defaults
                            if (value == SavingsType.nssf) {
                              _institutionController.text =
                                  _institutionController.text.isEmpty
                                      ? 'NSSF Uganda'
                                      : _institutionController.text;
                              _interestRateController.text =
                                  _interestRateController.text.isEmpty
                                      ? '11.5'
                                      : _interestRateController.text;
                              _selectedInterestFrequency ??= 'annually';
                              _accountNameController.text =
                                  _accountNameController.text.isEmpty
                                      ? 'NSSF Contributions'
                                      : _accountNameController.text;
                            }
                          });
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

                    // ── NSSF-specific fields ──
                    if (_selectedType == SavingsType.nssf) ...[
                      // NSSF info banner with portal link
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: theme.colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'NSSF Uganda: Employee 5% + Employer 10% = 15% of gross salary. Interest rate ~11.5% (FY2023/24).',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 420))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 12),

                      // NSSF Member Number
                      StyledFormField(
                        controller: _accountNumberController,
                        labelText: 'NSSF Member Number',
                        hintText: 'e.g., 123456789',
                        prefixIcon: Icons.badge,
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 440))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 16),

                      // Employer Name
                      StyledFormField(
                        controller: _employerNameController,
                        labelText: 'Employer Name (Optional)',
                        hintText: 'e.g., MTN Uganda',
                        prefixIcon: Icons.business,
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 460))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 16),

                      // Gross Monthly Salary (for contribution calc)
                      StyledFormField(
                        controller: _grossSalaryController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          ThousandsSeparatorInputFormatter(),
                        ],
                        labelText: 'Gross Monthly Salary (Optional)',
                        hintText: '0',
                        prefixIcon: Icons.payments,
                        helperText:
                            'Used to estimate monthly NSSF contributions',
                        helperStyle: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 480))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 16),

                      // Contribution rates display
                      if (_grossSalaryController.text.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimated Monthly Contribution',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildContributionRow(
                                'Employee (5%)',
                                _calcContribution(
                                    _grossSalaryController.text, _employeeRate),
                              ),
                              _buildContributionRow(
                                'Employer (10%)',
                                _calcContribution(
                                    _grossSalaryController.text, _employerRate),
                              ),
                              const Divider(),
                              _buildContributionRow(
                                'Total (15%)',
                                _calcContribution(_grossSalaryController.text,
                                    _employeeRate + _employerRate),
                                isTotal: true,
                              ),
                            ],
                          ),
                        )
                            .animate(
                                delay: Duration(
                                    milliseconds: reduceMotion ? 0 : 500))
                            .fadeIn(
                                duration: Duration(
                                    milliseconds: reduceMotion ? 0 : 300)),
                      if (_grossSalaryController.text.isNotEmpty)
                        const SizedBox(height: 16),

                      // NSSF Benefit Type
                      DropdownButtonFormField<NssfBenefitType>(
                        value: _selectedNssfBenefit,
                        decoration: const InputDecoration(
                          labelText: 'Benefit Type (Optional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.verified_user),
                        ),
                        items: NssfBenefitType.values.map((benefit) {
                          return DropdownMenuItem(
                            value: benefit,
                            child: Text(benefit.displayName),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedNssfBenefit = value);
                        },
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 520))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 12),

                      // Link to NSSF portal
                      InkWell(
                        onTap: () async {
                          const url = 'https://nssfgo.app/';
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.open_in_new,
                                  color: theme.colorScheme.primary, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Check NSSF balance at nssfgo.app',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 540))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 16),
                    ],

                    // ── Pension-specific fields ──
                    if (_isPensionType(_selectedType)) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer
                              .withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.secondary.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.elderly,
                                color: theme.colorScheme.secondary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Retirement savings tracked under URBRA-regulated schemes. Contributions grow tax-deferred until withdrawal.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 420))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                      const SizedBox(height: 16),
                    ],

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
                    StyledFormField(
                      controller: _institutionController,
                      labelText: 'Institution (Optional)',
                      hintText: 'e.g., Equity Bank',
                      prefixIcon: Icons.business,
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
                    StyledFormField(
                      controller: _accountNumberController,
                      labelText: 'Account Number (Optional)',
                      prefixIcon: Icons.numbers,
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

                    // Interest Rate
                    StyledFormField(
                      controller: _interestRateController,
                      keyboardType:
                          TextInputType.numberWithOptions(decimal: true),
                      labelText: 'Interest Rate % (Optional)',
                      suffixText: '%',
                      prefixIcon: Icons.percent,
                      helperText:
                          'Annual interest rate as a percentage (e.g., 5.5 for 5.5%)',
                      helperStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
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
                          labelText: 'Interest Frequency',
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
                    StyledFormField(
                      controller: _notesController,
                      maxLines: 3,
                      labelText: 'Notes (Optional)',
                      prefixIcon: Icons.note,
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
                text: isEditing ? 'Update Account' : 'Save Account',
                onPressed: _saveSavings,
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

  bool _isPensionType(SavingsType type) {
    return type == SavingsType.pension ||
        type == SavingsType.retirement ||
        type == SavingsType.publicServicePension ||
        type == SavingsType.employerScheme ||
        type == SavingsType.umbrellaScheme ||
        type == SavingsType.personalPension ||
        type == SavingsType.annuity ||
        type == SavingsType.providentFund;
  }

  double _calcContribution(String salaryText, double ratePercent) {
    final salary = double.tryParse(salaryText.replaceAll(',', '')) ?? 0.0;
    return salary * (ratePercent / 100.0);
  }

  Widget _buildContributionRow(String label, double amount,
      {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
          Text(
            'USh ${amount.toStringAsFixed(0).replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ',')}',
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
              color: isTotal ? Theme.of(context).colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}

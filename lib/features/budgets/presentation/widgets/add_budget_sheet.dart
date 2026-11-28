import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/notifications/notification_helper.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/constants/category_colors.dart';
import '../../../../core/theme/app_theme.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

class AddBudgetSheet extends ConsumerStatefulWidget {
  final BudgetData? budget;
  final BudgetPeriod period;

  const AddBudgetSheet({super.key, this.budget, required this.period});

  @override
  ConsumerState<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends ConsumerState<AddBudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _alertThresholdController = TextEditingController(text: '80');
  final _notesController = TextEditingController();

  String _selectedCategory = 'food';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isActive = true;

  final List<String> _categories = [
    'food',
    'transport',
    'utilities',
    'entertainment',
    'shopping',
    'healthcare',
    'education',
    'family',
    'business',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    _setDefaultDates();
    if (widget.budget != null) {
      _nameController.text = widget.budget!.name;
      _amountController.text = widget.budget!.amount.toString();
      _alertThresholdController.text = widget.budget!.alertThreshold.toString();
      _selectedCategory = widget.budget!.category;
      _startDate = widget.budget!.startDate;
      _endDate = widget.budget!.endDate;
      _isActive = widget.budget!.isActive;
      _notesController.text = widget.budget!.notes ?? '';
    }
  }

  void _setDefaultDates() {
    final now = DateTime.now();
    _startDate = now;
    switch (widget.period) {
      case BudgetPeriod.weekly:
        _endDate = now.add(const Duration(days: 7));
        break;
      case BudgetPeriod.monthly:
        _endDate = DateTime(now.year, now.month + 1, 0);
        break;
      case BudgetPeriod.quarterly:
        _endDate = DateTime(now.year, now.month + 3, 0);
        break;
      case BudgetPeriod.yearly:
        _endDate = DateTime(now.year + 1, now.month, now.day);
        break;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _alertThresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final amount =
        double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0.0;
    final alertThreshold =
        double.tryParse(_alertThresholdController.text) ?? 0.0;

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select valid dates')),
      );
      return;
    }

    final budget = BudgetsCompanion.insert(
      name: _nameController.text.isNotEmpty
          ? _nameController.text
          : _formatCategoryName(_selectedCategory),
      category: _selectedCategory,
      amount: amount,
      spent: 0.0,
      alertThreshold: drift.Value(alertThreshold),
      startDate: _startDate!,
      endDate: _endDate!,
      period: widget.period.name,
      isActive: _isActive,
      notes: _notesController.text.isEmpty
          ? const drift.Value.absent()
          : drift.Value(_notesController.text),
      createdAt: widget.budget?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;
      final int budgetId;

      if (widget.budget == null) {
        budgetId = await db.into(db.budgets).insert(budget);
      } else {
        budgetId = widget.budget!.id;
        await db.update(db.budgets).replace(
              BudgetData(
                id: widget.budget!.id,
                name: _nameController.text.isNotEmpty
                    ? _nameController.text
                    : _formatCategoryName(_selectedCategory),
                category: _selectedCategory,
                amount: amount,
                spent: widget.budget!.spent,
                alertThreshold: alertThreshold,
                startDate: _startDate!,
                endDate: _endDate!,
                period: widget.period.name,
                isActive: _isActive,
                notes: _notesController.text.isEmpty
                    ? null
                    : _notesController.text,
                createdAt: widget.budget!.createdAt,
                updatedAt: now,
              ),
            );
      }

      // Personal finance: (re)schedule threshold alerts for the saved budget.
      final savedBudget = await (db.select(db.budgets)
            ..where((tbl) => tbl.id.equals(budgetId)))
          .getSingleOrNull();
      if (savedBudget != null) {
        await NotificationHelper.handleBudgetChange(savedBudget);
      }

      // Refresh all related providers
      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.budget == null
                ? 'Budget created successfully'
                : 'Budget updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving budget: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatCategoryName(String category) {
    return category.split('_').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.budget != null;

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
                    Icons.pie_chart,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Edit Budget' : 'Create New Budget',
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
                    // Category Selection
                    Text(
                      'Category',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    )
                        .animate(delay: 100.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((category) {
                        final isSelected = _selectedCategory == category;
                        final color = CategoryColors.colorFor(category);
                        return FilterChip(
                          label: Text(_formatCategoryName(category)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() => _selectedCategory = category);
                          },
                          selectedColor: color.withOpacity(0.2),
                          checkmarkColor: color,
                          avatar: isSelected
                              ? Icon(CategoryColors.iconFor(category),
                                  size: 18, color: color)
                              : null,
                        );
                      }).toList(),
                    )
                        .animate(delay: 150.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Budget Name (Optional)
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Budget Name (Optional)',
                        hintText: 'e.g., Monthly Food Budget',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.label),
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

                    // Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Budget Amount *',
                        prefixText: 'UGX ',
                        hintText: '0',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.money),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter budget amount';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 250.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Date Range
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _startDate ?? DateTime.now(),
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 365)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 3650)),
                              );
                              if (picked != null) {
                                setState(() => _startDate = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Start Date',
                                suffixIcon: Icon(Icons.calendar_today),
                                border: OutlineInputBorder(),
                              ),
                              child: Text(
                                _startDate != null
                                    ? DateFormat('MMM d, yyyy')
                                        .format(_startDate!)
                                    : 'Select date',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _endDate ??
                                    DateTime.now()
                                        .add(const Duration(days: 30)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 3650)),
                              );
                              if (picked != null) {
                                setState(() => _endDate = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'End Date',
                                suffixIcon: Icon(Icons.calendar_today),
                                border: OutlineInputBorder(),
                              ),
                              child: Text(
                                _endDate != null
                                    ? DateFormat('MMM d, yyyy')
                                        .format(_endDate!)
                                    : 'Select date',
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Alert Threshold
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _alertThresholdController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Alert Threshold %',
                              suffixText: '%',
                              hintText: '80',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.notifications),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Alert when ${_alertThresholdController.text}% used',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    )
                        .animate(delay: 350.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
                    const SizedBox(height: 16),

                    // Active Switch
                    SwitchListTile(
                      title: const Text('Active Budget'),
                      subtitle: const Text('Only active budgets are tracked'),
                      value: _isActive,
                      onChanged: (value) {
                        setState(() => _isActive = value);
                      },
                      contentPadding: EdgeInsets.zero,
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                          begin: 0.2,
                          end: 0,
                          curve: AppTheme.easeOutCurve,
                        ),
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
                        .animate(delay: 450.ms)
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
                text: isEditing ? 'Update Budget' : 'Create Budget',
                onPressed: _saveBudget,
                icon: Icons.check,
              ),
            )
                .animate(delay: 500.ms)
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
}

enum BudgetPeriod { weekly, monthly, quarterly, yearly }

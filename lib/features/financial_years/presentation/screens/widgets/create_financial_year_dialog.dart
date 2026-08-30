import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../services/financial_year_service.dart';
import '../../providers/financial_year_provider.dart';

/// Dialog for creating a new financial year
class CreateFinancialYearDialog extends ConsumerStatefulWidget {
  final VoidCallback onCreated;

  const CreateFinancialYearDialog({
    super.key,
    required this.onCreated,
  });

  @override
  ConsumerState<CreateFinancialYearDialog> createState() =>
      _CreateFinancialYearDialogState();
}

class _CreateFinancialYearDialogState
    extends ConsumerState<CreateFinancialYearDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime _startDate = DateTime(DateTime.now().year, 1, 1);
  DateTime _endDate = DateTime(DateTime.now().year, 12, 31);

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(financialYearsNotifierProvider.notifier)
        .createFinancialYear(
          name: _nameController.text,
          description: _descriptionController.text,
          startDate: _startDate,
          endDate: _endDate,
        );

    if (!mounted) return;

    if (success) {
      Navigator.pop(context);
      widget.onCreated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Financial year created successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to create financial year'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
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
          // Handle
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
              .fadeIn(duration: AppTheme.normalAnimation)
              .scaleY(
                begin: 0.0,
                end: 1.0,
                curve: AppTheme.easeOutCurve,
                duration: AppTheme.normalAnimation,
              ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Create Financial Year',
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
                  // Year Name
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Financial Year Name *',
                      hintText: 'e.g., FY 2024, 2023-2024',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.label),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a name';
                      }
                      return null;
                    },
                  )
                      .animate(delay: 100.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description (Optional)',
                      hintText: 'Add notes about this financial year',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                  )
                      .animate(delay: 150.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 16),

                  // Start Date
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
                        // Ensure end date is after start date
                        if (_endDate.isBefore(_startDate)) {
                          _endDate = DateTime(_startDate.year + 1, _startDate.month - 1,
                              DateTime(_startDate.year, _startDate.month + 1, 0)
                                  .day);
                        }
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Start Date *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.event),
                      ),
                      child: Text(_formatDate(_startDate)),
                    ),
                  )
                      .animate(delay: 200.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 16),

                  // End Date
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _endDate,
                        firstDate: _startDate,
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() => _endDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'End Date *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.event_available),
                      ),
                      child: Text(_formatDate(_endDate)),
                    ),
                  )
                      .animate(delay: 250.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 16),

                  // Duration info
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _calculateDuration(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate(delay: 300.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                  const SizedBox(height: 24),

                  // Warning
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Once a financial year is created, you cannot modify its date range.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate(delay: 350.ms)
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .slideY(
                          begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                ],
              ),
            ),
          ),

          // Submit Button
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Create Financial Year'),
              ),
            ),
          )
              .animate(delay: 400.ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.normalAnimation)
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _calculateDuration() {
    final months = (_endDate.year - _startDate.year) * 12 +
                   _endDate.month - _startDate.month + 1;
    return 'Duration: $months month${months > 1 ? 's' : ''}';
  }
}

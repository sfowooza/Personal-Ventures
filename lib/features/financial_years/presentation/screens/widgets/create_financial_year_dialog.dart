import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../../../core/theme/app_theme.dart';
import '../../../../../../../core/constants/text_styles.dart';
import '../../../../../../../core/animations/animation_utils.dart';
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
    final reduceMotion = useReducedMotion(context);

    Widget enter(
      Widget child, {
      int delay = 0,
      bool scale = false,
      bool scaleY = false,
    }) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      if (scaleY) {
        return animated.scaleY(
          begin: 0.0,
          end: 1.0,
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
      }
      if (scale) {
        return animated.scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
      }
      return animated.slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
    }

    return enter(
      Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXl),
          ),
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withOpacity(0.3),
            ),
          ),
        ),
        child: Column(
          children: [
            // Handle
            enter(
              Container(
                margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceMd),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              scaleY: true,
            ),

            // Header
            enter(
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.screenPadding),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppTheme.spaceMd),
                    Text(
                      'Create Financial Year',
                      style: AppTextStyles.headline(context),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              delay: 50,
            ),

            const Divider(),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  children: [
                    // Year Name
                    enter(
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
                      ),
                      delay: 100,
                    ),
                    const SizedBox(height: AppTheme.spaceLg),

                    // Description
                    enter(
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description (Optional)',
                          hintText: 'Add notes about this financial year',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                        ),
                      ),
                      delay: 150,
                    ),
                    const SizedBox(height: AppTheme.spaceLg),

                    // Start Date
                    enter(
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
                              _endDate = DateTime(
                                  _startDate.year + 1,
                                  _startDate.month - 1,
                                  DateTime(_startDate.year,
                                          _startDate.month + 1, 0)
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
                      ),
                      delay: 200,
                    ),
                    const SizedBox(height: AppTheme.spaceLg),

                    // End Date
                    enter(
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
                      ),
                      delay: 250,
                    ),
                    const SizedBox(height: AppTheme.spaceLg),

                    // Duration info
                    enter(
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spaceMd),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: theme.colorScheme.onPrimaryContainer,
                              size: 20,
                            ),
                            const SizedBox(width: AppTheme.spaceMd),
                            Expanded(
                              child: Text(
                                _calculateDuration(),
                                style: AppTextStyles.body(context).copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      delay: 300,
                    ),
                    const SizedBox(height: AppTheme.sectionGap),

                    // Warning
                    enter(
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spaceMd),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                color: Colors.orange.shade700),
                            const SizedBox(width: AppTheme.spaceMd),
                            Expanded(
                              child: Text(
                                'Once a financial year is created, you cannot modify its date range.',
                                style: AppTextStyles.label(context).copyWith(
                                  color: Colors.orange.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      delay: 350,
                    ),
                  ],
                ),
              ),
            ),

            // Submit Button
            enter(
              Padding(
                padding: const EdgeInsets.all(AppTheme.screenPadding),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spaceMd),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                    ),
                    child: const Text('Create Financial Year'),
                  ),
                ),
              ),
              delay: 400,
            ),
          ],
        ),
      ),
      scale: true,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _calculateDuration() {
    final months = (_endDate.year - _startDate.year) * 12 +
        _endDate.month -
        _startDate.month +
        1;
    return 'Duration: $months month${months > 1 ? 's' : ''}';
  }
}

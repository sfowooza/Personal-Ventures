import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/widgets/styled_form_field.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/constants/category_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/state/state_refresh_service.dart';

class AddNoteSheet extends ConsumerStatefulWidget {
  final PlanningNoteData? note;

  const AddNoteSheet({super.key, this.note});

  @override
  ConsumerState<AddNoteSheet> createState() => _AddNoteSheetState();
}

class _AddNoteSheetState extends ConsumerState<AddNoteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _categoryController = TextEditingController();
  final _tagsController = TextEditingController();

  NotePriority _priority = NotePriority.medium;
  bool _isCompleted = false;

  final List<String> _categories = [
    'financial_goal',
    'investment_plan',
    'savings_plan',
    'debt_management',
    'expense_tracking',
    'general',
  ];

  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _categoryController.text = widget.note!.category;
      _selectedCategory = widget.note!.category;
      _isCompleted = widget.note!.isCompleted;
      if (widget.note!.priority != null) {
        _priority = NotePriority.values[widget.note!.priority!.clamp(0, 2)];
      }
      _tagsController.text = widget.note!.tags.join(', ');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _categoryController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final category = _selectedCategory ?? _categoryController.text.trim();
    if (category.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or enter a category')),
      );
      return;
    }

    final tags = _tagsController.text
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    final note = PlanningNotesCompanion.insert(
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      category: category,
      tags: tags,
      isCompleted: _isCompleted,
      priority: drift.Value(_priority.index),
      createdAt: widget.note?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      final db = DriftService.instance;

      if (widget.note == null) {
        await db.into(db.planningNotes).insert(note);
      } else {
        await db.update(db.planningNotes).replace(
              PlanningNoteData(
                id: widget.note!.id,
                title: _titleController.text.trim(),
                content: _contentController.text.trim(),
                category: category,
                tags: tags,
                isCompleted: _isCompleted,
                priority: _priority.index,
                entityType: widget.note!.entityType,
                entityId: widget.note!.entityId,
                createdAt: widget.note!.createdAt,
                updatedAt: now,
              ),
            );
      }

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.note == null
                ? 'Note created successfully'
                : 'Note updated successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving note: $e')),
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
    final isEditing = widget.note != null;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.9,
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
            ).animate().fadeIn(duration: AppTheme.normalAnimation).scaleY(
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
                    Icons.note_add,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEditing ? 'Edit Note' : 'New Planning Note',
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
                    // Title
                    StyledFormField(
                      controller: _titleController,
                      labelText: 'Title *',
                      hintText: 'Enter note title',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a title';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 100.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),

                    // Category Selection
                    Text(
                      'Category',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    )
                        .animate(delay: 150.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((category) {
                        final isSelected = _selectedCategory == category;
                        final color =
                            CategoryColors.planningNoteColorFor(category);
                        return FilterChip(
                          label: Text(_formatCategoryName(category)),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() => _selectedCategory = category);
                          },
                          selectedColor: color.withOpacity(0.2),
                          checkmarkColor: color,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        );
                      }).toList(),
                    )
                        .animate(delay: 200.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 8),
                    StyledFormField(
                      controller: _categoryController,
                      labelText: 'Or enter custom category',
                      hintText: 'custom_category',
                      onChanged: (value) {
                        setState(() => _selectedCategory = value.trim());
                      },
                    )
                        .animate(delay: 250.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),

                    // Priority
                    Text(
                      'Priority',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 8),
                    SegmentedButton<NotePriority>(
                      segments: const [
                        ButtonSegment(
                          value: NotePriority.low,
                          label: Text('Low'),
                          icon: Icon(Icons.arrow_downward, size: 18),
                        ),
                        ButtonSegment(
                          value: NotePriority.medium,
                          label: Text('Medium'),
                          icon: Icon(Icons.remove, size: 18),
                        ),
                        ButtonSegment(
                          value: NotePriority.high,
                          label: Text('High'),
                          icon: Icon(Icons.arrow_upward, size: 18),
                        ),
                      ],
                      selected: {_priority},
                      onSelectionChanged: (Set<NotePriority> selected) {
                        setState(() => _priority = selected.first);
                      },
                    )
                        .animate(delay: 350.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),

                    // Content (supports Markdown)
                    StyledFormField(
                      controller: _contentController,
                      maxLines: 10,
                      labelText: 'Content *',
                      hintText: 'Write your note here... (Markdown supported)',
                      alignLabelWithHint: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter content';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Markdown Tips:',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '# Heading 1\n## Heading 2\n**bold** or __bold__\n*italic* or _italic_\n- list item\n`code`\n[link](url)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    )
                        .animate(delay: 450.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),

                    // Tags
                    StyledFormField(
                      controller: _tagsController,
                      labelText: 'Tags (comma separated)',
                      hintText: 'urgent, review, 2024',
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),

                    // Completed Switch
                    SwitchListTile(
                      title: const Text('Mark as Completed'),
                      subtitle:
                          const Text('Completed notes are visually distinct'),
                      value: _isCompleted,
                      onChanged: (value) {
                        setState(() => _isCompleted = value);
                      },
                      contentPadding: EdgeInsets.zero,
                    )
                        .animate(delay: 550.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(
                            begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Save Button
            Padding(
              padding: const EdgeInsets.all(24),
              child: CustomButton(
                text: isEditing ? 'Update Note' : 'Save Note',
                onPressed: _saveNote,
                icon: Icons.save,
              ),
            )
                .animate(delay: 600.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.05, end: 0, curve: AppTheme.easeOutCurve);
  }
}

enum NotePriority { low, medium, high }

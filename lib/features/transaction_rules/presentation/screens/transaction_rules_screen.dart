import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/widgets/styled_form_field.dart';
import '../../../../core/constants/colors.dart';
import '../../../../services/database/drift_service.dart';
import '../providers/transaction_rules_provider.dart';

class TransactionRulesScreen extends ConsumerStatefulWidget {
  const TransactionRulesScreen({super.key});

  @override
  ConsumerState<TransactionRulesScreen> createState() =>
      _TransactionRulesScreenState();
}

class _TransactionRulesScreenState
    extends ConsumerState<TransactionRulesScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rulesAsync = ref.watch(transactionRulesNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Rules'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Rule',
            onPressed: () => _showRuleEditor(context),
          ),
        ],
      ),
      body: rulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Failed to load rules: $e',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
        data: (rules) {
          if (rules.isEmpty) {
            return _EmptyState(theme: theme)
                .animate().fadeIn(duration: 500.ms).scale(begin: const Offset(0.9, 0.9));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rules.length,
            itemBuilder: (context, index) {
              final rule = rules[index];
              return _RuleCard(
                rule: rule,
                onTap: () => _showRuleEditor(context, rule: rule),
                onLongPress: () => _confirmDelete(context, rule),
                onToggle: (val) =>
                    ref.read(transactionRulesNotifierProvider.notifier)
                        .toggleRule(rule.id, val),
              ).animate(delay: (index * 80).ms)
                  .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
                  .slideX(
                      begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showRuleEditor(context),
        backgroundColor: AppColors.primaryOrange,
        foregroundColor: AppColors.white,
        child: const Icon(Icons.add),
      ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.5, 0.5)),
    );
  }

  void _showRuleEditor(BuildContext context, {TransactionRuleData? rule}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RuleEditorSheet(rule: rule),
    );
  }

  void _confirmDelete(BuildContext context, TransactionRuleData rule) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Rule'),
        content: Text('Delete "${rule.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(transactionRulesNotifierProvider.notifier)
                  .deleteRule(rule.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${rule.name}"'),
                    backgroundColor: AppColors.secondaryGreen,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ThemeData theme;
  const _EmptyState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.rule,
              size: 80,
              color: theme.colorScheme.outlineVariant,
            ),
            const SizedBox(height: 20),
            Text(
              'No rules yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create one to auto-categorize transactions.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Icon(Icons.arrow_downward,
                color: theme.colorScheme.outlineVariant),
          ],
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final TransactionRuleData rule;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<bool> onToggle;

  const _RuleCard({
    required this.rule,
    required this.onTap,
    required this.onLongPress,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = rule.ruleType == 'income';
    final typeColor = isIncome ? AppColors.secondaryGreen : AppColors.primaryRed;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: rule.isActive
              ? typeColor.withOpacity(0.3)
              : theme.colorScheme.outlineVariant.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isIncome ? Icons.south_west : Icons.north_east,
                      color: typeColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rule.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _TypeBadge(type: rule.ruleType, color: typeColor),
                            const SizedBox(width: 8),
                            if (rule.priority > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Priority ${rule.priority}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: rule.isActive,
                    activeColor: typeColor,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _conditionsSummary(rule.conditions),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _actionsSummary(rule.actions),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: typeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.history,
                      size: 14, color: theme.colorScheme.outlineVariant),
                  const SizedBox(width: 4),
                  Text(
                    'Matched ${rule.matchCount} times'
                    '${rule.lastMatchedAt != null ? ' · last ${_formatDate(rule.lastMatchedAt!)}' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;
  final Color color;
  const _TypeBadge({required this.type, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

String _conditionsSummary(String conditionsJson) {
  try {
    final list = jsonDecode(conditionsJson) as List<dynamic>;
    if (list.isEmpty) return 'No conditions';
    final parts = <String>[];
    for (final c in list) {
      if (c is Map<String, dynamic>) {
        parts.add(_formatCondition(c));
      }
    }
    return parts.join(' AND ');
  } catch (_) {
    return 'Invalid conditions';
  }
}

String _formatCondition(Map<String, dynamic> c) {
  final field = (c['field'] as String?) ?? '';
  final op = (c['operator'] as String?) ?? '';
  final value = c['value'];
  final fieldLabel = _fieldLabels[field] ?? _capitalize(field);
  final opLabel = _operatorLabels[op] ?? op;
  if (field == 'amount') {
    final num v = value is num ? value : (double.tryParse('$value') ?? 0);
    return '$fieldLabel $opLabel ${_formatNumber(v.toDouble())}';
  }
  return "$fieldLabel $opLabel '$value'";
}

String _actionsSummary(String actionsJson) {
  try {
    final a = jsonDecode(actionsJson) as Map<String, dynamic>;
    final parts = <String>[];
    if (a['category'] != null) parts.add('Category: ${a['category']}');
    if (a['subcategory'] != null) parts.add('Sub: ${a['subcategory']}');
    if (a['tags'] != null) {
      final tags = a['tags'];
      if (tags is List) {
        parts.add('Tags: ${tags.join(', ')}');
      }
    }
    if (a['description'] != null) parts.add('Desc: ${a['description']}');
    if (parts.isEmpty) return '→ No actions';
    return '→ ${parts.join(', ')}';
  } catch (_) {
    return '→ Invalid actions';
  }
}

String _formatDate(DateTime d) {
  return '${d.day}/${d.month}/${d.year}';
}

String _formatNumber(double n) {
  if (n == n.roundToDouble()) return n.round().toString();
  return n.toStringAsFixed(2);
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

const _fieldLabels = {
  'description': 'Description',
  'amount': 'Amount',
  'category': 'Category',
  'type': 'Type',
  'paymentMethod': 'Payment Method',
};

const _operatorLabels = {
  'contains': 'contains',
  'equals': '=',
  'starts_with': 'starts with',
  'ends_with': 'ends with',
  'greater_than': '>',
  'less_than': '<',
};

/// ---------- Rule Editor Bottom Sheet ----------

class _RuleEditorSheet extends ConsumerStatefulWidget {
  final TransactionRuleData? rule;
  const _RuleEditorSheet({this.rule});

  @override
  ConsumerState<_RuleEditorSheet> createState() => _RuleEditorSheetState();
}

class _RuleEditorSheetState extends ConsumerState<_RuleEditorSheet> {
  late final TextEditingController _nameController;
  late String _ruleType;
  late double _priority;
  late List<_ConditionRow> _conditions;
  late final TextEditingController _categoryController;
  late final TextEditingController _subcategoryController;
  late final TextEditingController _tagsController;
  late final TextEditingController _descriptionController;

  bool get _isEdit => widget.rule != null;

  @override
  void initState() {
    super.initState();
    final r = widget.rule;
    _nameController = TextEditingController(text: r?.name ?? '');
    _ruleType = r?.ruleType ?? 'expense';
    _priority = (r?.priority ?? 0).toDouble();

    if (r != null) {
      try {
        final list = jsonDecode(r.conditions) as List<dynamic>;
        _conditions = list
            .map((c) => _ConditionRow.fromMap(c as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _conditions = [_ConditionRow()];
      }
      try {
        final a = jsonDecode(r.actions) as Map<String, dynamic>;
        _categoryController =
            TextEditingController(text: a['category']?.toString() ?? '');
        _subcategoryController =
            TextEditingController(text: a['subcategory']?.toString() ?? '');
        _tagsController = TextEditingController(
            text: (a['tags'] is List)
                ? (a['tags'] as List).join(', ')
                : a['tags']?.toString() ?? '');
        _descriptionController =
            TextEditingController(text: a['description']?.toString() ?? '');
      } catch (_) {
        _categoryController = TextEditingController();
        _subcategoryController = TextEditingController();
        _tagsController = TextEditingController();
        _descriptionController = TextEditingController();
      }
    } else {
      _conditions = [_ConditionRow()];
      _categoryController = TextEditingController();
      _subcategoryController = TextEditingController();
      _tagsController = TextEditingController();
      _descriptionController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _subcategoryController.dispose();
    _tagsController.dispose();
    _descriptionController.dispose();
    for (final c in _conditions) {
      c.valueController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEdit ? 'Edit Rule' : 'New Rule',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Name
            StyledFormField(
              controller: _nameController,
              labelText: 'Rule Name',
              prefixIcon: Icons.label,
            ),
            const SizedBox(height: 12),

            // Type selector
            _TypeSelector(
              value: _ruleType,
              onChanged: (v) => setState(() => _ruleType = v),
            ),
            const SizedBox(height: 16),

            // Conditions
            const _SectionTitle(title: 'Conditions'),
            ..._conditions.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              return _ConditionEditor(
                row: c,
                onChanged: (row) => setState(() => _conditions[i] = row),
                onRemove: _conditions.length > 1
                    ? () => setState(() {
                          c.valueController.dispose();
                          _conditions.removeAt(i);
                        })
                    : null,
              );
            }),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _conditions.add(_ConditionRow())),
                icon: const Icon(Icons.add),
                label: const Text('Add Condition'),
              ),
            ),
            const SizedBox(height: 8),

            // Actions
            const _SectionTitle(title: 'Actions'),
            StyledFormField(
              controller: _categoryController,
              labelText: 'Category',
              prefixIcon: Icons.category,
            ),
            const SizedBox(height: 12),
            StyledFormField(
              controller: _subcategoryController,
              labelText: 'Subcategory',
              prefixIcon: Icons.subdirectory_arrow_right,
            ),
            const SizedBox(height: 12),
            StyledFormField(
              controller: _tagsController,
              labelText: 'Tags (comma-separated)',
              prefixIcon: Icons.tag,
            ),
            const SizedBox(height: 12),
            StyledFormField(
              controller: _descriptionController,
              labelText: 'Description Override',
              prefixIcon: Icons.edit,
            ),
            const SizedBox(height: 16),

            // Priority
            const _SectionTitle(title: 'Priority'),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _priority,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    label: _priority.round().toString(),
                    onChanged: (v) => setState(() => _priority = v),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    _priority.round().toString(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Save
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(_isEdit ? 'Update Rule' : 'Save Rule'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: AppColors.primaryOrange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a rule name')),
      );
      return;
    }

    final conditions = _conditions
        .where((c) => c.field != null && c.operator != null)
        .map((c) => {
              'field': c.field,
              'operator': c.operator,
              'value': c.field == 'amount'
                  ? (double.tryParse(c.valueController.text.trim()) ??
                      c.valueController.text.trim())
                  : c.valueController.text.trim(),
            })
        .toList();

    if (conditions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one condition')),
      );
      return;
    }

    final tags = _tagsController.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final actions = <String, dynamic>{};
    if (_categoryController.text.trim().isNotEmpty) {
      actions['category'] = _categoryController.text.trim();
    }
    if (_subcategoryController.text.trim().isNotEmpty) {
      actions['subcategory'] = _subcategoryController.text.trim();
    }
    if (tags.isNotEmpty) actions['tags'] = tags;
    if (_descriptionController.text.trim().isNotEmpty) {
      actions['description'] = _descriptionController.text.trim();
    }

    final notifier = ref.read(transactionRulesNotifierProvider.notifier);
    try {
      if (_isEdit) {
        final updated = widget.rule!.copyWith(
          name: name,
          ruleType: _ruleType,
          conditions: jsonEncode(conditions),
          actions: jsonEncode(actions),
          priority: _priority.round(),
          updatedAt: DateTime.now(),
        );
        final ok = await notifier.updateRule(updated);
        if (ok && mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Rule updated'), backgroundColor: AppColors.secondaryGreen),
          );
        }
      } else {
        await notifier.createRule(
          name: name,
          ruleType: _ruleType,
          conditions: conditions,
          actions: actions,
          priority: _priority.round(),
        );
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Rule created'), backgroundColor: AppColors.secondaryGreen),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.primaryRed),
        );
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _TypeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(
          value: 'income',
          label: Text('Income'),
          icon: Icon(Icons.south_west, color: AppColors.secondaryGreen),
        ),
        ButtonSegment(
          value: 'expense',
          label: Text('Expense'),
          icon: Icon(Icons.north_east, color: AppColors.primaryRed),
        ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _ConditionRow {
  String? field;
  String? operator;
  final TextEditingController valueController;

  _ConditionRow({this.field, this.operator, TextEditingController? valueController})
      : valueController = valueController ?? TextEditingController();

  factory _ConditionRow.fromMap(Map<String, dynamic> m) {
    return _ConditionRow(
      field: m['field'] as String?,
      operator: m['operator'] as String?,
      valueController:
          TextEditingController(text: m['value']?.toString() ?? ''),
    );
  }
}

class _ConditionEditor extends StatelessWidget {
  final _ConditionRow row;
  final ValueChanged<_ConditionRow> onChanged;
  final VoidCallback? onRemove;

  const _ConditionEditor({
    required this.row,
    required this.onChanged,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String>(
              value: row.field,
              decoration: const InputDecoration(
                labelText: 'Field',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: _fieldLabels.entries
                  .map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ))
                  .toList(),
              onChanged: (v) => onChanged(row..field = v),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String>(
              value: row.operator,
              decoration: const InputDecoration(
                labelText: 'Op',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: _operatorLabels.entries
                  .map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ))
                  .toList(),
              onChanged: (v) => onChanged(row..operator = v),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextField(
              controller: row.valueController,
              keyboardType: row.field == 'amount'
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'Value',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => onChanged(row),
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.remove_circle,
                  color: theme.colorScheme.error, size: 20),
              onPressed: onRemove,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ],
      ),
    );
  }
}

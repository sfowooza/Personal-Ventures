import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/database/drift_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../data/category_tag_service.dart';
import '../providers/categories_provider.dart';

/// Combined management screen reached from the dashboard "Go To" section.
class CategoriesTagsScreen extends StatelessWidget {
  const CategoriesTagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categories & Tags'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Categories', icon: Icon(Icons.category)),
              Tab(text: 'Tags', icon: Icon(Icons.label_outline)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [CategoriesTab(), TagsTab()],
        ),
      ),
    );
  }
}

class CategoriesTab extends ConsumerWidget {
  const CategoriesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(categoriesProvider).value ?? const <CategoryData>[];
    if (rows.isEmpty) {
      return const Center(child: Text('No categories yet.'));
    }
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spaceLg),
      children: [
        for (final kind in [
          CategoryTagService.expenseKind,
          CategoryTagService.incomeKind,
        ])
          _KindSection(
              kind: kind,
              rows: rows,
              onDelete: (category) async {
                final used = await CategoryTagService.referencedCategoryNames();
                final blocker =
                    CategoryTagService.deleteBlocker(category, rows, used);
                if (blocker != null) {
                  if (context.mounted) {
                    await showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Cannot delete category'),
                        content: Text(blocker),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                  return;
                }
                if (!context.mounted) return;
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Delete category?'),
                    content: Text('Delete "${category.name}"?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await CategoryTagService.deleteCategory(category.id);
                }
              }),
      ],
    );
  }
}

class _KindSection extends StatelessWidget {
  const _KindSection({
    required this.kind,
    required this.rows,
    required this.onDelete,
  });

  final String kind;
  final List<CategoryData> rows;
  final Future<void> Function(CategoryData category) onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nodes = CategoryTagService.buildTree(rows, kind);
    final label = kind == CategoryTagService.expenseKind
        ? 'Expense categories'
        : 'Income categories';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spaceXl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(label, style: AppTextStyles.headline(context)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      CategoryEditorSheet(kind: kind, categories: rows),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          if (nodes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm),
              child: Text('None yet — add one above.',
                  style: AppTextStyles.body(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  )),
            ),
          ...nodes.map(
            (node) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant.withOpacity(0.5),
                ),
              ),
              child: ExpansionTile(
                leading: Container(
                  width: AppTheme.touchTargetMin,
                  height: AppTheme.touchTargetMin,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Icon(
                    kind == CategoryTagService.expenseKind
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        CategoryTagService.labelFor(kind, node.category.name),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!node.category.isActive)
                      Padding(
                        padding: const EdgeInsets.only(right: AppTheme.spaceSm),
                        child: Chip(
                          label: Text('Inactive',
                              style: AppTextStyles.label(context)),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                          ),
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      tooltip: 'Edit category',
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => CategoryEditorSheet(
                          kind: kind,
                          categories: rows,
                          existing: node.category,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      tooltip: 'Delete category',
                      onPressed: () => onDelete(node.category),
                    ),
                  ],
                ),
                children: [
                  if (node.children.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spaceSm),
                      child: Text('No sub-categories.',
                          style: AppTextStyles.body(context).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          )),
                    ),
                  ...node.children.map(
                    (child) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.subdirectory_arrow_right),
                      title: Text(
                        CategoryTagService.labelFor(kind, child.name),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!child.isActive)
                            Padding(
                              padding: const EdgeInsets.only(
                                  right: AppTheme.spaceXs),
                              child: Chip(
                                label: Text('Inactive',
                                    style: AppTextStyles.label(context)),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusLg),
                                ),
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 18),
                            onPressed: () => showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) => CategoryEditorSheet(
                                kind: kind,
                                categories: rows,
                                existing: child,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => onDelete(child),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryEditorSheet extends ConsumerStatefulWidget {
  const CategoryEditorSheet({
    super.key,
    required this.kind,
    required this.categories,
    this.existing,
  });

  final String kind;
  final List<CategoryData> categories;
  final CategoryData? existing;

  @override
  ConsumerState<CategoryEditorSheet> createState() =>
      _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<CategoryEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _kind;
  int? _parentId;
  late bool _isActive;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(
      text: existing == null
          ? ''
          : CategoryTagService.labelFor(existing.kind, existing.name),
    );
    // Editing a seeded row keeps its stored enum name, not the display label.
    if (existing != null &&
        CategoryTagService.enumNames(existing.kind).contains(existing.name)) {
      _nameController.text = existing.name;
    }
    _kind = existing?.kind ?? widget.kind;
    _parentId = existing?.parentId;
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _error = null);
    try {
      await CategoryTagService.saveCategory(
        id: widget.existing?.id,
        kind: _kind,
        name: _nameController.text,
        parentId: _parentId,
        isActive: _isActive,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = 'Could not save category: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final parentOptions = widget.categories
        .where((row) =>
            row.kind == _kind &&
            row.parentId == null &&
            row.id != widget.existing?.id &&
            row.id != widget.existing?.parentId)
        .toList();
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add category' : 'Edit category',
                style: AppTextStyles.headline(context),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: AppTheme.spaceLg),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: const InputDecoration(
                  labelText: 'Kind',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: CategoryTagService.expenseKind,
                      child: Text('Expense')),
                  DropdownMenuItem(
                      value: CategoryTagService.incomeKind,
                      child: Text('Income')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _kind = value;
                    _parentId = null;
                  });
                },
              ),
              const SizedBox(height: AppTheme.spaceLg),
              DropdownButtonFormField<int?>(
                value: _parentId,
                decoration: const InputDecoration(
                  labelText: 'Parent category',
                  border: OutlineInputBorder(),
                  helperText: 'Leave empty for a top-level category',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None (top-level)'),
                  ),
                  ...parentOptions.map(
                    (row) => DropdownMenuItem<int?>(
                      value: row.id,
                      child:
                          Text(CategoryTagService.labelFor(row.kind, row.name)),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _parentId = value),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              SwitchListTile(
                title: const Text('Active'),
                subtitle: const Text('Inactive categories stay out of forms'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceSm),
                  child: Text(
                    _error!,
                    style: AppTextStyles.body(context).copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _save,
                child: Text(widget.existing == null ? 'Add' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TagsTab extends ConsumerWidget {
  const TagsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tags = ref.watch(tagsProvider).value ?? const <TagData>[];
    final usage = ref.watch(tagUsageProvider).value ?? const <int, int>{};
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => const TagEditorSheet(),
        ),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: AppTheme.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: const Icon(Icons.add),
      ),
      body: tags.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.screenPadding),
                child: Text('No tags yet — use + to add one.',
                    style: AppTextStyles.body(context).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center),
              ),
            )
          : ListView.separated(
              itemCount: tags.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tag = tags[index];
                return ListTile(
                  leading: Container(
                    width: AppTheme.touchTargetMin,
                    height: AppTheme.touchTargetMin,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(Icons.label_outline,
                        color: theme.colorScheme.primary),
                  ),
                  title: Text(tag.name,
                      style: AppTextStyles.sectionTitle(context)),
                  subtitle: Text(
                    '${usage[tag.id] ?? 0} transaction'
                    '${(usage[tag.id] ?? 0) == 1 ? '' : 's'}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => TagEditorSheet(existing: tag),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Delete tag?'),
                              content: Text(
                                'Deleting "${tag.name}" removes its links '
                                'and clears it from transactions.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await CategoryTagService.deleteTag(tag.id);
                            ref.invalidate(tagUsageProvider);
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class TagEditorSheet extends ConsumerStatefulWidget {
  const TagEditorSheet({super.key, this.existing});

  final TagData? existing;

  @override
  ConsumerState<TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends ConsumerState<TagEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _colorController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _colorController =
        TextEditingController(text: widget.existing?.color ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final existing = ref
        .read(tagsProvider)
        .value
        ?.where((tag) =>
            tag.name.toLowerCase() == name.toLowerCase() &&
            tag.id != widget.existing?.id)
        .toList();
    if (existing != null && existing.isNotEmpty) {
      setState(() => _error = 'A tag with that name already exists.');
      return;
    }
    setState(() => _error = null);
    final color = _colorController.text.trim();
    try {
      await CategoryTagService.saveTag(
        id: widget.existing?.id,
        name: name,
        color: color.isEmpty ? null : color,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = 'Could not save tag: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add tag' : 'Rename tag',
                style: AppTextStyles.headline(context),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: AppTheme.spaceLg),
              TextFormField(
                controller: _colorController,
                decoration: const InputDecoration(
                  labelText: 'Colour (optional hex, e.g. #FF9800)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppTheme.spaceSm),
                  child: Text(
                    _error!,
                    style: AppTextStyles.body(context).copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: AppTheme.spaceLg),
              FilledButton(
                onPressed: _save,
                child: Text(widget.existing == null ? 'Add' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

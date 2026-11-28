import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/category_tag_service.dart';
import '../providers/categories_provider.dart';

/// Shared live category dropdown for the income and expense sheets. Shows the
/// active v10 category tree, falling back to the legacy enums in the provider
/// when the table is empty/inactive. A custom value from an edited record is
/// kept selectable so the dropdown never fails a value assertion.
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.kind,
    required this.value,
    required this.onChanged,
    this.label = 'Category',
  });

  final String kind;
  final String value;
  final ValueChanged<CategoryChoice> onChanged;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = ref.watch(categoryChoicesProvider(kind));
    final hasValue = choices.any((choice) => choice.name == value);
    final items = <DropdownMenuItem<String>>[
      ...choices.map(
        (choice) => DropdownMenuItem<String>(
          value: choice.name,
          child: Text(choice.label, overflow: TextOverflow.ellipsis),
        ),
      ),
      if (!hasValue && value.isNotEmpty)
        DropdownMenuItem<String>(value: value, child: Text(value)),
    ];
    return DropdownButtonFormField<String>(
      value: hasValue || value.isNotEmpty ? value : choices.first.name,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.category),
      ),
      items: items,
      onChanged: (name) {
        if (name == null) return;
        final choice = choices.firstWhere(
          (item) => item.name == name,
          orElse: () => CategoryChoice(
            id: null,
            kind: kind,
            name: name,
            label: CategoryTagService.labelFor(kind, name),
          ),
        );
        onChanged(choice);
      },
    );
  }
}

/// Shared tag multi-select. Tags come from the live dictionary; management of
/// the dictionary itself lives in the Categories & Tags screen.
Color _parseColor(String value) {
  final hex = value.replaceFirst('#', '');
  return Color(int.tryParse('FF$hex') ?? 0xFF9E9E9E);
}

class TagMultiSelect extends ConsumerWidget {
  const TagMultiSelect({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(selectableTagsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.label_outline, size: 18),
            const SizedBox(width: 8),
            Text('Tags', style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 8),
        if (tags.isEmpty)
          Text(
            'No tags yet — add them from Categories & Tags.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final tag in tags)
                FilterChip(
                  label: Text(tag.name),
                  selected: selected.contains(tag.name),
                  avatar: tag.color != null
                      ? CircleAvatar(
                          backgroundColor: _parseColor(tag.color!),
                          radius: 6,
                        )
                      : null,
                  onSelected: (checked) {
                    final next = {...selected};
                    if (checked) {
                      next.add(tag.name);
                    } else {
                      next.remove(tag.name);
                    }
                    onChanged(next);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

import 'package:drift/drift.dart' as drift;

import '../../../core/constants/enums.dart';
import '../../../services/database/drift_service.dart';

/// One selectable value in a transaction form. [name] is the string persisted
/// in incomes.type / expenses.category; [label] is what the user sees.
class CategoryChoice {
  const CategoryChoice({
    required this.id,
    required this.kind,
    required this.name,
    required this.label,
    this.parentId,
  });

  final int? id;
  final String kind;
  final String name;
  final String label;
  final int? parentId;

  @override
  String toString() => label;
}

/// A root category and its children as shown in the management screen.
class CategoryNode {
  CategoryNode(this.category, [List<CategoryData> children = const []])
      : children = List.unmodifiable(children);

  final CategoryData category;
  final List<CategoryData> children;
}

/// Pure helpers (tree building, filtering, guards, CSV round-trip) plus the
/// v10 database operations for editable categories and cross-cutting tags.
class CategoryTagService {
  static const String expenseKind = 'expense';
  static const String incomeKind = 'income';

  /// The pre-v10 enum values are the seeded category names and the fallback
  /// when the category table has no active rows.
  static List<String> enumNames(String kind) => kind == expenseKind
      ? ExpenseCategory.values.map((e) => e.name).toList()
      : IncomeType.values.map((e) => e.name).toList();

  /// Human-readable label: enum display names for seeded rows, camelCase
  /// expansion for user-created categories.
  static String labelFor(String kind, String name) {
    if (kind == expenseKind) {
      for (final value in ExpenseCategory.values) {
        if (value.name == name) return value.displayName;
      }
    } else {
      for (final value in IncomeType.values) {
        if (value.name == name) return value.displayName;
      }
    }
    return _humanize(name);
  }

  static String _humanize(String name) {
    final buffer = StringBuffer();
    for (var i = 0; i < name.length; i++) {
      final char = name[i];
      if (char.toUpperCase() == char && i > 0) {
        buffer.write(' ${char.toLowerCase()}');
      } else {
        buffer.write(char);
      }
    }
    return buffer
        .toString()
        .split(' ')
        .map((word) =>
            word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  /// Groups rows of [kind] into roots with sorted children. Orphan rows (a
  /// missing/deleted parent) are promoted to roots rather than being hidden.
  static List<CategoryNode> buildTree(List<CategoryData> rows, String kind) {
    final scoped = rows.where((row) => row.kind == kind).toList();
    final ids = scoped.map((row) => row.id).toSet();
    final byParent = <int, List<CategoryData>>{};
    for (final row in scoped) {
      final parentId = row.parentId;
      if (parentId == null) continue;
      byParent.putIfAbsent(parentId, () => []).add(row);
    }
    final roots = scoped
        .where((row) => row.parentId == null || !ids.contains(row.parentId))
        .toList()
      ..sort((a, b) => _byName(a.name, b.name));
    return [
      for (final root in roots)
        CategoryNode(root, _sorted(byParent[root.id] ?? const [])),
    ];
  }

  static List<CategoryData> _sorted(List<CategoryData> rows) {
    final copy = [...rows]..sort((a, b) => _byName(a.name, b.name));
    return copy;
  }

  static int _byName(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());

  /// Form-picker values: active categories with sub-categories nested after
  /// their parent. An empty/inactive table falls back to the legacy enums so
  /// existing behaviour is preserved.
  static List<CategoryChoice> selectableCategories(
    List<CategoryData> rows,
    String kind,
  ) {
    final active =
        rows.where((row) => row.kind == kind && row.isActive).toList();
    if (active.isEmpty) {
      return [
        for (final name in enumNames(kind))
          CategoryChoice(
            id: null,
            kind: kind,
            name: name,
            label: labelFor(kind, name),
          ),
      ];
    }
    final choices = <CategoryChoice>[];
    for (final node in buildTree(active, kind)) {
      choices.add(_choice(node.category, kind));
      for (final child in node.children) {
        choices.add(_choice(
          child,
          kind,
          parentLabel: labelFor(kind, node.category.name),
        ));
      }
    }
    return choices;
  }

  static CategoryChoice _choice(
    CategoryData row,
    String kind, {
    String? parentLabel,
  }) {
    final label = labelFor(kind, row.name);
    return CategoryChoice(
      id: row.id,
      kind: kind,
      name: row.name,
      label: parentLabel == null ? label : '$parentLabel / $label',
      parentId: row.parentId,
    );
  }

  /// Active sub-categories of [parentId] for the expense sheet. Empty list
  /// means the sheet keeps its legacy hard-coded sub-category map.
  static List<String> subcategoryNames(
    List<CategoryData> rows,
    String kind,
    int parentId,
  ) =>
      rows
          .where((row) =>
              row.kind == kind && row.isActive && row.parentId == parentId)
          .map((row) => row.name)
          .toList()
        ..sort(_byName);

  /// The tags column is a comma-separated list (see TagConverter), not JSON.
  static String encodeTags(List<String> tags) => tags.join(',');

  static List<String> decodeTags(String raw) {
    if (raw.isEmpty) return const <String>[];
    return raw.split(',').where((tag) => tag.isNotEmpty).toList();
  }

  /// Returns a human-readable reason why [category] must not be deleted, or
  /// null when deletion is safe. Used by both the pure logic tests and the
  /// management screen's delete guard.
  static String? deleteBlocker(
    CategoryData category,
    List<CategoryData> all,
    Set<String> usedNames,
  ) {
    if (all.any((row) => row.parentId == category.id)) {
      return 'Remove or re-parent its sub-categories first.';
    }
    if (usedNames.contains(category.name)) {
      return 'This category is used by existing transactions or budgets.';
    }
    return null;
  }

  /// Every category name referenced by a stored record (including splits and
  /// budgets), so an in-use category can never be silently deleted.
  static Future<Set<String>> referencedCategoryNames() async {
    final db = DriftService.instance;
    final expenses = await db.select(db.expenses).get();
    final incomes = await db.select(db.incomes).get();
    final splits = await db.select(db.transactionSplits).get();
    final budgets = await db.select(db.budgets).get();
    return <String>{
      for (final row in expenses) ...[
        row.category,
        if (row.subcategory != null) row.subcategory!,
      ],
      for (final row in incomes) row.type,
      for (final row in splits) ...[
        row.category,
        if (row.subcategory != null) row.subcategory!,
      ],
      for (final row in budgets) row.category,
    };
  }

  static Future<void> saveCategory({
    int? id,
    required String kind,
    required String name,
    int? parentId,
    required bool isActive,
  }) async {
    final db = DriftService.instance;
    final now = DateTime.now();
    final cleanName = name.trim();
    if (id == null) {
      await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              kind: kind,
              name: cleanName,
              parentId: drift.Value(parentId),
              isActive: drift.Value(isActive),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return;
    }
    final existing = await (db.select(db.categories)
          ..where((row) => row.id.equals(id)))
        .getSingle();
    await db.update(db.categories).replace(
          CategoryData(
            id: id,
            kind: kind,
            name: cleanName,
            parentId: parentId,
            isActive: isActive,
            createdAt: existing.createdAt,
            updatedAt: now,
          ),
        );
  }

  static Future<void> deleteCategory(int id) async {
    final db = DriftService.instance;
    await (db.delete(db.categories)..where((row) => row.id.equals(id))).go();
  }

  static Future<void> saveTag({
    int? id,
    required String name,
    String? color,
  }) async {
    final db = DriftService.instance;
    final now = DateTime.now();
    final cleanName = name.trim();
    if (id == null) {
      await db.into(db.tags).insert(TagsCompanion.insert(
          name: cleanName, color: drift.Value(color), createdAt: now));
      return;
    }
    final existing = await (db.select(db.tags)
          ..where((row) => row.id.equals(id)))
        .getSingle();
    if (existing.name != cleanName) {
      // Keep the CSV column in step with a rename so the name shown in a
      // transaction still matches the tag dictionary.
      await _renameTagInTransactions(existing.name, cleanName);
    }
    await db.update(db.tags).replace(
          TagData(
            id: id,
            name: cleanName,
            color: color,
            createdAt: existing.createdAt,
          ),
        );
  }

  static Future<void> _renameTagInTransactions(
    String oldName,
    String newName,
  ) async {
    final db = DriftService.instance;
    await db.transaction(() async {
      for (final row in await db.select(db.incomes).get()) {
        final tags = row.tags;
        if (!tags.contains(oldName)) continue;
        await (db.update(db.incomes)..where((t) => t.id.equals(row.id))).write(
          IncomesCompanion(
            tags: drift.Value([
              for (final tag in tags) tag == oldName ? newName : tag,
            ]),
          ),
        );
      }
      for (final row in await db.select(db.expenses).get()) {
        final tags = row.tags;
        if (!tags.contains(oldName)) continue;
        await (db.update(db.expenses)..where((t) => t.id.equals(row.id))).write(
          ExpensesCompanion(
            tags: drift.Value([
              for (final tag in tags) tag == oldName ? newName : tag,
            ]),
          ),
        );
      }
    });
  }

  /// Deleting a tag also removes every link and clears its name from the CSV
  /// tags column of both transaction kinds — no dangling label is left behind.
  static Future<void> deleteTag(int id) async {
    final db = DriftService.instance;
    final tag = await (db.select(db.tags)..where((row) => row.id.equals(id)))
        .getSingleOrNull();
    if (tag == null) return;
    await db.transaction(() async {
      await (db.delete(db.transactionTags)
            ..where((row) => row.tagId.equals(id)))
          .go();
      for (final row in await db.select(db.incomes).get()) {
        final tags = row.tags;
        if (!tags.contains(tag.name)) continue;
        await (db.update(db.incomes)..where((t) => t.id.equals(row.id))).write(
          IncomesCompanion(
            tags: drift.Value(
              tags.where((item) => item != tag.name).toList(),
            ),
          ),
        );
      }
      for (final row in await db.select(db.expenses).get()) {
        final tags = row.tags;
        if (!tags.contains(tag.name)) continue;
        await (db.update(db.expenses)..where((t) => t.id.equals(row.id))).write(
          ExpensesCompanion(
            tags: drift.Value(
              tags.where((item) => item != tag.name).toList(),
            ),
          ),
        );
      }
      await (db.delete(db.tags)..where((row) => row.id.equals(id))).go();
    });
  }

  /// Replaces the links of one transaction with links to [tagNames]. Unknown
  /// names are ignored; duplicates are collapsed. Call inside the same
  /// transaction as the parent write when possible.
  static Future<void> replaceTransactionTags({
    required String parentKind,
    required int parentId,
    required Iterable<String> tagNames,
  }) async {
    final db = DriftService.instance;
    await (db.delete(db.transactionTags)
          ..where((row) =>
              row.parentKind.equals(parentKind) &
              row.parentId.equals(parentId)))
        .go();
    final wanted = tagNames.toSet();
    if (wanted.isEmpty) return;
    final tags = await db.select(db.tags).get();
    final now = DateTime.now();
    for (final tag in tags.where((tag) => wanted.contains(tag.name))) {
      await db.into(db.transactionTags).insert(
            TransactionTagsCompanion.insert(
              parentKind: parentKind,
              parentId: parentId,
              tagId: tag.id,
              createdAt: now,
            ),
          );
    }
  }

  /// Usage count per tag id: link rows plus legacy CSV occurrences, so tags
  /// attached before v10 still show an honest count.
  static Future<Map<int, int>> tagUsageCounts() async {
    final db = DriftService.instance;
    final counts = <int, int>{};
    for (final link in await db.select(db.transactionTags).get()) {
      counts[link.tagId] = (counts[link.tagId] ?? 0) + 1;
    }
    final byName = <String, int>{};
    for (final row in await db.select(db.incomes).get()) {
      for (final tag in row.tags) {
        byName[tag] = (byName[tag] ?? 0) + 1;
      }
    }
    for (final row in await db.select(db.expenses).get()) {
      for (final tag in row.tags) {
        byName[tag] = (byName[tag] ?? 0) + 1;
      }
    }
    for (final tag in await db.select(db.tags).get()) {
      final csvCount = byName[tag.name] ?? 0;
      if (csvCount > (counts[tag.id] ?? 0)) counts[tag.id] = csvCount;
    }
    return counts;
  }
}

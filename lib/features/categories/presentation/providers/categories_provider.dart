import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/category_tag_service.dart';
import '../../../../services/database/drift_service.dart';

/// Live category tree (all rows, active and inactive) — management view.
final categoriesProvider = StreamProvider<List<CategoryData>>((ref) {
  final db = DriftService.instance;
  final query = db.select(db.categories);
  query.orderBy([
    (tbl) => OrderingTerm.asc(tbl.kind),
    (tbl) => OrderingTerm.asc(tbl.name),
  ]);
  return query.watch();
});

/// Live tag dictionary.
final tagsProvider = StreamProvider<List<TagData>>((ref) {
  final db = DriftService.instance;
  final query = db.select(db.tags);
  query.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);
  return query.watch();
});

/// Form-picker options for one kind. Empty/inactive table => enum fallback.
final categoryChoicesProvider =
    Provider.family<List<CategoryChoice>, String>((ref, kind) {
  final rows = ref.watch(categoriesProvider).value ?? const <CategoryData>[];
  return CategoryTagService.selectableCategories(rows, kind);
});

/// Live tags for the form multi-select.
final selectableTagsProvider = Provider<List<TagData>>(
    (ref) => ref.watch(tagsProvider).value ?? const <TagData>[]);

/// Link + legacy CSV usage counts per tag id, refreshed when tags change.
final tagUsageProvider = FutureProvider<Map<int, int>>((ref) async {
  ref.watch(tagsProvider);
  return CategoryTagService.tagUsageCounts();
});

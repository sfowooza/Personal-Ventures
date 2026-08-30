import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/database/drift_service.dart';

/// Tracks the currently active entity context.
/// null = Personal finances (default)
/// int = Business ID (all financial data is scoped to that business)
class EntityContextNotifier extends StateNotifier<int?> {
  EntityContextNotifier() : super(null);

  /// Switch to personal finances
  void switchToPersonal() {
    state = null;
  }

  /// Switch to a specific business entity
  void switchToBusiness(int businessId) {
    state = businessId;
  }

  /// Toggle to a business, or back to personal if already on that business
  void toggle(int? businessId) {
    if (businessId == null) {
      switchToPersonal();
    } else if (state == businessId) {
      switchToPersonal();
    } else {
      switchToBusiness(businessId);
    }
  }
}

final entityContextProvider =
    StateNotifierProvider<EntityContextNotifier, int?>((ref) {
  return EntityContextNotifier();
});

/// Helper provider that returns the current entity name
final currentEntityNameProvider = Provider<String>((ref) {
  final entityId = ref.watch(entityContextProvider);
  if (entityId == null) {
    return 'Personal';
  }

  // Try to get the business name from the database
  final db = DriftService.instance;
  // We can't do async in a Provider, so we return a placeholder
  // The UI should use a FutureBuilder or StreamProvider for the name
  return 'Business #$entityId';
});

/// Stream provider for the current business details (if any)
final currentBusinessProvider = StreamProvider<BusinessData?>((ref) {
  final entityId = ref.watch(entityContextProvider);
  if (entityId == null) {
    return Stream.value(null);
  }

  final db = DriftService.instance;
  return (db.select(db.businesses)
        ..where((tbl) => tbl.id.equals(entityId)))
      .watchSingleOrNull();
});

/// Stream provider for all businesses (for the entity switcher)
final businessesListProvider = StreamProvider<List<BusinessData>>((ref) {
  final db = DriftService.instance;
  return db.select(db.businesses).watch();
});

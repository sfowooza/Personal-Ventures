import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/drift_service.dart';

/// Converts an amount in [currencyCode] into the base currency (UGX).
typedef BaseAmountResolver = double Function(
  double amount,
  String currencyCode,
);

/// Minimal, DB-free view of an expense used by the allocation helper.
class AllocatableExpense {
  final int id;
  final String category;
  final String currencyCode;

  /// Base-currency total of the whole payment — the authoritative amount that
  /// is distributed across split categories.
  final double baseAmount;

  const AllocatableExpense({
    required this.id,
    required this.category,
    required this.baseAmount,
    this.currencyCode = 'UGX',
  });
}

/// Minimal, DB-free view of one split row.
class AllocatableSplit {
  final int? id;
  final String parentKind;
  final int parentId;
  final String category;
  final String? subcategory;
  final double amount;
  final double? baseAmount;

  const AllocatableSplit({
    this.id,
    required this.parentKind,
    required this.parentId,
    required this.category,
    this.subcategory,
    required this.amount,
    this.baseAmount,
  });

  AllocatableSplit copyWith({
    String? parentKind,
    int? parentId,
  }) =>
      AllocatableSplit(
        id: id,
        parentKind: parentKind ?? this.parentKind,
        parentId: parentId ?? this.parentId,
        category: category,
        subcategory: subcategory,
        amount: amount,
        baseAmount: baseAmount,
      );
}

/// Result of replacing all splits of one parent: ids to remove and rows to
/// insert. Kept pure so edit/delete replacement can be unit tested.
class SplitReplacementPlan {
  final Set<int> deleteIds;
  final List<AllocatableSplit> toInsert;

  const SplitReplacementPlan({
    required this.deleteIds,
    required this.toInsert,
  });
}

/// Pure logic for turning split rows into category totals, plus the persistence
/// plan used by the expense sheet. No widgets and no live DB required.
class SplitAllocationService {
  static const String expenseParentKind = 'expense';
  static const String fallbackCategory = 'other';

  /// Distributes each expense's stored [AllocatableExpense.baseAmount] across
  /// its split categories proportionally, so category totals always add back
  /// up to the reported expense total.
  ///
  /// An expense with no splits keeps its own [AllocatableExpense.category],
  /// which preserves all pre-v9 behaviour. A persisted per-split [baseAmount]
  /// is used as the weight; legacy rows without one are resolved through
  /// [baseAmountOf]. Categories outside [knownCategories] (when supplied) fall
  /// back to [fallbackCategory] instead of creating a phantom bucket.
  static Map<String, double> computeCategoryTotals(
    Iterable<AllocatableExpense> expenses,
    Iterable<AllocatableSplit> splits,
    BaseAmountResolver baseAmountOf, {
    Set<String>? knownCategories,
  }) {
    final byParent = <int, List<AllocatableSplit>>{};
    for (final split in splits) {
      if (split.parentKind != expenseParentKind) continue;
      byParent
          .putIfAbsent(split.parentId, () => <AllocatableSplit>[])
          .add(split);
    }

    String categoryKey(String raw) =>
        knownCategories != null && !knownCategories.contains(raw)
            ? fallbackCategory
            : raw;

    final totals = <String, double>{};
    void add(String category, double amount) {
      final key = categoryKey(category);
      totals[key] = (totals[key] ?? 0) + amount;
    }

    for (final expense in expenses) {
      final rows = byParent[expense.id] ?? const <AllocatableSplit>[];
      if (rows.isEmpty) {
        add(expense.category, expense.baseAmount);
        continue;
      }

      // Weight = persisted split base amount, or the resolver for legacy rows.
      // The parent total stays authoritative: the weights only decide shares.
      final weights = <double>[];
      for (final row in rows) {
        final weight =
            row.baseAmount ?? baseAmountOf(row.amount, expense.currencyCode);
        weights.add(weight.isFinite && weight > 0 ? weight : 0);
      }
      final weightSum = weights.fold<double>(0, (sum, w) => sum + w);

      for (var i = 0; i < rows.length; i++) {
        final share =
            weightSum > 0 ? expense.baseAmount * weights[i] / weightSum : 0.0;
        add(rows[i].category, share);
      }
    }
    return totals;
  }

  /// Plan for replacing every split of [parentId] with [replacement]. Rows of
  /// other parents are never touched. Applying the plan twice is idempotent.
  static SplitReplacementPlan replacementPlan(
    Iterable<AllocatableSplit> existing,
    Iterable<AllocatableSplit> replacement, {
    required String parentKind,
    required int parentId,
  }) {
    final deleteIds = existing
        .where((s) => s.parentKind == parentKind && s.parentId == parentId)
        .map((s) => s.id)
        .whereType<int>()
        .toSet();
    final toInsert = replacement
        .map((s) => s.copyWith(parentKind: parentKind, parentId: parentId))
        .toList(growable: false);
    return SplitReplacementPlan(deleteIds: deleteIds, toInsert: toInsert);
  }

  static AllocatableExpense fromExpenseData(ExpenseData expense) =>
      AllocatableExpense(
        id: expense.id,
        category: expense.category,
        currencyCode: expense.currencyCode ?? 'UGX',
        baseAmount: expense.baseAmount ?? expense.amount,
      );

  static AllocatableSplit fromSplitData(TransactionSplitData split) =>
      AllocatableSplit(
        id: split.id,
        parentKind: split.parentKind,
        parentId: split.parentId,
        category: split.category,
        subcategory: split.subcategory,
        amount: split.amount,
        baseAmount: split.baseAmount,
      );
}

/// Splits change rarely; one shared stream refreshes the dashboard, monthly
/// reports and every expense list item that shows a split indicator.
final transactionSplitsProvider =
    StreamProvider<List<TransactionSplitData>>((ref) {
  if (!DriftService.isInitialized) {
    return Stream<List<TransactionSplitData>>.value(
        const <TransactionSplitData>[]);
  }
  return DriftService.instance
      .select(DriftService.instance.transactionSplits)
      .watch();
});

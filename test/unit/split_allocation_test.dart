import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/services/splits/split_allocation_service.dart';

AllocatableExpense expense(
  int id,
  String category,
  double baseAmount, {
  String currencyCode = 'UGX',
}) =>
    AllocatableExpense(
      id: id,
      category: category,
      baseAmount: baseAmount,
      currencyCode: currencyCode,
    );

AllocatableSplit split(
  int parentId,
  String category,
  double amount, {
  int? id,
  double? baseAmount,
  String parentKind = 'expense',
}) =>
    AllocatableSplit(
      id: id,
      parentKind: parentKind,
      parentId: parentId,
      category: category,
      amount: amount,
      baseAmount: baseAmount,
    );

void main() {
  const known = <String>{'food', 'transport', 'utilities', 'other'};
  double resolver(double amount, String code) =>
      amount * (code == 'USD' ? 3650.0 : 1.0);

  group('SplitAllocationService.computeCategoryTotals', () {
    test('no splits keeps the original category and full amount', () {
      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'food', 25000), expense(2, 'transport', 15000)],
        const <AllocatableSplit>[],
        resolver,
        knownCategories: known,
      );

      expect(totals, hasLength(2));
      expect(totals['food'], closeTo(25000, 0.001));
      expect(totals['transport'], closeTo(15000, 0.001));
    });

    test('two even splits share the total equally', () {
      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'food', 100000)],
        [
          split(1, 'food', 50000, id: 1, baseAmount: 50000),
          split(1, 'transport', 50000, id: 2, baseAmount: 50000),
        ],
        resolver,
        knownCategories: known,
      );

      expect(totals['food'], closeTo(50000, 0.001));
      expect(totals['transport'], closeTo(50000, 0.001));
      expect(totals.values.fold<double>(0, (a, b) => a + b),
          closeTo(100000, 0.001));
    });

    test('uneven foreign-currency splits preserve the parent total', () {
      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'food', 365000, currencyCode: 'USD')],
        [
          split(1, 'utilities', 30, id: 1, baseAmount: 109500),
          split(1, 'transport', 70, id: 2, baseAmount: 255500),
        ],
        resolver,
        knownCategories: known,
      );

      expect(totals['utilities'], closeTo(109500, 0.001));
      expect(totals['transport'], closeTo(255500, 0.001));
      expect(totals.values.fold<double>(0, (a, b) => a + b),
          closeTo(365000, 0.001));
    });

    test('unknown categories fall back to other instead of a phantom bucket',
        () {
      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'mystery', 10000), expense(2, 'food', 20000)],
        [
          split(2, 'anotherUnknown', 8000, id: 1, baseAmount: 8000),
          split(2, 'food', 12000, id: 2, baseAmount: 12000),
        ],
        resolver,
        knownCategories: known,
      );

      expect(totals.containsKey('mystery'), isFalse);
      expect(totals.containsKey('anotherUnknown'), isFalse);
      expect(totals['other'], closeTo(18000, 0.001));
      expect(totals['food'], closeTo(12000, 0.001));
    });

    test('legacy splits without baseAmount use the resolver as the weight', () {
      final resolved = <String>[];
      double countingResolver(double amount, String code) {
        resolved.add(code);
        return resolver(amount, code);
      }

      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'food', 73000, currencyCode: 'USD')],
        [
          split(1, 'food', 20, id: 1), // no persisted baseAmount
          split(1, 'transport', 10, id: 2, baseAmount: 36500),
        ],
        countingResolver,
        knownCategories: known,
      );

      expect(resolved, contains('USD'));
      // 20 USD resolves to 73000, so the weights are 73000 : 36500 (2:1).
      expect(totals['food'], closeTo(73000 * 2 / 3, 0.001));
      expect(totals['transport'], closeTo(73000 / 3, 0.001));
      expect(totals.values.fold<double>(0, (a, b) => a + b),
          closeTo(73000, 0.001));
    });

    test('splits of another parent or kind are ignored', () {
      final totals = SplitAllocationService.computeCategoryTotals(
        [expense(1, 'food', 10000)],
        [
          split(2, 'transport', 99999, id: 1, baseAmount: 99999),
          split(1, 'food', 10000,
              id: 2, baseAmount: 10000, parentKind: 'income'),
        ],
        resolver,
        knownCategories: known,
      );

      expect(totals, <String, double>{'food': 10000});
    });
  });

  group('SplitAllocationService.replacementPlan', () {
    test(
        'editing replaces only the target parent and a second edit deletes all',
        () {
      final existing = [
        split(1, 'food', 4000, id: 1, baseAmount: 4000),
        split(1, 'transport', 6000, id: 2, baseAmount: 6000),
        split(2, 'utilities', 5000, id: 3, baseAmount: 5000),
      ];

      final edit = SplitAllocationService.replacementPlan(
        existing,
        [split(1, 'food', 10000, baseAmount: 10000)],
        parentKind: 'expense',
        parentId: 1,
      );
      expect(edit.deleteIds, <int>{1, 2});
      expect(edit.toInsert, hasLength(1));
      expect(edit.toInsert.single.parentId, 1);
      expect(edit.toInsert.single.parentKind, 'expense');

      // Simulate applying the plan, then turning the switch off.
      final afterEdit = <AllocatableSplit>[
        ...existing.where((s) => !edit.deleteIds.contains(s.id)),
        ...edit.toInsert.map(
          (s) =>
              split(1, s.category, s.amount, id: 99, baseAmount: s.baseAmount),
        ),
      ];
      final removal = SplitAllocationService.replacementPlan(
        afterEdit,
        const <AllocatableSplit>[],
        parentKind: 'expense',
        parentId: 1,
      );

      expect(removal.deleteIds, <int>{99});
      expect(removal.toInsert, isEmpty);
      // The other expense's row is never touched by either edit.
      expect(
        [...edit.deleteIds, ...removal.deleteIds].contains(3),
        isFalse,
      );
    });
  });
}

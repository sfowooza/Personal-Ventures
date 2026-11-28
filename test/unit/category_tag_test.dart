import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/core/constants/enums.dart';
import 'package:personal_ventures/features/categories/data/category_tag_service.dart';
import 'package:personal_ventures/services/database/drift_service.dart';

final _now = DateTime(2026, 1, 1);

CategoryData category(
  int id,
  String name, {
  String kind = 'expense',
  int? parentId,
  bool isActive = true,
}) =>
    CategoryData(
      id: id,
      kind: kind,
      name: name,
      parentId: parentId,
      isActive: isActive,
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  const expense = CategoryTagService.expenseKind;
  const income = CategoryTagService.incomeKind;

  group('category tree', () {
    test('buildTree nests sorted children under their parent only', () {
      final rows = [
        category(2, 'Groceries', parentId: 1),
        category(3, 'Transport'),
        category(1, 'Food'),
        category(4, 'Dining Out', parentId: 1),
        category(5, 'Salary', kind: income),
      ];

      final tree = CategoryTagService.buildTree(rows, expense);

      expect(tree.map((node) => node.category.name), ['Food', 'Transport']);
      expect(tree.first.children.map((child) => child.name),
          ['Dining Out', 'Groceries']);
      expect(tree.any((node) => node.category.name == 'Salary'), isFalse);
    });

    test('buildTree promotes an orphan child to root instead of hiding it', () {
      final tree = CategoryTagService.buildTree(
        [category(9, 'Orphan', parentId: 999)],
        expense,
      );
      expect(tree, hasLength(1));
      expect(tree.single.category.name, 'Orphan');
    });
  });

  group('form filtering and fallback', () {
    test('inactive categories are excluded from pickers', () {
      final rows = [
        category(1, 'food'),
        category(2, 'Groceries', parentId: 1),
        category(3, 'transport'),
        category(4, 'Fuel', parentId: 3, isActive: false),
        category(5, 'retired', isActive: false),
      ];

      final choices = CategoryTagService.selectableCategories(rows, expense);

      expect(choices.map((choice) => choice.name),
          ['food', 'Groceries', 'transport']);
      expect(choices.map((choice) => choice.label),
          ['Food', 'Food / Groceries', 'Transport']);
    });

    test('empty or fully inactive table falls back to seeded enum names', () {
      expect(
        CategoryTagService.selectableCategories(const [], expense)
            .map((choice) => choice.name),
        ExpenseCategory.values.map((value) => value.name),
      );
      expect(
        CategoryTagService.selectableCategories(
          [category(1, 'old', isActive: false)],
          income,
        ).map((choice) => choice.name),
        IncomeType.values.map((value) => value.name),
      );
    });

    test(
        'fallback labels use enum display names without changing stored values',
        () {
      final choices =
          CategoryTagService.selectableCategories(const [], expense);
      final fees =
          choices.firstWhere((choice) => choice.name == 'mobileMoneyFees');
      expect(fees.label, 'Mobile Money Fees');
      expect(CategoryTagService.labelFor(expense, 'customCategoryName'),
          'Custom Category Name');
    });

    test('subcategoryNames returns only active DB children', () {
      final rows = [
        category(1, 'food'),
        category(2, 'Groceries', parentId: 1),
        category(3, 'Snacks', parentId: 1),
        category(4, 'Hidden', parentId: 1, isActive: false),
      ];
      expect(CategoryTagService.subcategoryNames(rows, expense, 1),
          ['Groceries', 'Snacks']);
      expect(CategoryTagService.subcategoryNames(rows, expense, 99), isEmpty);
    });
  });

  group('tag CSV round-trip', () {
    test('encode/decode preserves tag order and matches TagConverter SQL', () {
      const tags = ['urgent', 'work', 'reimbursable'];
      final encoded = CategoryTagService.encodeTags(tags);
      expect(encoded, 'urgent,work,reimbursable');
      expect(encoded, const TagConverter().toSql(tags));
      expect(CategoryTagService.decodeTags(encoded), tags);
    });

    test('decode handles empty and trailing separators', () {
      expect(CategoryTagService.decodeTags(''), isEmpty);
      expect(CategoryTagService.decodeTags('one,,two,'), ['one', 'two']);
    });
  });

  group('delete guard', () {
    final parent = category(1, 'food');
    final all = [
      parent,
      category(2, 'Groceries', parentId: 1),
      category(3, 'transport'),
    ];

    test('a category with children cannot be deleted', () {
      expect(
        CategoryTagService.deleteBlocker(parent, all, const <String>{}),
        contains('sub-categories'),
      );
    });

    test('a category referenced by a transaction cannot be deleted', () {
      expect(
        CategoryTagService.deleteBlocker(
          all.last,
          all,
          const {'transport'},
        ),
        contains('used by existing transactions'),
      );
    });

    test('an unused leaf category is safe to delete', () {
      expect(
        CategoryTagService.deleteBlocker(
          all[1],
          all,
          const {'transport'},
        ),
        isNull,
      );
    });
  });
}

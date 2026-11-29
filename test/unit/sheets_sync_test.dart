import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/services/database/drift_service.dart';
import 'package:personal_ventures/services/sheets/sheets_data_builder.dart';
import 'package:personal_ventures/services/sheets/sheets_scope.dart';

/// Pure unit tests for scoped sheet building. No DB, network or OAuth here.
void main() {
  final now = DateTime(2026, 1, 15, 10, 30);

  IncomeData income(int id, int? entityId) => IncomeData(
        id: id,
        entityId: entityId,
        dateEarned: now,
        amount: 1000.0 + id,
        baseAmount: 1000.0 + id,
        description: 'Income $id',
        type: 'salary',
        status: 'received',
        medium: 'bank_transfer',
        currencyCode: 'UGX',
        accountId: 1,
        tags: const ['work'],
        receiptPaths: ['/receipt/$id.jpg'],
        isRecurring: false,
        createdAt: now,
        updatedAt: now,
      );

  ExpenseData expense(int id, int? entityId) => ExpenseData(
        id: id,
        entityId: entityId,
        dateSpent: now,
        amount: 100.0 + id,
        baseAmount: 100.0 + id,
        description: 'Expense $id',
        category: 'food',
        method: 'cash',
        currencyCode: 'UGX',
        accountId: 2,
        tags: const ['lunch'],
        receiptPaths: const [],
        isPlanned: false,
        isRecurring: false,
        createdAt: now,
        updatedAt: now,
      );

  AccountData account(int id, int? entityId) => AccountData(
        id: id,
        entityId: entityId,
        name: 'Account $id',
        type: 'cash',
        currencyCode: 'UGX',
        openingBalance: 0,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );

  group('SheetsScope and storage keys', () {
    test('scope keys follow personal / business_<id> format', () {
      expect(SheetsScope.personal.scopeKey, 'personal');
      expect(SheetsScope.business(7).scopeKey, 'business_7');
      expect(SheetsScope.business(7).entityId, 7);
      expect(SheetsScope.personal.entityId, isNull);
    });

    test('spreadsheet storage key is google_sheet_id:<email>:<scopeKey>', () {
      expect(
        sheetIdStorageKey('me@gmail.com', 'personal'),
        'google_sheet_id:me@gmail.com:personal',
      );
      expect(
        sheetIdStorageKey('me@gmail.com', 'business_7'),
        'google_sheet_id:me@gmail.com:business_7',
      );
      expect(
        sheetIdStorageKey('me@gmail.com', 'personal'),
        isNot(sheetIdStorageKey('other@gmail.com', 'personal')),
      );
    });

    test('auto-sync, last-sync and selected-scope keys are namespaced', () {
      expect(autoSyncStorageKey('me@gmail.com', 'personal'),
          'google_autosync:me@gmail.com:personal');
      expect(lastSyncStorageKey('me@gmail.com', 'business_7'),
          'google_last_sync:me@gmail.com:business_7');
      expect(
          selectedScopeStorageKey('me@gmail.com'), 'google_scope:me@gmail.com');
    });

    test('fromKey round-trips and falls back to personal on junk', () {
      expect(SheetsScope.fromKey('business_12').scopeKey, 'business_12');
      expect(SheetsScope.fromKey('personal'), SheetsScope.personal);
      expect(SheetsScope.fromKey('garbage'), SheetsScope.personal);
    });

    test('integer and legacy text entity matching', () {
      expect(SheetsScope.personal.matchesIntEntityId(null), isTrue);
      expect(SheetsScope.personal.matchesIntEntityId(7), isFalse);
      expect(SheetsScope.business(7).matchesIntEntityId(7), isTrue);
      expect(SheetsScope.business(7).matchesIntEntityId(null), isFalse);
      expect(SheetsScope.personal.matchesTextEntityId('null'), isTrue);
      expect(SheetsScope.business(7).matchesTextEntityId('7'), isTrue);
      expect(SheetsScope.business(7).matchesTextEntityId('8'), isFalse);
    });
  });

  group('SheetsDataBuilder', () {
    test('emits all 20 tabs, each with a header row', () {
      final map = SheetsDataBuilder.build(
        SheetsScope.personal,
        const SheetsDataSnapshot(),
      );
      expect(map.keys.toList(), kSheetsTabNames);
      for (final tab in kSheetsTabNames) {
        expect(map[tab], isNotEmpty, reason: '$tab missing');
        expect(map[tab]!.first, isA<List<Object?>>());
      }
    });

    test('never injects sample data — empty snapshot is header-only', () {
      final map = SheetsDataBuilder.build(
        SheetsScope.personal,
        const SheetsDataSnapshot(),
      );
      for (final entry in map.entries) {
        expect(entry.value.length, 1,
            reason: '${entry.key} should have header only, got sample rows');
      }
      final flat = map.values.expand((rows) => rows).expand((r) => r).toList();
      expect(flat.contains(500000.0), isFalse);
      expect(flat.contains(200000.0), isFalse);
      expect(flat.contains('Monthly Salary'), isFalse);
    });

    test('personal scope excludes business rows and vice versa', () {
      final snapshot = SheetsDataSnapshot(
        incomes: [income(1, null), income(2, 7), income(3, 9)],
        expenses: [expense(1, null), expense(2, 7)],
        accounts: [account(1, null), account(2, 7)],
      );

      final personal = SheetsDataBuilder.build(SheetsScope.personal, snapshot);
      final business =
          SheetsDataBuilder.build(SheetsScope.business(7), snapshot);

      expect(personal['Incomes']!.skip(1).map((r) => r[0]), [1]);
      expect(personal['Expenses']!.skip(1).map((r) => r[0]), [1]);
      expect(personal['Accounts']!.skip(1).map((r) => r[0]), [1]);

      expect(business['Incomes']!.skip(1).map((r) => r[0]), [2]);
      expect(business['Expenses']!.skip(1).map((r) => r[0]), [2]);
      expect(business['Accounts']!.skip(1).map((r) => r[0]), [2]);

      // No personal row (id 1 / null entity) leaks into the business sheet.
      expect(business['Incomes']!.skip(1).map((r) => r[0]), isNot(contains(1)));
      expect(
          business['Expenses']!.skip(1).map((r) => r[0]), isNot(contains(1)));
    });

    test('splits are limited to expenses in the selected scope', () {
      final now2 = now;
      final snapshot = SheetsDataSnapshot(
        expenses: [expense(10, null), expense(20, 7)],
        transactionSplits: [
          TransactionSplitData(
            id: 1,
            parentKind: 'expense',
            parentId: 10,
            amount: 50,
            category: 'food',
            createdAt: now2,
          ),
          TransactionSplitData(
            id: 2,
            parentKind: 'expense',
            parentId: 20,
            amount: 70,
            category: 'transport',
            createdAt: now2,
          ),
          TransactionSplitData(
            id: 3,
            parentKind: 'expense',
            parentId: 999,
            amount: 90,
            category: 'other',
            createdAt: now2,
          ),
        ],
      );

      final personal = SheetsDataBuilder.build(SheetsScope.personal, snapshot);
      final business =
          SheetsDataBuilder.build(SheetsScope.business(7), snapshot);

      expect(personal['TransactionSplits']!.skip(1).map((r) => r[0]), [1]);
      expect(business['TransactionSplits']!.skip(1).map((r) => r[0]), [2]);
    });

    test(
        'income/expense tabs carry currency, base amount, account, tags, '
        'receipts and timestamps', () {
      final map = SheetsDataBuilder.build(
        SheetsScope.personal,
        SheetsDataSnapshot(incomes: [income(1, null)]),
      );
      final header = map['Incomes']!.first.map((v) => v.toString()).toList();
      expect(header, contains('Currency Code'));
      expect(header, contains('Base Amount'));
      expect(header, contains('Account Id'));
      expect(header, contains('Tags'));
      expect(header, contains('Receipt Paths'));
      expect(header, contains('Created At'));
      expect(header, contains('Updated At'));

      final row = map['Incomes']![1];
      expect(row[header.indexOf('Currency Code')], 'UGX');
      expect(row[header.indexOf('Tags')], 'work');
      expect(row[header.indexOf('Receipt Paths')], '/receipt/1.jpg');
    });

    test('colliding income/expense ids never leak child rows across scopes',
        () {
      // Income id 1 is Personal, Expense id 1 is Business. A merged id set
      // would put the business split/tag into the personal sheet and vice versa.
      final snapshot = SheetsDataSnapshot(
        incomes: [income(1, null)],
        expenses: [expense(1, 7)],
        transactionSplits: [
          TransactionSplitData(
            id: 1,
            parentKind: 'expense',
            parentId: 1,
            amount: 70,
            category: 'transport',
            createdAt: now,
          ),
        ],
        transactionTags: [
          TransactionTagData(
            id: 1,
            parentKind: 'income',
            parentId: 1,
            tagId: 10,
            createdAt: now,
          ),
          TransactionTagData(
            id: 2,
            parentKind: 'expense',
            parentId: 1,
            tagId: 20,
            createdAt: now,
          ),
        ],
      );

      final personal = SheetsDataBuilder.build(SheetsScope.personal, snapshot);
      final business =
          SheetsDataBuilder.build(SheetsScope.business(7), snapshot);

      expect(personal['TransactionSplits']!.skip(1), isEmpty);
      expect(personal['TransactionTags']!.skip(1).map((r) => r[0]), [1]);
      expect(personal['TransactionTags']!.skip(1).map((r) => r[3]), [10]);

      expect(business['TransactionSplits']!.skip(1).map((r) => r[0]), [1]);
      expect(business['TransactionTags']!.skip(1).map((r) => r[0]), [2]);
      expect(business['TransactionTags']!.skip(1).map((r) => r[3]), [20]);
    });

    test('global reference tables appear in both scopes', () {
      final snapshot = SheetsDataSnapshot(
        categories: [
          CategoryData(
            id: 1,
            kind: 'expense',
            name: 'food',
            isActive: true,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        exchangeRates: [
          ExchangeRateData(currencyCode: 'USD', rate: 3600, updatedAt: now),
        ],
      );
      for (final scope in <SheetsScope>[
        SheetsScope.personal,
        SheetsScope.business(7),
      ]) {
        final map = SheetsDataBuilder.build(scope, snapshot);
        expect(map['Categories']!.length, 2);
        expect(map['ExchangeRates']!.length, 2);
      }
    });
  });
}

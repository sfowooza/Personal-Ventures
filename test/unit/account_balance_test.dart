import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/features/accounts/services/account_balance_service.dart';
import 'package:personal_ventures/services/database/drift_service.dart';

void main() {
  final now = DateTime(2026, 1, 15);

  IncomeData income({
    required int id,
    required int amount,
    double? baseAmount,
    int? accountId = 1,
    int? entityId,
  }) {
    return IncomeData(
      id: id,
      entityId: entityId,
      dateEarned: now,
      amount: amount.toDouble(),
      baseAmount: baseAmount,
      description: 'Income $id',
      type: 'salary',
      status: 'received',
      medium: 'bankTransfer',
      tags: const [],
      isRecurring: false,
      receiptPaths: const [],
      accountId: accountId,
      createdAt: now,
      updatedAt: now,
    );
  }

  ExpenseData expense({
    required int id,
    required int amount,
    double? baseAmount,
    int? accountId = 1,
    int? entityId,
  }) {
    return ExpenseData(
      id: id,
      entityId: entityId,
      dateSpent: now,
      amount: amount.toDouble(),
      baseAmount: baseAmount,
      description: 'Expense $id',
      category: 'other',
      method: 'cash',
      isPlanned: false,
      tags: const [],
      isRecurring: false,
      receiptPaths: const [],
      accountId: accountId,
      createdAt: now,
      updatedAt: now,
    );
  }

  TransferData transfer({
    required int id,
    required int fromAccountId,
    required int toAccountId,
    required int amount,
    int? entityId,
  }) {
    return TransferData(
      id: id,
      entityId: entityId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amount: amount.toDouble(),
      currencyCode: 'UGX',
      transferDate: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  double balance({
    int accountId = 1,
    double openingBalance = 1000,
    List<IncomeData> incomes = const [],
    List<ExpenseData> expenses = const [],
    List<TransferData> transfers = const [],
    int? entityId,
  }) {
    return computeAccountBalance(
      accountId: accountId,
      openingBalance: openingBalance,
      incomes: incomes,
      expenses: expenses,
      transfers: transfers,
      entityId: entityId,
    );
  }

  test('opening balance alone when no linked rows exist', () {
    expect(balance(openingBalance: 2500), closeTo(2500, 0.001));
  });

  test('linked incomes add and linked expenses subtract', () {
    final result = balance(
      openingBalance: 1000,
      incomes: [
        income(id: 1, amount: 500),
        income(id: 2, amount: 999, accountId: 2), // other account ignored
      ],
      expenses: [expense(id: 1, amount: 200)],
    );
    expect(result, closeTo(1300, 0.001));
  });

  test('transfers move money in and out without being income or expense', () {
    final result = balance(
      openingBalance: 1000,
      incomes: [income(id: 1, amount: 100)],
      expenses: [expense(id: 1, amount: 50)],
      transfers: [
        transfer(id: 1, fromAccountId: 2, toAccountId: 1, amount: 300),
        transfer(id: 2, fromAccountId: 1, toAccountId: 2, amount: 120),
        transfer(id: 3, fromAccountId: 2, toAccountId: 3, amount: 700),
      ],
    );
    // 1000 + 100 - 50 + 300 - 120; the unrelated transfer is ignored.
    expect(result, closeTo(1230, 0.001));
  });

  test('entity scoping excludes records from other businesses', () {
    final result = balance(
      openingBalance: 0,
      entityId: 7,
      incomes: [
        income(id: 1, amount: 400, entityId: 7),
        income(id: 2, amount: 900, entityId: 9),
      ],
      expenses: [
        expense(id: 1, amount: 100, entityId: 7),
        expense(id: 2, amount: 250, entityId: 9),
      ],
      transfers: [
        transfer(
            id: 1, fromAccountId: 2, toAccountId: 1, amount: 50, entityId: 7),
        transfer(
            id: 2, fromAccountId: 2, toAccountId: 1, amount: 999, entityId: 9),
      ],
    );
    expect(result, closeTo(350, 0.001));
  });

  test('personal scope ignores business records and vice versa', () {
    final personal = balance(
      entityId: null,
      incomes: [
        income(id: 1, amount: 100, entityId: null),
        income(id: 2, amount: 500, entityId: 3),
      ],
    );
    final business = balance(
      entityId: 3,
      incomes: [
        income(id: 1, amount: 100, entityId: null),
        income(id: 2, amount: 500, entityId: 3),
      ],
    );
    expect(personal, closeTo(1100, 0.001));
    expect(business, closeTo(1500, 0.001));
  });

  group('stored base amount', () {
    test('uses baseAmount instead of the original foreign-currency amount', () {
      final result = balance(
        openingBalance: 0,
        // USD 100 recorded with a 3650 rate = UGX 365,000.
        incomes: [income(id: 1, amount: 100, baseAmount: 365000)],
        // USD 20 expense = UGX 73,000.
        expenses: [expense(id: 1, amount: 20, baseAmount: 73000)],
      );
      expect(result, closeTo(292000, 0.001));
    });

    test('legacy rows without a base amount fall back to the raw amount', () {
      final result = balance(
        openingBalance: 1000,
        incomes: [income(id: 1, amount: 500)],
        expenses: [expense(id: 1, amount: 200)],
      );
      expect(result, closeTo(1300, 0.001));
    });

    test('mixed legacy and foreign rows sum in one currency', () {
      final result = balance(
        openingBalance: 0,
        incomes: [
          income(id: 1, amount: 100000), // legacy UGX
          income(id: 2, amount: 100, baseAmount: 365000), // USD 100
        ],
        expenses: [
          expense(id: 1, amount: 50000), // legacy UGX
          expense(id: 2, amount: 10, baseAmount: 36500), // USD 10
        ],
      );
      expect(result, closeTo(378500, 0.001));
    });
  });

  test('computeBalances derives a map for every account', () {
    final accounts = [
      AccountData(
          id: 1,
          name: 'Cash',
          type: 'Cash',
          currencyCode: 'UGX',
          openingBalance: 100,
          isActive: true,
          createdAt: now,
          updatedAt: now),
      AccountData(
          id: 2,
          name: 'Bank',
          type: 'Bank',
          currencyCode: 'UGX',
          openingBalance: 200,
          isActive: true,
          createdAt: now,
          updatedAt: now),
    ];
    final result = AccountBalanceService.instance.computeBalances(
      accounts: accounts,
      incomes: [income(id: 1, amount: 50, accountId: 2)],
      expenses: const [],
      transfers: [
        transfer(id: 1, fromAccountId: 1, toAccountId: 2, amount: 25),
      ],
    );
    expect(result[1], closeTo(75, 0.001));
    expect(result[2], closeTo(275, 0.001));
  });
}

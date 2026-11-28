import 'package:drift/drift.dart';

import '../../../services/database/drift_service.dart';

/// Pure, side-effect-free balance calculation for a single account.
///
/// The running balance is:
///   openingBalance + linked incomes - linked expenses
///   + transfers in - transfers out
///
/// Transfers never touch the income/expense totals — they only move money
/// between two accounts. [entityId] scopes the calculation to one entity
/// (null = personal), so business records cannot leak into a personal balance.
double computeAccountBalance({
  required int accountId,
  required double openingBalance,
  required List<IncomeData> incomes,
  required List<ExpenseData> expenses,
  required List<TransferData> transfers,
  int? entityId,
}) {
  bool inScope(int? recordEntityId) => recordEntityId == entityId;

  double sum(Iterable<double> values) =>
      values.fold<double>(0.0, (total, value) => total + value);

  // Linked rows are summed in UGX: use the base amount captured at write
  // time, falling back to the raw amount for pre-multi-currency rows.
  final income = sum(incomes
      .where((item) => item.accountId == accountId && inScope(item.entityId))
      .map((item) => item.baseAmount ?? item.amount));
  final expense = sum(expenses
      .where((item) => item.accountId == accountId && inScope(item.entityId))
      .map((item) => item.baseAmount ?? item.amount));
  final transferIn = sum(transfers
      .where((item) => item.toAccountId == accountId && inScope(item.entityId))
      .map((item) => item.amount));
  final transferOut = sum(transfers
      .where(
          (item) => item.fromAccountId == accountId && inScope(item.entityId))
      .map((item) => item.amount));

  return openingBalance + income - expense + transferIn - transferOut;
}

/// Database-backed convenience layer around [computeAccountBalance].
class AccountBalanceService {
  const AccountBalanceService();

  static const instance = AccountBalanceService();

  /// Derives balances for [accounts] from all linked rows in the database.
  Map<int, double> computeBalances({
    required Iterable<AccountData> accounts,
    required List<IncomeData> incomes,
    required List<ExpenseData> expenses,
    required List<TransferData> transfers,
  }) {
    return {
      for (final account in accounts)
        account.id: computeAccountBalance(
          accountId: account.id,
          openingBalance: account.openingBalance,
          incomes: incomes,
          expenses: expenses,
          transfers: transfers,
          entityId: account.entityId,
        ),
    };
  }

  /// Loads every linked row once and returns a map of account id -> balance.
  Future<Map<int, double>> balancesForAccounts(
    Iterable<AccountData> accounts,
  ) async {
    final db = DriftService.instance;
    final incomes = await db.select(db.incomes).get();
    final expenses = await db.select(db.expenses).get();
    final transfers = await db.select(db.transfers).get();
    return computeBalances(
      accounts: accounts,
      incomes: incomes,
      expenses: expenses,
      transfers: transfers,
    );
  }

  /// True when any financial record still points at [accountId].
  /// Covers transfers AND the accountId link on incomes/expenses, so deleting
  /// an account can never silently orphan rows or erase their balance effect.
  Future<bool> isReferenced(int accountId) async {
    final db = DriftService.instance;
    final incomes = await (db.select(db.incomes)
          ..where((tbl) => tbl.accountId.equals(accountId))
          ..limit(1))
        .get();
    if (incomes.isNotEmpty) return true;

    final expenses = await (db.select(db.expenses)
          ..where((tbl) => tbl.accountId.equals(accountId))
          ..limit(1))
        .get();
    if (expenses.isNotEmpty) return true;

    final transfers = await (db.select(db.transfers)
          ..where((tbl) => Expression.or([
                tbl.fromAccountId.equals(accountId),
                tbl.toAccountId.equals(accountId),
              ]))
          ..limit(1))
        .get();
    return transfers.isNotEmpty;
  }
}
